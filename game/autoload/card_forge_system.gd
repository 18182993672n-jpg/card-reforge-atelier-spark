extends Node
## A 系统：制卡器规则引擎（买白卡、二层概率抽取、原子重铸、即时词条触发）(Autoload: CardForgeSystem)

var active_draft: CardInstance = null
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


func set_rng_seed(seed_val: int) -> void:
	_rng.seed = seed_val


func has_active_draft() -> bool:
	return active_draft != null and active_draft.state == CardInstance.STATE_DRAFTING


func get_reforge_cost(card: CardInstance = null) -> int:
	var target := card if card != null else active_draft
	if target == null:
		return 0
	var blank_cfg := GameData.get_blank_card_config(target.card_type)
	var base_cost: float = float(blank_cfg.get("reforge_cost", 15))
	return maxi(1, int(round(base_cost * target.reforge_cost_mult)))


func start_new_card(card_type: String, is_free_starter: bool = false) -> Dictionary:
	if has_active_draft():
		return {"ok": false, "error": "当前已有制作中的卡牌，请先完成制作"}

	var actual_type := card_type
	if is_free_starter:
		if not InventoryManager.can_claim_bankruptcy_starter(has_active_draft()):
			return {"ok": false, "error": "不符合破产保底领取条件"}
		var defaults := GameData.get_economy_defaults()
		actual_type = str(defaults.get("bankruptcy_free_card_type", "light_3"))

	var blank_cfg := GameData.get_blank_card_config(actual_type)
	if blank_cfg.is_empty():
		return {"ok": false, "error": "未知白卡规格: %s" % actual_type}

	var price: int = 0 if is_free_starter else int(blank_cfg.get("price", blank_cfg.get("cost", 40)))
	if not is_free_starter and not EconomyManager.can_afford_gold(price):
		return {"ok": false, "error": "金币不足，无法购买该白卡"}

	if price > 0 and not EconomyManager.spend_gold(price, "buy_blank_card", actual_type):
		return {"ok": false, "error": "扣款失败"}

	var slot_count := int(blank_cfg.get("slots", blank_cfg.get("slot_count", 3)))
	var base_reforges := int(blank_cfg.get("base_reforges_per_slot", 3))
	var display_name := str(blank_cfg.get("name", "%d槽卡牌" % slot_count))
	var card_id := InventoryManager.generate_card_id()
	var card_seed := _rng.randi()

	active_draft = CardInstance.create_new(
		card_id, actual_type, display_name, slot_count, base_reforges, price, card_seed, is_free_starter
	)

	var rules := GameData.get_forge_rules()
	var immediate_logs: Array[String] = []
	if bool(rules.get("auto_fill_initial_slots", true)):
		var i := 0
		var initial_slots := active_draft.get_slot_count()
		while i < initial_slots and i < active_draft.get_slot_count():
			if str(active_draft.slots[i].get("affix_id", "")) == "":
				var rolled := roll_affix_for_card(active_draft, i)
				if not rolled.is_empty():
					var aid := str(rolled.get("id", ""))
					active_draft.slots[i]["affix_id"] = aid
					active_draft.roll_history.append({"action": "initial", "slot": i, "affix_id": aid})
					immediate_logs.append_array(_apply_immediate_affix(active_draft, i, rolled, false))
			i += 1

	active_draft.estimated_value = InventoryManager.calculate_card_value(active_draft)
	EventBus.draft_changed.emit(active_draft.to_dict())
	SaveManager.mark_dirty()
	return {"ok": true, "card": active_draft, "immediate_logs": immediate_logs}


func claim_bankruptcy_starter_card() -> Dictionary:
	if not InventoryManager.can_claim_bankruptcy_starter(has_active_draft()):
		return {"ok": false, "error": "不符合破产保底领取条件"}
	var defaults := GameData.get_economy_defaults()
	var starter_type := str(defaults.get("bankruptcy_free_card_type", "light_3"))
	return start_new_card(starter_type, true)


