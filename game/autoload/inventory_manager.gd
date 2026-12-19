extends Node
## S07 仓库与装备状态机：单卡唯一占用、出征原子锁与幂等结算 (Autoload: InventoryManager)

var cards: Dictionary = {} # card_id -> CardInstance
var equipped_card_ids: Array[String] = []
var active_expedition: Dictionary = {} # {run_id, card_id, map_seed, battle_penalties, current_coord, cleared_coords, claimed_reward_coords}
var settled_run_ids: Array[String] = []
var _next_card_seq: int = 1
var _next_run_seq: int = 1


func reset_all() -> void:
	cards.clear()
	equipped_card_ids.clear()
	active_expedition.clear()
	settled_run_ids.clear()
	_next_card_seq = 1
	_next_run_seq = 1


func generate_card_id() -> String:
	while true:
		var cid := "card_%05d" % _next_card_seq
		_next_card_seq += 1
		if not cards.has(cid):
			return cid
	return "card_fallback"


func has_active_expedition() -> bool:
	return not active_expedition.is_empty() and str(active_expedition.get("run_id", "")) != ""


func get_active_expedition_card_id() -> String:
	return str(active_expedition.get("card_id", ""))


func add_finalized_card(card: CardInstance, notify: bool = true) -> bool:
	if card == null or card.card_id == "":
		return false
	if cards.has(card.card_id):
		push_warning("[InventoryManager] 拒绝重复入库: %s" % card.card_id)
		return false
	card.state = CardInstance.STATE_IN_WAREHOUSE
	card.shelf_index = -1
	card.listed_price = 0
	card.estimated_value = calculate_card_value(card)
	cards[card.card_id] = card
	if notify:
		EventBus.card_created.emit(card.card_id, card.source)
	return true


func get_card(card_id: String) -> CardInstance:
	return cards.get(card_id, null)


func get_cards_by_state(target_state: String) -> Array[CardInstance]:
	var result: Array[CardInstance] = []
	for card in cards.values():
		if card.state == target_state:
			result.append(card)
	result.sort_custom(func(a: CardInstance, b: CardInstance): return a.created_at_unix > b.created_at_unix)
	return result


func get_active_playable_card_count() -> int:
	var count := 0
	for card in cards.values():
		if card.state in [
			CardInstance.STATE_IN_WAREHOUSE,
			CardInstance.STATE_LISTED,
			CardInstance.STATE_EQUIPPED,
			CardInstance.STATE_IN_EXPEDITION
		]:
			count += 1
	return count


func calculate_card_value(card: CardInstance) -> int:
	var val_cfg := GameData.get_valuation_config()
	var base_mult: float = float(val_cfg.get("base_cost_multiplier", 1.0))
	var score_to_gold: float = float(val_cfg.get("score_to_gold", 1.5))
	var min_val: int = int(val_cfg.get("min_card_value", 15))

	var total_score: float = 0.0
	var value_multiplier: float = 1.0
	for aid in card.get_affix_ids():
		var affix := GameData.get_affix(aid)
		if affix.is_empty():
			continue
		total_score += float(affix.get("value_score", 0.0))
		var params: Dictionary = affix.get("params", {})
		if params.has("card_value_mult"):
			value_multiplier += float(params.get("card_value_mult", 0.0))
		elif params.has("value_mult_add"):
			value_multiplier += float(params.get("value_mult_add", 0.0))
		elif str(affix.get("id", "")) == "handsome_designer":
			value_multiplier += 1.0

	var raw_value: float = (float(card.base_cost) * base_mult + total_score * score_to_gold) * maxf(0.25, value_multiplier)
	return maxi(min_val, int(round(raw_value)))


func set_card_listed(card_id: String, shelf_index: int, price: int, emit_signals: bool = true) -> bool:
	var card := get_card(card_id)
	if card == null or card.state != CardInstance.STATE_IN_WAREHOUSE:
		return false
	if card.source == "replica":
		return false
	if price <= 0 or shelf_index < 0:
		return false
	card.state = CardInstance.STATE_LISTED
	card.shelf_index = shelf_index
	card.listed_price = price
	if emit_signals:
		EventBus.card_listed.emit(card_id, shelf_index, price)
		EventBus.card_updated.emit(card_id)
	return true


func set_card_delisted(card_id: String, emit_signals: bool = true) -> bool:
	var card := get_card(card_id)
	if card == null or card.state != CardInstance.STATE_LISTED:
		return false
	var old_shelf := card.shelf_index
	card.state = CardInstance.STATE_IN_WAREHOUSE
	card.shelf_index = -1
	card.listed_price = 0
	if emit_signals:
		EventBus.card_delisted.emit(card_id, old_shelf)
		EventBus.card_updated.emit(card_id)
	return true


