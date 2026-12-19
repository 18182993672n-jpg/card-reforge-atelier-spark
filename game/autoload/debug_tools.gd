extends Node
## S10 策划调试与验证工具 (Autoload: DebugTools)

var fixed_map_seed: int = -1
var debug_logs: Array[String] = []


func log_event(msg: String) -> void:
	var line := "[%d] %s" % [int(Time.get_unix_time_from_system()), msg]
	debug_logs.append(line)
	if debug_logs.size() > 100:
		debug_logs.pop_front()


func grant_gold(amount: int = 500) -> void:
	EconomyManager.add_gold(amount, "debug_grant", "s10")
	log_event("Debug 加金币 +%d" % amount)


func grant_materials(amount: int = 20) -> void:
	EconomyManager.add_materials(amount, "debug_grant", "s10")
	log_event("Debug 加材料 +%d" % amount)


func inject_affix_into_draft(slot_index: int, affix_id: String) -> Dictionary:
	var res := CardForgeSystem.reforge_slot(slot_index, affix_id)
	log_event("Debug 注入词条 slot=%d id=%s ok=%s" % [slot_index, affix_id, str(res.get("ok", false))])
	return res


func force_spawn_customer(archetype_id: String = "") -> Dictionary:
	var cust := ShopManager.spawn_customer(archetype_id)
	log_event("Debug 生成顾客: %s" % str(cust.get("name", "")))
	return cust


func set_fixed_seed(seed_val: int) -> void:
	fixed_map_seed = seed_val
	CardForgeSystem.set_rng_seed(seed_val)
	ShopManager.set_rng_seed(seed_val)
	log_event("Debug 锁定随机种子: %d" % seed_val)