func roll_empty_slot(slot_index: int) -> Dictionary:
	if not has_active_draft():
		return {"ok": false, "error": "没有制作中的卡牌"}
	if not active_draft.pending_preview.is_empty():
		return {"ok": false, "error": "预览确认期间禁止抽取空槽，请先确认或放弃预览"}
	if slot_index < 0 or slot_index >= active_draft.get_slot_count():
		return {"ok": false, "error": "槽位越界"}
	if str(active_draft.slots[slot_index].get("affix_id", "")) != "":
		return {"ok": false, "error": "该槽位已有词条，请使用重铸"}

	var rolled := roll_affix_for_card(active_draft, slot_index)
	if rolled.is_empty():
		return {"ok": false, "error": "无可用候选词条"}
	var aid := str(rolled.get("id", ""))
	active_draft.slots[slot_index]["affix_id"] = aid
	active_draft.roll_history.append({"action": "open_slot", "slot": slot_index, "affix_id": aid})
	var logs := _apply_immediate_affix(active_draft, slot_index, rolled, false)
	active_draft.estimated_value = InventoryManager.calculate_card_value(active_draft)
	EventBus.draft_changed.emit(active_draft.to_dict())
	SaveManager.mark_dirty()
	return {"ok": true, "affix": rolled, "immediate_logs": logs}


func reforge_slot(slot_index: int, forced_affix_id: String = "") -> Dictionary:
	if not has_active_draft():
		return {"ok": false, "error": "没有制作中的卡牌"}
	if slot_index < 0 or slot_index >= active_draft.get_slot_count():
		return {"ok": false, "error": "槽位越界"}
	if not active_draft.pending_preview.is_empty():
		return {"ok": false, "error": "请先确认或放弃当前预览词条"}

	var slot: Dictionary = active_draft.slots[slot_index]
	var remaining := int(slot.get("remaining_reforges", 0))
	var rules := GameData.get_forge_rules()
	var allow_danger := bool(rules.get("enable_dangerous_reforge", false))
	var blank_cfg := GameData.get_blank_card_config(active_draft.card_type)
	var max_danger := int(blank_cfg.get("dangerous_reforges_per_slot", 3))
	var danger_used := int(slot.get("dangerous_used", 0))
	var chances: Array = blank_cfg.get("dangerous_break_chances", [])
	if remaining <= 0 and (danger_used < 0 or danger_used >= chances.size()):
		return {"ok": false, "error": "危险重铸次数或概率配置无效"}

	if remaining <= 0 and (not allow_danger or danger_used >= max_danger):
		return {"ok": false, "error": "该槽位已无剩余重铸次数"}

	var cost := get_reforge_cost(active_draft)
	if not EconomyManager.can_afford_gold(cost):
		return {"ok": false, "error": "金币不足，需要 %d 金币" % cost}

	# 先选定候选词条，避免扣钱后才发现无候选
	var rng_before := _rng.state
	var new_affix: Dictionary = {}
	if forced_affix_id != "":
		new_affix = GameData.get_affix(forced_affix_id)
		if new_affix.is_empty():
			return {"ok": false, "error": "指定词条不存在: %s" % forced_affix_id}
		if not _is_affix_compatible(active_draft, slot_index, new_affix):
			return {"ok": false, "error": "指定词条与当前卡面冲突或互斥"}
	else:
		new_affix = roll_affix_for_card(active_draft, slot_index)
		if new_affix.is_empty():
			return {"ok": false, "error": "候选词条池为空，已回滚未扣费"}

	# 原子扣费与扣次
	var breaks := remaining <= 0 and _rng.randf() < float(chances[danger_used])
	var gold_before := EconomyManager.gold
	var ledger_before: Array = EconomyManager.ledger.duplicate(true) if breaks else []
	if not EconomyManager.spend_gold(cost, "reforge_slot", active_draft.card_id, not breaks):
		return {"ok": false, "error": "扣费失败"}
	if breaks:
		var broken := active_draft
		active_draft = null
		if not SaveManager.save_game():
			active_draft = broken
			EconomyManager.gold = gold_before
			EconomyManager.ledger.assign(ledger_before)
			_rng.state = rng_before
			return {"ok": false, "error": "存档失败，已撤销危险重铸"}
		broken.state = CardInstance.STATE_CONSUMED
		EventBus.economy_changed.emit(EconomyManager.gold, EconomyManager.materials, "reforge_slot")
		EventBus.draft_changed.emit({})
		return {"ok": true, "destroyed": true, "card_id": broken.card_id}
	active_draft.accumulated_cost += cost

	if remaining > 0:
		slot["remaining_reforges"] = remaining - 1
	else:
		slot["dangerous_used"] = danger_used + 1

	var mode := str(rules.get("reforge_mode", "overwrite"))
	if mode == "preview_confirm":
		active_draft.pending_preview = {
			"slot_index": slot_index,
			"affix_id": str(new_affix.get("id", "")),
			"old_affix_id": str(slot.get("affix_id", ""))
		}
		EventBus.draft_changed.emit(active_draft.to_dict())
		SaveManager.mark_dirty()
		return {"ok": true, "mode": "preview_confirm", "preview_affix": new_affix}

	return _commit_slot_affix(slot_index, new_affix)