func mark_card_sold(card_id: String, customer_id: String, price: int, emit_signals: bool = true) -> bool:
	var card := get_card(card_id)
	if card == null or card.state != CardInstance.STATE_LISTED:
		return false
	card.state = CardInstance.STATE_SOLD
	card.shelf_index = -1
	card.listed_price = price
	if emit_signals:
		EventBus.card_sold.emit(card_id, customer_id, price)
		EventBus.card_updated.emit(card_id)
	return true


func equip_card(card_id: String) -> bool:
	var card := get_card(card_id)
	if card == null or card.state != CardInstance.STATE_IN_WAREHOUSE:
		return false
	var defaults := GameData.get_economy_defaults()
	var max_slots := maxi(1, int(defaults.get("max_equipped_cards_p0", 1)))
	# 防坏档重复 ID 导致死循环：先清理非法/重复项并设安全上限
	_sanitize_equipped_ids()
	var safety := equipped_card_ids.size() + 2
	while equipped_card_ids.size() >= max_slots and safety > 0:
		safety -= 1
		var old_id: String = equipped_card_ids[0]
		if not unequip_card(old_id):
			equipped_card_ids.remove_at(0)
	if equipped_card_ids.size() >= max_slots:
		return false
	card.state = CardInstance.STATE_EQUIPPED
	equipped_card_ids.append(card_id)
	SaveManager.mark_dirty()
	EventBus.card_updated.emit(card_id)
	return true


func unequip_card(card_id: String) -> bool:
	var card := get_card(card_id)
	if card == null or card.state != CardInstance.STATE_EQUIPPED:
		return false
	card.state = CardInstance.STATE_IN_WAREHOUSE
	while equipped_card_ids.has(card_id):
		equipped_card_ids.erase(card_id)
	SaveManager.mark_dirty()
	EventBus.card_updated.emit(card_id)
	return true


func _sanitize_equipped_ids() -> void:
	var clean: Array[String] = []
	var seen: Dictionary = {}
	for cid in equipped_card_ids:
		if seen.has(cid):
			continue
		var c := get_card(cid)
		if c != null and c.state == CardInstance.STATE_EQUIPPED:
			seen[cid] = true
			clean.append(cid)
	equipped_card_ids = clean


func get_primary_equipped_card() -> CardInstance:
	_sanitize_equipped_ids()
	if equipped_card_ids.is_empty():
		return null
	return get_card(equipped_card_ids[0])


func plate_rules() -> Dictionary:
	var cfg: Dictionary = GameData.cards_config.get("master_plate", {})
	return {
		"enabled": bool(cfg.get("enabled", true)),
		"craft_material_cost": maxi(0, int(cfg.get("craft_material_cost", 3))),
		"replica_material_cost": maxi(0, int(cfg.get("replica_material_cost", 2))),
		"max_copies": maxi(1, int(cfg.get("max_copies", 6)))
	}


func craft_master_plate(card_id: String) -> Dictionary:
	return _commit_plate(get_card(card_id), false)


func produce_replica_from_plate(plate_card_id: String) -> Dictionary:
	return _commit_plate(get_card(plate_card_id), true)


func _commit_plate(plate: CardInstance, copying: bool) -> Dictionary:
	var rules := plate_rules()
	var required := CardInstance.STATE_MASTER_PLATE if copying else CardInstance.STATE_IN_WAREHOUSE
	if not rules.enabled or plate == null or plate.state != required or plate.source == "replica":
		return {"ok": false, "error": "卡牌不可制版或复刻"}
	if copying and plate.replica_remaining <= 0:
		return {"ok": false, "error": "母版复刻次数已用完"}
	var cost := int(rules.replica_material_cost if copying else rules.craft_material_cost)
	var reason := "produce_replica" if copying else "craft_master_plate"
	var materials := EconomyManager.materials
	var ledger := EconomyManager.ledger.duplicate(true)
	var remaining := plate.replica_remaining
	var seq := _next_card_seq
	if not EconomyManager.spend_materials(cost, reason, plate.card_id, false):
		return {"ok": false, "error": "材料不足，需要 %d 材料" % cost}
	var result := plate
	if copying:
		plate.replica_remaining -= 1
		result = CardInstance.from_dict(plate.to_dict())
		result.card_id = generate_card_id()
		result.source = "replica"
		result.display_name = plate.display_name + " [复刻]"
		result.created_at_unix = int(Time.get_unix_time_from_system())
		result.state = CardInstance.STATE_IN_WAREHOUSE
		result.replica_remaining = 0
		result.is_starter_grant = false
		cards[result.card_id] = result
	else:
		plate.state = CardInstance.STATE_MASTER_PLATE
		plate.replica_remaining = int(rules.max_copies)
	if not SaveManager.save_game():
		if copying:
			cards.erase(result.card_id)
		_next_card_seq = seq
		plate.state = required
		plate.replica_remaining = remaining
		EconomyManager.materials = materials
		EconomyManager.ledger = ledger
		return {"ok": false, "error": "保存失败，已撤销本次操作"}
	EventBus.economy_changed.emit(EconomyManager.gold, EconomyManager.materials, reason)
	if copying:
		EventBus.card_created.emit(result.card_id, result.source)
	EventBus.card_updated.emit(plate.card_id)
	return {"ok": true, "card": result, "card_id": result.card_id, "replica_remaining": plate.replica_remaining}


