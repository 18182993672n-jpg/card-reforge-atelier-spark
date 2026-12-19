extends Node
## S02 店铺经营规则子系统：货架、顾客生成、绑定报价原子成交、限时 Modifier (Autoload: ShopManager)

const MAX_SALES_LOG := 100

var shelves: Array[String] = [] # shelf_index -> card_id ("" 表示空位)
var active_modifiers: Array[Dictionary] = []
var sales_log: Array[Dictionary] = []
var stats: Dictionary = {
	"total_revenue": 0,
	"total_visitors": 0,
	"total_sales": 0,
	"total_no_buy": 0
}
var _next_customer_seq: int = 1
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	reset_all()


func reset_all() -> void:
	var cfg := GameData.get_shop_config()
	var shelf_count: int = int(cfg.get("shelf_count", 6))
	shelves.clear()
	for i in range(shelf_count):
		shelves.append("")
	active_modifiers.clear()
	sales_log.clear()
	stats = {
		"total_revenue": 0,
		"total_visitors": 0,
		"total_sales": 0,
		"total_no_buy": 0
	}
	_next_customer_seq = 1


func set_rng_seed(seed_val: int) -> void:
	_rng.seed = seed_val


func get_shelf_count() -> int:
	return shelves.size()


func get_first_empty_shelf() -> int:
	for i in range(shelves.size()):
		if shelves[i] == "":
			return i
	return -1


func list_card_on_shelf(card_id: String, shelf_index: int = -1, custom_price: int = -1) -> Dictionary:
	var card := InventoryManager.get_card(card_id)
	if card == null or card.state != CardInstance.STATE_IN_WAREHOUSE:
		return {"ok": false, "error": "卡牌不在仓库或已被占用"}

	if card.source == "replica":
		return {"ok": false, "error": "复刻卡仅限出征"}
	var target_shelf := shelf_index if shelf_index >= 0 else get_first_empty_shelf()
	if target_shelf < 0 or target_shelf >= shelves.size():
		return {"ok": false, "error": "货架已满或货架索引无效"}
	if shelves[target_shelf] != "":
		return {"ok": false, "error": "该货架位已有商品"}

	var est := InventoryManager.calculate_card_value(card)
	var val_cfg := GameData.get_valuation_config()
	var max_ratio: float = float(val_cfg.get("max_price_ratio", 2.5))
	var final_price: int = est if custom_price <= 0 else clampi(custom_price, 1, maxi(10, int(round(est * max_ratio))))

	# 先完成状态与货架双写，再发信号，避免监听者看到半成品
	if not InventoryManager.set_card_listed(card_id, target_shelf, final_price, false):
		return {"ok": false, "error": "上架状态切换失败"}
	shelves[target_shelf] = card_id
	SaveManager.mark_dirty()
	EventBus.card_listed.emit(card_id, target_shelf, final_price)
	EventBus.card_updated.emit(card_id)
	return {"ok": true, "shelf_index": target_shelf, "price": final_price, "estimated_value": est}


func delist_shelf(shelf_index: int) -> bool:
	if shelf_index < 0 or shelf_index >= shelves.size():
		return false
	var card_id := shelves[shelf_index]
	if card_id == "":
		return false
	if not InventoryManager.set_card_delisted(card_id, false):
		return false
	shelves[shelf_index] = ""
	SaveManager.mark_dirty()
	EventBus.card_delisted.emit(card_id, shelf_index)
	EventBus.card_updated.emit(card_id)
	return true


func add_timed_modifier(modifier_id: String, duration_sec: float, params: Dictionary) -> void:
	var now := int(Time.get_unix_time_from_system())
	var entry := {
		"id": modifier_id,
		"expires_at": now + int(round(duration_sec)),
		"params": params.duplicate(true)
	}
	for i in range(active_modifiers.size()):
		if str(active_modifiers[i].get("id", "")) == modifier_id:
			active_modifiers[i] = entry
			EventBus.shop_modifier_added.emit(entry)
			SaveManager.mark_dirty()
			return
	active_modifiers.append(entry)
	EventBus.shop_modifier_added.emit(entry)
	SaveManager.mark_dirty()


func purge_expired_modifiers() -> void:
	var now := int(Time.get_unix_time_from_system())
	var kept: Array[Dictionary] = []
	for m in active_modifiers:
		if int(m.get("expires_at", 0)) > now:
			kept.append(m)
	active_modifiers = kept