func confirm_preview() -> Dictionary:
	if not has_active_draft() or active_draft.pending_preview.is_empty():
		return {"ok": false, "error": "没有待确认的预览词条"}
	var slot_index := int(active_draft.pending_preview.get("slot_index", -1))
	var aid := str(active_draft.pending_preview.get("affix_id", ""))
	var expected_old := str(active_draft.pending_preview.get("old_affix_id", ""))
	if slot_index < 0 or slot_index >= active_draft.get_slot_count():
		return {"ok": false, "error": "预览槽位已失效，保留预览"}
	if str(active_draft.slots[slot_index].get("affix_id", "")) != expected_old:
		return {"ok": false, "error": "原槽词条已变动，拒绝提交预览"}
	var affix := GameData.get_affix(aid)
	if affix.is_empty() or not _is_affix_compatible(active_draft, slot_index, affix):
		return {"ok": false, "error": "预览词条不再兼容当前卡面"}
	active_draft.pending_preview.clear()
	return _commit_slot_affix(slot_index, affix)


func cancel_preview() -> Dictionary:
	if not has_active_draft() or active_draft.pending_preview.is_empty():
		return {"ok": false, "error": "没有待放弃的预览词条"}
	active_draft.pending_preview.clear()
	EventBus.draft_changed.emit(active_draft.to_dict())
	SaveManager.mark_dirty()
	return {"ok": true}


func _commit_slot_affix(slot_index: int, new_affix: Dictionary) -> Dictionary:
	var old_id := str(active_draft.slots[slot_index].get("affix_id", ""))
	var new_id := str(new_affix.get("id", ""))
	active_draft.slots[slot_index]["affix_id"] = new_id
	active_draft.roll_history.append({
		"action": "reforge",
		"slot": slot_index,
		"old_affix_id": old_id,
		"affix_id": new_id
	})
	var immediate_logs := _apply_immediate_affix(active_draft, slot_index, new_affix, false)
	active_draft.estimated_value = InventoryManager.calculate_card_value(active_draft)
	EventBus.draft_changed.emit(active_draft.to_dict())
	SaveManager.mark_dirty()
	return {
		"ok": true,
		"mode": "overwrite",
		"old_affix_id": old_id,
		"new_affix": new_affix,
		"immediate_logs": immediate_logs
	}