func start_expedition(map_seed: int, theme_id: String = "forest") -> Dictionary:
	if theme_id not in ["forest", "mine"]:
		return {"ok": false, "error": "未知地牢主题"}
	if has_active_expedition():
		return {"ok": false, "error": "已有进行中的出征，无法重复开局"}
	var card := get_primary_equipped_card()
	if card == null or card.state != CardInstance.STATE_EQUIPPED:
		return {"ok": false, "error": "未装备有效出征卡牌"}

	# 事务前快照，持久化失败可完整回滚（含 VC 金融男开局唯一一次 50 金扣费）
	var prev_penalties := EconomyManager.pending_battle_penalties.duplicate(true)
	var prev_equipped := equipped_card_ids.duplicate()
	var prev_gold := EconomyManager.gold
	var prev_ledger := EconomyManager.ledger.duplicate(true)
	var run_id := "run_%05d_%d" % [_next_run_seq, map_seed]
	_next_run_seq += 1

	var vc_paid := false
	for aid in card.get_affix_ids():
		if aid == "venture_capitalist":
			if EconomyManager.can_afford_gold(50) and EconomyManager.spend_gold(50, "vc_finance_upfront", run_id):
				vc_paid = true
			break

	var run_penalties := EconomyManager.consume_pending_battle_penalties()
	card.state = CardInstance.STATE_IN_EXPEDITION
	equipped_card_ids.erase(card.card_id)
	active_expedition = {
		"run_id": run_id,
		"card_id": card.card_id,
		"map_seed": map_seed,
		"theme_id": theme_id,
		"battle_penalties": run_penalties,
		"vc_paid_upfront": vc_paid,
		"current_coord": [0, 0],
		"cleared_coords": [[0, 0]],
		"claimed_reward_coords": [],
		"visited_coords": [[0, 0]],
		"earned_gold": 0,
		"earned_materials": 0,
		"monsters_killed": 0,
		"hero_hp": -1.0,
		"revive_used": false,
		"revived_bonus_active": false,
		"shrine_atk_bonus": 0.0
	}

	if not SaveManager.save_game():
		_next_run_seq -= 1
		# 原子回滚（连同 VC 扣费一并回滚）
		card.state = CardInstance.STATE_EQUIPPED
		equipped_card_ids = prev_equipped
		active_expedition.clear()
		EconomyManager.pending_battle_penalties = prev_penalties
		EconomyManager.gold = prev_gold
		EconomyManager.ledger = prev_ledger
		return {"ok": false, "error": "出征锁定存档失败，已回滚"}

	EventBus.expedition_started.emit(card.card_id, map_seed)
	EventBus.card_updated.emit(card.card_id)
	return {"ok": true, "run_id": run_id, "card": card, "expedition": active_expedition.duplicate(true)}


func commit_expedition_checkpoint(patch: Dictionary, gold_cost: int = 0, cost_reason: String = "") -> bool:
	if not has_active_expedition():
		return false
	var prev_exp := active_expedition.duplicate(true)
	var prev_gold := EconomyManager.gold
	var prev_ledger := EconomyManager.ledger.duplicate(true)

	if gold_cost > 0:
		if not EconomyManager.spend_gold(gold_cost, cost_reason, str(active_expedition.get("run_id", ""))):
			return false
	for k in patch.keys():
		active_expedition[k] = patch[k].duplicate(true) if (typeof(patch[k]) == TYPE_DICTIONARY or typeof(patch[k]) == TYPE_ARRAY) else patch[k]

	if not SaveManager.save_game():
		active_expedition = prev_exp
		EconomyManager.gold = prev_gold
		EconomyManager.ledger = prev_ledger
		return false
	return true