func get_customer_spawn_rate_multiplier() -> float:
	purge_expired_modifiers()
	var mult := 1.0
	for m in active_modifiers:
		var params: Dictionary = m.get("params", {})
		mult += float(params.get("customer_spawn_rate_mult", 0.0))
	return clampf(mult, 0.1, 3.0)


func spawn_customer(forced_archetype_id: String = "") -> Dictionary:
	purge_expired_modifiers()
	var cfg := GameData.get_shop_config()
	var archetypes: Array = cfg.get("customer_archetypes", [])
	if archetypes.is_empty():
		return {}

	var chosen: Dictionary = archetypes[0]
	if forced_archetype_id != "":
		for a in archetypes:
			if str(a.get("id", "")) == forced_archetype_id:
				chosen = a
				break
	else:
		chosen = archetypes[_rng.randi_range(0, archetypes.size() - 1)]

	var b_range: Array = chosen.get("budget_range", [50, 180])
	var budget := _rng.randi_range(int(b_range[0]), int(b_range[1]))
	var customer := {
		"customer_id": "cust_%05d" % _next_customer_seq,
		"archetype_id": str(chosen.get("id", "generic")),
		"name": str(chosen.get("name", "冒险顾客")),
		"preferred_tags": chosen.get("preferred_tags", []).duplicate(),
		"budget": budget,
		"price_sensitivity": float(chosen.get("price_sensitivity", 1.0)),
		"base_buy_likelihood": float(chosen.get("base_buy_likelihood", 0.55)),
		"sprite_prefix": str(chosen.get("sprite_prefix", "cust_rookie")),
		"sprite_folder": str(chosen.get("sprite_folder", ""))
	}
	_next_customer_seq += 1
	stats["total_visitors"] = int(stats["total_visitors"]) + 1
	EventBus.customer_arrived.emit(customer)
	return customer


func evaluate_purchase(customer: Dictionary, shelf_index: int) -> Dictionary:
	if shelf_index < 0 or shelf_index >= shelves.size():
		return {"will_buy": false, "reason": "货架无效"}
	var card_id := shelves[shelf_index]
	if card_id == "":
		return {"will_buy": false, "reason": "货架为空"}
	var card := InventoryManager.get_card(card_id)
	if card == null or card.state != CardInstance.STATE_LISTED:
		return {"will_buy": false, "reason": "商品已售出"}

	var budget := int(customer.get("budget", 100))
	if card.listed_price > budget:
		return {"will_buy": false, "reason": "这个也太贵了...", "card_id": card_id, "quoted_price": card.listed_price}

	var est := maxi(1, InventoryManager.calculate_card_value(card))
	var price_ratio := float(card.listed_price) / float(est)
	var pref_tags: Array = customer.get("preferred_tags", [])
	var tag_hits := 0
	for aid in card.get_affix_ids():
		var affix := GameData.get_affix(aid)
		for t in affix.get("tags", []):
			if t in pref_tags:
				tag_hits += 1

	var likelihood := float(customer.get("base_buy_likelihood", 0.55))
	likelihood += float(tag_hits) * 0.14
	var sensitivity := float(customer.get("price_sensitivity", 1.0))
	if price_ratio > 1.0:
		likelihood -= (price_ratio - 1.0) * 0.65 * sensitivity
	else:
		likelihood += (1.0 - price_ratio) * 0.25

	likelihood = clampf(likelihood, 0.05, 0.96)
	var roll := _rng.randf()
	var will_buy := roll <= likelihood
	return {
		"will_buy": will_buy,
		"chance": likelihood,
		"tag_hits": tag_hits,
		"card_id": card_id,
		"quoted_price": card.listed_price,
		"reason": "正合我意，买了！" if will_buy else "词条不太对胃口..."
	}