func finalize_card(custom_name: String = "") -> Dictionary:
	if not has_active_draft():
		return {"ok": false, "error": "没有制作中的卡牌"}
	if not active_draft.pending_preview.is_empty():
		return {"ok": false, "error": "请先处理右下角待确认的预览词条"}
	var old_name := active_draft.display_name
	var old_value := active_draft.estimated_value
	if custom_name.strip_edges() != "":
		active_draft.display_name = custom_name.strip_edges()
	var finished := active_draft
	active_draft = null
	if not InventoryManager.add_finalized_card(finished, false):
		active_draft = finished
		active_draft.display_name = old_name
		return {"ok": false, "error": "卡牌入库失败"}
	if not SaveManager.save_game():
		InventoryManager.cards.erase(finished.card_id)
		active_draft = finished
		active_draft.state = CardInstance.STATE_DRAFTING
		active_draft.display_name = old_name
		active_draft.estimated_value = old_value
		return {"ok": false, "error": "存档失败，草稿已保留"}
	EventBus.card_created.emit(finished.card_id, finished.source)
	EventBus.draft_changed.emit({})
	return {"ok": true, "card": finished}


func roll_affix_for_card(card: CardInstance, target_slot_index: int, p0_only: bool = false) -> Dictionary:
	var weights := GameData.get_roll_weights()
	var pol_weights: Dictionary = weights.get("polarity", {"positive": 0.50, "negative": 0.20, "chaos": 0.30})
	var cat_by_pol: Dictionary = weights.get("category_by_polarity", {})

	var polarity := _weighted_pick(pol_weights)
	var cat_weights: Dictionary = cat_by_pol.get(polarity, {})
	var category := _weighted_pick(cat_weights)

	# 1. 首选目标 (polarity, category) 池
	var pool := _filter_compatible(card, target_slot_index, GameData.get_bucket_affixes(polarity, category, p0_only))
	if not pool.is_empty():
		return pool[_rng.randi_range(0, pool.size() - 1)]

	# 2. 保底降级：同倾向其他二级分类池（防死循环）
	for alt_cat in cat_weights.keys():
		if str(alt_cat) == category:
			continue
		pool = _filter_compatible(card, target_slot_index, GameData.get_bucket_affixes(polarity, str(alt_cat), p0_only))
		if not pool.is_empty():
			return pool[_rng.randi_range(0, pool.size() - 1)]

	# 3. 终极保底：全局开放词条池
	pool = _filter_compatible(card, target_slot_index, GameData.get_all_affixes(p0_only))
	if not pool.is_empty():
		return pool[_rng.randi_range(0, pool.size() - 1)]
	return {}


func _weighted_pick(weight_map: Dictionary) -> String:
	var total := 0.0
	for v in weight_map.values():
		total += maxf(0.0, float(v))
	if total <= 0.0:
		return str(weight_map.keys()[0]) if not weight_map.is_empty() else ""
	var r := _rng.randf() * total
	var acc := 0.0
	for k in weight_map.keys():
		acc += maxf(0.0, float(weight_map[k]))
		if r <= acc:
			return str(k)
	return str(weight_map.keys()[weight_map.size() - 1])


func _filter_compatible(card: CardInstance, target_slot_index: int, candidates: Array) -> Array:
	var out: Array = []
	for affix in candidates:
		if bool(affix.get("implemented", false)) and _is_affix_compatible(card, target_slot_index, affix):
			out.append(affix)
	return out


func _is_affix_compatible(card: CardInstance, target_slot_index: int, candidate: Dictionary) -> bool:
	var rules := GameData.get_forge_rules()
	var allow_dup := bool(rules.get("allow_duplicate_affix_on_card", false))
	var cand_id := str(candidate.get("id", ""))
	var cand_groups: Array = candidate.get("exclusive_groups", [])

	for i in range(card.slots.size()):
		if i == target_slot_index:
			continue
		var other_id := str(card.slots[i].get("affix_id", ""))
		if other_id == "":
			continue
		if not allow_dup and other_id == cand_id:
			return false
		if not cand_groups.is_empty():
			var other_affix := GameData.get_affix(other_id)
			for g in other_affix.get("exclusive_groups", []):
				if g in cand_groups:
					return false
	return true