func finish_expedition(run_id: String, result: Dictionary) -> Dictionary:
	if run_id == "" or run_id in settled_run_ids:
		return {"ok": false, "error": "该出征局已结算或局标识无效（幂等拒绝）"}
	if not has_active_expedition() or str(active_expedition.get("run_id", "")) != run_id:
		return {"ok": false, "error": "出征局标识不匹配，拒绝迟到/过期回调"}

	var cid := str(active_expedition.get("card_id", ""))
	var card := get_card(cid)
	if card == null or card.state != CardInstance.STATE_IN_EXPEDITION:
		return {"ok": false, "error": "出征卡牌状态异常，保留原锁待恢复"}

	var reward_gold := maxi(0, int(result.get("reward_gold", 0)))
	var reward_materials := maxi(0, int(result.get("reward_materials", 0)))

	# 保存前快照
	var prev_settled := settled_run_ids.duplicate()
	var prev_expedition := active_expedition.duplicate(true)
	var prev_gold := EconomyManager.gold
	var prev_materials := EconomyManager.materials
	var prev_ledger := EconomyManager.ledger.duplicate(true)

	card.state = CardInstance.STATE_CONSUMED
	active_expedition.clear()
	settled_run_ids.append(run_id)
	if settled_run_ids.size() > 100:
		settled_run_ids.pop_front()

	if reward_gold > 0:
		EconomyManager.add_gold(reward_gold, "expedition_reward", run_id)
	if reward_materials > 0:
		EconomyManager.add_materials(reward_materials, "expedition_reward", run_id)

	if not SaveManager.save_game():
		# 原子回滚
		card.state = CardInstance.STATE_IN_EXPEDITION
		active_expedition = prev_expedition
		settled_run_ids = prev_settled
		EconomyManager.gold = prev_gold
		EconomyManager.materials = prev_materials
		EconomyManager.ledger = prev_ledger
		return {"ok": false, "error": "出征结算落盘失败，已保留原局状态"}

	var final_result := result.duplicate(true)
	final_result["run_id"] = run_id
	EventBus.card_updated.emit(cid)
	EventBus.expedition_ended.emit(cid, final_result)
	return {"ok": true, "run_id": run_id, "card_id": cid, "result": final_result}


func recycle_card(card_id: String) -> int:
	var card := get_card(card_id)
	if card == null or card.state != CardInstance.STATE_IN_WAREHOUSE:
		return -1
	if card.source == "replica":
		return -1
	var defaults := GameData.get_economy_defaults()
	var ratio: float = float(defaults.get("recycle_refund_ratio", 0.35))
	var refund: int = maxi(5, int(round(float(calculate_card_value(card)) * ratio)))
	card.state = CardInstance.STATE_CONSUMED
	EconomyManager.add_gold(refund, "card_recycle", card_id)
	SaveManager.mark_dirty()
	EventBus.card_updated.emit(card_id)
	return refund


func can_claim_bankruptcy_starter(has_active_draft: bool) -> bool:
	if has_active_draft or has_active_expedition():
		return false
	if get_active_playable_card_count() > 0:
		return false
	return EconomyManager.gold < GameData.get_cheapest_blank_card_price()


func serialize() -> Dictionary:
	_sanitize_equipped_ids()
	var serialized_cards: Array[Dictionary] = []
	for card in cards.values():
		serialized_cards.append(card.to_dict())
	return {
		"next_card_seq": _next_card_seq,
		"next_run_seq": _next_run_seq,
		"equipped_card_ids": equipped_card_ids.duplicate(),
		"active_expedition": active_expedition.duplicate(true),
		"settled_run_ids": settled_run_ids.duplicate(),
		"cards": serialized_cards
	}


func deserialize(data: Dictionary) -> void:
	reset_all()
	_next_card_seq = maxi(1, int(data.get("next_card_seq", 1)))
	_next_run_seq = maxi(1, int(data.get("next_run_seq", 1)))
	for raw_card in data.get("cards", []):
		if typeof(raw_card) == TYPE_DICTIONARY:
			var card := CardInstance.from_dict(raw_card)
			if card.card_id != "" and not cards.has(card.card_id):
				cards[card.card_id] = card
	for eid in data.get("equipped_card_ids", []):
		var cid := str(eid)
		if not equipped_card_ids.has(cid):
			var card := get_card(cid)
			if card != null and card.state == CardInstance.STATE_EQUIPPED:
				equipped_card_ids.append(cid)
	var raw_exp = data.get("active_expedition", {})
	if typeof(raw_exp) == TYPE_DICTIONARY and str(raw_exp.get("run_id", "")) != "":
		var exp_cid := str(raw_exp.get("card_id", ""))
		var exp_card := get_card(exp_cid)
		if exp_card != null and exp_card.state == CardInstance.STATE_IN_EXPEDITION:
			active_expedition = raw_exp.duplicate(true)
	for rid in data.get("settled_run_ids", []):
		var s := str(rid)
		if s != "" and not settled_run_ids.has(s):
			settled_run_ids.append(s)