func complete_purchase(customer: Dictionary, shelf_index: int, expected_card_id: String = "", expected_price: int = -1) -> Dictionary:
	if shelf_index < 0 or shelf_index >= shelves.size():
		return {"ok": false, "error": "货架无效"}
	var card_id := shelves[shelf_index]
	if card_id == "":
		return {"ok": false, "error": "商品已被其他顾客买走"}
	if expected_card_id != "" and card_id != expected_card_id:
		return {"ok": false, "error": "货架商品已更换，报价失效"}
	var card := InventoryManager.get_card(card_id)
	if card == null or card.state != CardInstance.STATE_LISTED or card.shelf_index != shelf_index:
		shelves[shelf_index] = ""
		return {"ok": false, "error": "卡牌状态失效"}

	var price := card.listed_price
	if expected_price > 0 and price != expected_price:
		return {"ok": false, "error": "商品标价已变更，报价失效"}
	var budget := int(customer.get("budget", 0))
	if price > budget:
		return {"ok": false, "error": "商品标价超过顾客预算，拒绝成交"}

	var cust_id := str(customer.get("customer_id", "cust_unknown"))
	# 事务前快照，确保落盘失败可完整回滚
	var prev_gold := EconomyManager.gold
	var prev_ledger := EconomyManager.ledger.duplicate(true)
	var prev_stats := stats.duplicate(true)
	var prev_sales_len := sales_log.size()

	if not InventoryManager.mark_card_sold(card_id, cust_id, price, false):
		return {"ok": false, "error": "状态切换失败"}

	shelves[shelf_index] = ""
	EconomyManager.add_gold(price, "card_sold", card_id)
	stats["total_revenue"] = int(stats["total_revenue"]) + price
	stats["total_sales"] = int(stats["total_sales"]) + 1
	var log_entry := {
		"timestamp": int(Time.get_unix_time_from_system()),
		"customer_id": cust_id,
		"customer_name": str(customer.get("name", "顾客")),
		"card_id": card_id,
		"card_name": card.display_name,
		"price": price,
		"bought": true
	}
	_append_sales_log(log_entry)

	if not SaveManager.save_game():
		# 原子回滚
		card.state = CardInstance.STATE_LISTED
		card.shelf_index = shelf_index
		card.listed_price = price
		shelves[shelf_index] = card_id
		EconomyManager.gold = prev_gold
		EconomyManager.ledger = prev_ledger
		stats = prev_stats
		while sales_log.size() > prev_sales_len:
			sales_log.pop_back()
		return {"ok": false, "error": "成交存档失败，已回滚交易"}

	EventBus.card_sold.emit(card_id, cust_id, price)
	EventBus.card_updated.emit(card_id)
	EventBus.customer_left.emit(cust_id, true)
	return {"ok": true, "price": price, "card_id": card_id}


func record_customer_no_buy(customer: Dictionary, reason: String = "没找到喜欢的商品") -> void:
	var cust_id := str(customer.get("customer_id", "cust_unknown"))
	stats["total_no_buy"] = int(stats["total_no_buy"]) + 1
	_append_sales_log({
		"timestamp": int(Time.get_unix_time_from_system()),
		"customer_id": cust_id,
		"customer_name": str(customer.get("name", "顾客")),
		"card_id": "",
		"card_name": "",
		"price": 0,
		"bought": false,
		"reason": reason
	})
	EventBus.customer_left.emit(cust_id, false)


func _append_sales_log(entry: Dictionary) -> void:
	sales_log.append(entry)
	if sales_log.size() > MAX_SALES_LOG:
		sales_log.pop_front()


func serialize() -> Dictionary:
	purge_expired_modifiers()
	return {
		"shelves": shelves.duplicate(),
		"active_modifiers": active_modifiers.duplicate(true),
		"sales_log": sales_log.duplicate(true),
		"stats": stats.duplicate(true),
		"next_customer_seq": _next_customer_seq
	}


func deserialize(data: Dictionary) -> void:
	reset_all()
	var saved_shelves: Array = data.get("shelves", [])
	var seen_cards: Dictionary = {}
	for i in range(mini(shelves.size(), saved_shelves.size())):
		var cid := str(saved_shelves[i])
		if cid != "" and not seen_cards.has(cid):
			var card := InventoryManager.get_card(cid)
			if card != null and card.state == CardInstance.STATE_LISTED and card.shelf_index == i:
				shelves[i] = cid
				seen_cards[cid] = true
	active_modifiers.clear()
	for m in data.get("active_modifiers", []):
		if typeof(m) == TYPE_DICTIONARY:
			active_modifiers.append(m.duplicate(true))
	purge_expired_modifiers()
	sales_log.clear()
	for entry in data.get("sales_log", []):
		if typeof(entry) == TYPE_DICTIONARY:
			sales_log.append(entry.duplicate(true))
	var saved_stats = data.get("stats", {})
	if typeof(saved_stats) == TYPE_DICTIONARY:
		for k in stats.keys():
			stats[k] = int(saved_stats.get(k, stats[k]))
	_next_customer_seq = int(data.get("next_customer_seq", 1))