func _apply_immediate_affix(card: CardInstance, slot_index: int, affix: Dictionary, is_from_expansion: bool) -> Array[String]:
	var logs: Array[String] = []
	if str(affix.get("trigger", "")) != "on_forge_apply":
		return logs
	if is_from_expansion:
		# 边界约束：即时扩槽生成的新词条禁止再次自触发形成无穷扩槽
		return logs

	var aid := str(affix.get("id", ""))
	var rules := GameData.get_forge_rules()

	match aid:
		"tech_bro":
			var max_slots := int(rules.get("max_total_slots", 14))
			var max_triggers := int(rules.get("max_expand_triggers_per_card", 2))
			if card.expand_trigger_count < max_triggers and card.get_slot_count() < max_slots:
				var add_count := mini(3, max_slots - card.get_slot_count())
				card.expand_trigger_count += 1
				for _k in range(add_count):
					card.slots.append({
						"affix_id": "",
						"remaining_reforges": card.base_reforges_per_slot,
						"dangerous_used": 0,
						"is_extra": true
					})
				logs.append("【科技哥】生效：本卡牌新增 %d 个附加词条槽位！" % add_count)
			else:
				logs.append("【科技哥】已达槽位扩充上限，未再新增槽位。")

		"fail_exam":
			# 强制随机删除一个其他已有词条；无其他词条则删除一个其他槽位（绝不删自己）
			var filled_other_indices: Array[int] = []
			var other_indices: Array[int] = []
			for i in range(card.slots.size()):
				if i == slot_index:
					continue
				other_indices.append(i)
				if str(card.slots[i].get("affix_id", "")) != "":
					filled_other_indices.append(i)
			if not filled_other_indices.is_empty():
				var victim_idx: int = filled_other_indices[_rng.randi_range(0, filled_other_indices.size() - 1)]
				var victim_id := str(card.slots[victim_idx].get("affix_id", ""))
				card.slots[victim_idx]["affix_id"] = ""
				logs.append("【挂科】生效：槽位 %d 的词条 (%s) 被强制删除！" % [victim_idx + 1, victim_id])
			elif not other_indices.is_empty() and card.slots.size() > 1:
				var del_idx: int = other_indices[_rng.randi_range(0, other_indices.size() - 1)]
				card.slots.remove_at(del_idx)
				logs.append("【挂科】生效：卡面无其他词条，强制删除 1 个槽位！")

		"retake_course":
			# 删除除重修自身外的所有词条，刷新次数重置回白卡基础值，后续刷新价格+100%，保持当前槽位数
			for i in range(card.slots.size()):
				if i != slot_index:
					card.slots[i]["affix_id"] = ""
				card.slots[i]["remaining_reforges"] = card.base_reforges_per_slot
				card.slots[i]["dangerous_used"] = 0
			card.reforge_cost_mult += 1.0
			logs.append("【重修】生效：清空其他词条、重置刷新次数，后续重铸价格 +100%！")

		"blind_date":
			if EconomyManager.spend_gold(50, "affix_blind_date", card.card_id):
				logs.append("【相亲】生效：请客吃饭强制扣除 50 金币！")
			else:
				EconomyManager.add_pending_battle_penalty({
					"id": "blind_date_penalty",
					"source_card_id": card.card_id,
					"stat_mult": -0.5,
					"remaining_battles": 1
				})
				logs.append("【相亲】金币不足 50：下次战斗数值类属性 -50%！")

		"short_holiday":
			ShopManager.add_timed_modifier("short_holiday", 1800.0, {"customer_spawn_rate_mult": -0.20})
			logs.append("【小长假】生效：未来 30 分钟内顾客来访率降低 20%！")

	return logs


func serialize() -> Dictionary:
	return {
		"active_draft": active_draft.to_dict() if has_active_draft() else {}
	}


func deserialize(data: Dictionary) -> void:
	var raw = data.get("active_draft", {})
	if typeof(raw) == TYPE_DICTIONARY and not raw.is_empty() and str(raw.get("card_id", "")) != "":
		active_draft = CardInstance.from_dict(raw)
		active_draft.state = CardInstance.STATE_DRAFTING
	else:
		active_draft = null
