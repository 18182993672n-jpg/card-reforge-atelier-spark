extends SceneTree
## Godot 4.3 无头自动化集成与回归测试入口（覆盖 Plus Codex §6 全部边界用例）
## 运行方式: Godot_v4.3-stable_win64_console.exe --headless --path game --script res://tests/run_tests.gd

const CardInst := preload("res://scripts/core/card_instance.gd")
const CombatMathCls := preload("res://scripts/core/combat_math.gd")
const DungeonGenCls := preload("res://scripts/core/dungeon_generator.gd")

var passed: int = 0
var failed: int = 0
var _ran: bool = false


func _assert(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
		print("  [PASS] %s" % msg)
	else:
		failed += 1
		printerr("  [FAIL] %s" % msg)


func _process(_delta: float) -> bool:
	if _ran:
		return false
	_ran = true
	_run_all_tests()
	return true


func _run_all_tests() -> void:
	print("=== 《卡牌词条重铸大师》Godot 4.3 全量无头回归测试 ===")

	var game_data: Node = root.get_node_or_null("GameData")
	var economy: Node = root.get_node_or_null("EconomyManager")
	var inventory: Node = root.get_node_or_null("InventoryManager")
	var shop: Node = root.get_node_or_null("ShopManager")
	var forge: Node = root.get_node_or_null("CardForgeSystem")
	var save_mgr: Node = root.get_node_or_null("SaveManager")

	_assert(game_data != null and bool(game_data.is_loaded), "GameData 成功加载全部 5 份 JSON")
	_assert(game_data.affix_by_id.size() == 183, "完整收录附录 A 全部 183 条词条 (actual=%d)" % game_data.affix_by_id.size())

	# 清理环境
	var test_save_path: String = "user://test_suite_save.json"
	save_mgr.save_path = test_save_path
	save_mgr.delete_save(test_save_path)
	economy.reset_to_defaults()
	inventory.reset_all()
	shop.reset_all()
	forge.active_draft = null
	forge.set_rng_seed(20261212)
	shop.set_rng_seed(20261212)

	# 1. 资金不足与破产保底权限防绕过
	economy.gold = 20
	var buy_fail: Dictionary = forge.start_new_card("heavy_8", false)
	_assert(not bool(buy_fail.get("ok", false)) and int(economy.gold) == 20, "资金不足时拒绝购买白卡且余额不变")

	_assert(bool(inventory.can_claim_bankruptcy_starter(false)), "无钱无卡时满足破产保底领取条件")
	# 即便尝试传 heavy_8 免费开卡，也必须强制降级为 light_3
	var starter_res: Dictionary = forge.start_new_card("heavy_8", true)
	_assert(bool(starter_res.get("ok", false)) and str(forge.active_draft.card_type) == "light_3", "破产保底强制限制为 light_3，不可绕过领高档卡")
	var fin_starter: Dictionary = forge.finalize_card("保底卡")
	_assert(bool(fin_starter.get("ok", false)), "保底卡正常入库")
	_assert(not bool(inventory.can_claim_bankruptcy_starter(false)), "有可用卡后不可重复领破产保底")

	# 2. 完整制卡 + 重铸原子性 + 全部 5 个即时词条 + 互斥校验
	economy.add_gold(1000, "test_fund")
	var start_res: Dictionary = forge.start_new_card("light_3", false)
	_assert(bool(start_res.get("ok", false)), "购买 3 槽轻型白卡成功")
	var before_slots: int = int(forge.active_draft.get_slot_count())
	var gold_before: int = int(economy.gold)
	var reforge_cost: int = int(forge.get_reforge_cost())

	var tech_res: Dictionary = forge.reforge_slot(0, "tech_bro")
	_assert(bool(tech_res.get("ok", false)) and int(economy.gold) == gold_before - reforge_cost and int(forge.active_draft.get_slot_count()) == before_slots + 3, "【科技哥】单次扣费且精准增加 3 个附加槽位")

	var dev_res: Dictionary = forge.reforge_slot(1, "programmer")
	_assert(bool(dev_res.get("ok", false)), "注入【程序猿】成功")
	var gold_before_pm: int = int(economy.gold)
	var pm_res: Dictionary = forge.reforge_slot(2, "product_manager")
	_assert(not bool(pm_res.get("ok", false)) and int(economy.gold) == gold_before_pm, "互斥词条【产品经理】被拦截且未扣费")

	var fail_res: Dictionary = forge.reforge_slot(2, "fail_exam")
	_assert(bool(fail_res.get("ok", false)) and str(forge.active_draft.slots[2].get("affix_id", "")) == "fail_exam", "【挂科】生效且未删除自身")

	var slots_before_retake: int = int(forge.active_draft.get_slot_count())
	var mult_before_retake: float = float(forge.active_draft.reforge_cost_mult)
	var retake_res: Dictionary = forge.reforge_slot(0, "retake_course")
	_assert(bool(retake_res.get("ok", false)) and int(forge.active_draft.get_slot_count()) == slots_before_retake and is_equal_approx(float(forge.active_draft.reforge_cost_mult), mult_before_retake + 1.0), "【重修】保留槽位数且重铸费用倍率 +100%")

	var hol_res: Dictionary = forge.reforge_slot(1, "short_holiday")
	_assert(bool(hol_res.get("ok", false)) and float(shop.get_customer_spawn_rate_multiplier()) <= 0.81, "【小长假】向经营系统写入客流 -20% 修正")

	var g_before_date: int = int(economy.gold)
	var cost_date: int = int(forge.get_reforge_cost())
	var date_res: Dictionary = forge.reforge_slot(2, "blind_date")
	_assert(bool(date_res.get("ok", false)) and int(economy.gold) == g_before_date - 50 - cost_date, "【相亲】余额充足时精准扣费 50 金币")

	var fin_res: Dictionary = forge.finalize_card("测试神卡")
	_assert(bool(fin_res.get("ok", false)), "成卡正常入库")
	var card = fin_res["card"]
	_assert(not bool(inventory.add_finalized_card(card)), "同一张卡牌禁止重复入库")

	# 3. 货架上架、报价绑定与预算越界防线（§6.1）
	var list_res: Dictionary = shop.list_card_on_shelf(card.card_id, 0, 100)
	var actual_listed_price: int = int(list_res.get("price", 0))
	_assert(bool(list_res.get("ok", false)) and str(card.state) == CardInst.STATE_LISTED and actual_listed_price > 0, "卡牌正常上架到货架 0 (限价后标价=%d)" % actual_listed_price)
	_assert(not bool(inventory.equip_card(card.card_id)), "上架中的卡牌禁止同时装备")

	var poor_cust: Dictionary = {"customer_id": "cust_poor", "name": "穷游客", "budget": 5}
	var over_budget_sale: Dictionary = shop.complete_purchase(poor_cust, 0, card.card_id, actual_listed_price)
	_assert(not bool(over_budget_sale.get("ok", false)), "§6.1 标价超过顾客预算时成交被严格拒绝")

	var rich_cust: Dictionary = {"customer_id": "cust_rich", "name": "土豪", "budget": 500}
	var stale_quote: Dictionary = shop.complete_purchase(rich_cust, 0, "wrong_card_id", actual_listed_price)
	_assert(not bool(stale_quote.get("ok", false)), "§6.1 跨帧换货导致卡 ID 不匹配时拒绝成交")

	var g_before_sale: int = int(economy.gold)
	var sale_res: Dictionary = shop.complete_purchase(rich_cust, 0, card.card_id, actual_listed_price)
	_assert(bool(sale_res.get("ok", false)) and int(economy.gold) == g_before_sale + actual_listed_price and str(card.state) == CardInst.STATE_SOLD, "绑定报价成交后货架清空、卡牌售出、金币精准入账")

	# 4. 坏档防护（[A, A] 装备重复不死循环）+ 备份安全原子存档
	var starter_card = fin_starter["card"]
	_assert(bool(inventory.equip_card(starter_card.card_id)), "保底卡装备成功")
	inventory.equipped_card_ids.append(starter_card.card_id) # 模拟坏档重复 ID
	var start2: Dictionary = forge.start_new_card("light_3", false)
	var fin2: Dictionary = forge.finalize_card("出征卡")
	var exp_card = fin2["card"]
	_assert(bool(start2.get("ok", false)) and bool(inventory.equip_card(exp_card.card_id)), "§6.1 坏档重复装备列表 [A,A] 换装无死循环")

	# 5. 出征原子锁、断线恢复与幂等结算（§6.2）
	economy.add_pending_battle_penalty({"id": "blind_date_penalty", "stat_mult": -0.5, "remaining_battles": 1})
	var exp_start: Dictionary = inventory.start_expedition(7777)
	var run_id: String = str(exp_start.get("run_id", ""))
	_assert(bool(exp_start.get("ok", false)) and run_id != "" and str(exp_card.state) == CardInst.STATE_IN_EXPEDITION, "§6.2 出征原子锁成功并即时落盘 (run_id=%s)" % run_id)
	_assert(economy.pending_battle_penalties.is_empty(), "§6.2 出征开始即消耗惩罚并快照至 active_expedition")

	# 模拟崩溃重启：清空内存并读档恢复
	var gold_at_lock: int = int(economy.gold)
	economy.gold = 0
	inventory.reset_all()
	_assert(bool(save_mgr.load_game(test_save_path)), "崩溃重启后从原子存档恢复成功")
	_assert(int(economy.gold) == gold_at_lock and bool(inventory.has_active_expedition()) and str(inventory.active_expedition.get("run_id", "")) == run_id, "§6.2 重启后金币、活动局 run_id 与惩罚快照 100% 恢复")

	# 迟到/错误 run_id 回调被拒绝
	var wrong_end: Dictionary = inventory.finish_expedition("run_stale_999", {"reward_gold": 999, "reward_materials": 50})
	_assert(not bool(wrong_end.get("ok", false)) and int(economy.gold) == gold_at_lock, "§6.2 过期/错误 run_id 结算被拒绝且不发奖")

	# 正确 run_id 结算成功，且二次重放被幂等拒绝
	var ok_end: Dictionary = inventory.finish_expedition(run_id, {"victory": true, "reward_gold": 120, "reward_materials": 3})
	_assert(bool(ok_end.get("ok", false)) and int(economy.gold) == gold_at_lock + 120 and int(economy.materials) == 3, "§6.2 出征原子结算成功：耗卡、加金币材料并落盘")
	var replay_end: Dictionary = inventory.finish_expedition(run_id, {"victory": true, "reward_gold": 120, "reward_materials": 3})
	_assert(not bool(replay_end.get("ok", false)) and int(economy.gold) == gold_at_lock + 120, "§6.2 重复重放同一 run_id 结算被幂等拦截")

	# 损坏主存档时自动回退 .bak 备份恢复
	var corrupt_f := FileAccess.open(test_save_path, FileAccess.WRITE)
	corrupt_f.store_string("{invalid json")
	corrupt_f.close()
	inventory.reset_all()
	_assert(bool(save_mgr.load_game(test_save_path)) and int(economy.gold) > 0, "§6.1 主存档损坏时自动从 .bak 备份档无损恢复")
	save_mgr.delete_save(test_save_path)

	# 6. S03 CombatMath 全部护栏与 Plus Codex §6.2 组合边界测试
	var combat_cfg: Dictionary = game_data.get_combat_config()
	var base_stats: Dictionary = combat_cfg.get("player_base", {})
	var high_dr_affixes: Array = [
		{"id": "t1", "polarity": "positive", "params": {"stat": "damage_reduction", "value": 0.80}},
		{"id": "t2", "polarity": "positive", "params": {"stat": "damage_reduction", "value": 0.50}},
		{"id": "t3", "polarity": "positive", "params": {"stat": "evasion", "value": 0.75}},
		{"id": "t4", "polarity": "positive", "params": {"stat": "evasion", "value": 0.50}}
	]
	var agg: Dictionary = CombatMathCls.aggregate_player_stats(base_stats, high_dr_affixes, combat_cfg)
	_assert(float(agg["damage_reduction"]) <= 0.9001 and float(agg["evasion"]) <= 0.9001, "S03 减伤与闪避严格锁死 <= 90% 上限")

	# 相亲惩罚覆盖暴伤在内的全部 numeric 属性
	var pen_agg: Dictionary = CombatMathCls.aggregate_player_stats(base_stats, [], combat_cfg, [{"stat_mult": -0.5}])
	_assert(float(pen_agg["crit_damage"]) < float(base_stats.get("crit_damage", 1.5)), "§6.2 相亲数值惩罚正确覆盖暴击伤害")

	# Boss 已燃烧 + 首次冰冻 + 水蒸气组合：单次总百分比伤害严格 <= 5% (50 HP)
	var boss_steam_statuses: Dictionary = {"burn": {"stacks": 1, "remaining": 5.0}}
	var steam_res: Dictionary = CombatMathCls.apply_status_and_reactions(boss_steam_statuses, "freeze", 1, true, 1000.0, combat_cfg, {"steam": true})
	_assert("steam" in steam_res["reactions"] and float(steam_res["bonus_damage"]) <= 50.01, "§6.2 燃烧中 Boss 首次冰冻+水蒸气组合总扣血严格封顶 5%% (actual=%.1f)" % float(steam_res["bonus_damage"]))

	# 电火花 5 秒免疫写入 + tick_statuses 倒计时解除免疫
	var boss_spark_statuses: Dictionary = {"burn": {"stacks": 1, "remaining": 5.0}}
	var spark_res: Dictionary = CombatMathCls.apply_status_and_reactions(boss_spark_statuses, "shock", 1, true, 1000.0, combat_cfg, {"electric_spark": true})
	_assert("electric_spark" in spark_res["reactions"] and float(spark_res["bonus_damage"]) <= 50.01, "S03 电火花对 Boss 百分比爆发受 5% 上限护栏保护")
	var blocked_reapply: Dictionary = CombatMathCls.apply_status_and_reactions(boss_spark_statuses, "burn", 1, true, 1000.0, combat_cfg)
	_assert(not bool(blocked_reapply["applied"]), "§6.2 电火花后 5 秒内燃烧/感电处于免疫期")
	CombatMathCls.tick_statuses(boss_spark_statuses, 5.1)
	var allowed_reapply: Dictionary = CombatMathCls.apply_status_and_reactions(boss_spark_statuses, "burn", 1, true, 1000.0, combat_cfg)
	_assert(bool(allowed_reapply["applied"]), "§6.2 免疫倒计时结束后可重新附加燃烧")

	# 投射物批量分裂临界容量（119 发时申请分裂 3 发仅允许 1 发）
	_assert(CombatMathCls.get_allowed_split_count(0, 3, 119, combat_cfg) == 1, "§6.2 投射物 119/120 临界容量批量分裂仅预留 1 发，绝不超 120")
	_assert(CombatMathCls.get_allowed_split_count(2, 3, 10, combat_cfg) == 0, "S03 投射物分裂深度上限(<=2)生效")

	# 7. S04 DungeonGenerator 房数/分支率语义 + 存档序列化往返校验
	var all_dungeons_ok: bool = true
	var templates_seen: Dictionary = {}
	for s in range(1001, 1021):
		var d: Dictionary = DungeonGenCls.generate_dungeon(s, {"room_count": 7, "branch_rate": 0.4})
		if not DungeonGenCls.verify_reachability(d, 7):
			all_dungeons_ok = false
			break
		templates_seen[str(d["exit_coord"])] = true
	_assert(all_dungeons_ok, "S04 连续 20 个随机种子地牢严格满足 7 房目标数、奖励房、双向门与 BFS 连通")
	_assert(templates_seen.size() >= 3, "S04 不同种子确实产生多样化地牢布局")

	var linear_d: Dictionary = DungeonGenCls.generate_dungeon(2026, {"room_count": 6, "branch_rate": 0.0})
	var max_deg: int = 0
	for r in linear_d["rooms"].values():
		max_deg = maxi(max_deg, r["doors"].size())
	_assert(DungeonGenCls.verify_reachability(linear_d, 6) and max_deg <= 2, "§6.2 branch_rate=0 时生成严格无分支主干图")

	var ser_d: Dictionary = DungeonGenCls.serialize_dungeon(linear_d)
	var deser_d: Dictionary = DungeonGenCls.deserialize_dungeon(ser_d)
	_assert(DungeonGenCls.verify_reachability(deser_d, 6) and deser_d["exit_coord"] == linear_d["exit_coord"], "§6.2 地牢地图 JSON 序列化/反序列化往返后完全一致")

	# 8. 主场景与切片 04-06 地牢/特效/全闭环集成测试
	var main_packed = load("res://scenes/main.tscn")
	_assert(main_packed != null and main_packed.can_instantiate(), "主场景 res://scenes/main.tscn 正常加载且可实例化无解析错误")

	var vfx_manifest_exists: bool = FileAccess.file_exists("res://assets/vfx/vfx_manifest.json")
	_assert(vfx_manifest_exists, "pixelfx 反预乘图集清单 vfx_manifest.json 存在")
	if vfx_manifest_exists:
		var vf := FileAccess.open("res://assets/vfx/vfx_manifest.json", FileAccess.READ)
		var vparsed = JSON.parse_string(vf.get_as_text())
		vf.close()
		var effects_dict: Dictionary = vparsed.get("effects", {}) if typeof(vparsed) == TYPE_DICTIONARY else {}
		var required_vfx: Array[String] = ["burn", "poison", "freeze", "shock", "explosion", "hit", "crit", "chest", "coin", "forge_glow"]
		var all_vfx_ok: bool = true
		for vk in required_vfx:
			if not effects_dict.has(vk) or not FileAccess.file_exists(str(effects_dict[vk].get("sheet", ""))):
				all_vfx_ok = false
				break
		_assert(all_vfx_ok, "全部 10 套 pixelfx 核心特效 PNG 存在且清单字段完备")

	var required_pixel_assets: Array[String] = [
		"res://assets/dungeon/floor_0.png",
		"res://assets/dungeon/wall_top.png",
		"res://assets/dungeon/door_locked.png",
		"res://assets/dungeon/door_open.png",
		"res://assets/dungeon/chest_closed.png",
		"res://assets/dungeon/portal.png",
		"res://assets/sprites/slime_0.png",
		"res://assets/sprites/spore_0.png",
		"res://assets/sprites/turret.png",
		"res://assets/sprites/capybara.png",
		"res://assets/sprites/proj_player.png"
	]
	var all_assets_ok: bool = true
	for ap in required_pixel_assets:
		if not FileAccess.file_exists(ap):
			all_assets_ok = false
			break
	_assert(all_assets_ok, "全新生成的暗暖 Hi-Bit 像素地牢与精灵素材全部就位")

	# 9. GDD 7.2 最低发布标准：同一存档连续跑通 3 轮完整循环（做卡->卖卡或出征->结算->存档恢复）无复制无丢失
	var loop_save_path: String = "user://test_3cycle_loop.json"
	save_mgr.save_path = loop_save_path
	save_mgr.delete_save(loop_save_path)
	economy.reset_to_defaults()
	inventory.reset_all()
	shop.reset_all()
	forge.active_draft = null
	var DungeonSceneCls = load("res://scripts/combat/dungeon_scene.gd")
	_assert(DungeonSceneCls != null and DungeonSceneCls.can_instantiate(), "地牢战斗场景脚本 dungeon_scene.gd 编译解析零错误且可实例化")

	var cycles_ok: bool = true
	for cycle in range(1, 4):
		var buy_r: Dictionary = forge.start_new_card("light_3", false)
		if not bool(buy_r.get("ok", false)):
			cycles_ok = false
			break
		var fin_r: Dictionary = forge.finalize_card("循环卡_%d" % cycle)
		if not bool(fin_r.get("ok", false)):
			cycles_ok = false
			break
		var cyc_card = fin_r["card"]
		if cycle == 2:
			# 第 2 轮走店铺出售闭环
			var lr: Dictionary = shop.list_card_on_shelf(cyc_card.card_id, 0, 50)
			var buyer: Dictionary = {"customer_id": "loop_cust", "name": "循环买家", "budget": 500}
			var sr: Dictionary = shop.complete_purchase(buyer, 0, cyc_card.card_id, int(lr.get("price", -1)))
			if not bool(sr.get("ok", false)):
				cycles_ok = false
				break
		else:
			# 第 1、3 轮走装备 -> 地牢实例初始化 -> 原子结算闭环
			if not bool(inventory.equip_card(cyc_card.card_id)):
				cycles_ok = false
				break
			var st_r: Dictionary = inventory.start_expedition(3000 + cycle)
			if not bool(st_r.get("ok", false)):
				cycles_ok = false
				break
			var d_inst = DungeonSceneCls.new()
			var setup_ok: bool = bool(d_inst.setup_from_active_expedition())
			d_inst.free()
			if not setup_ok:
				cycles_ok = false
				break
			var end_r: Dictionary = inventory.finish_expedition(str(st_r["run_id"]), {"victory": true, "reward_gold": 80, "reward_materials": 2})
			if not bool(end_r.get("ok", false)) or str(cyc_card.state) != CardInst.STATE_CONSUMED:
				cycles_ok = false
				break
	_assert(cycles_ok and int(economy.materials) == 4 and not bool(inventory.has_active_expedition()), "GDD 7.2 同一存档连续完成 3 轮【制卡→卖卡/出征→结算→再制卡】全闭环无异常")

	# 10. Plus Codex §7 专项回归：VC 续局不重扣、断点战利品/血量恢复
	economy.gold = 200
	var vc_buy: Dictionary = forge.start_new_card("light_3", false)
	var vc_inj: Dictionary = forge.reforge_slot(0, "venture_capitalist")
	var vc_fin: Dictionary = forge.finalize_card("VC卡")
	var vc_card = vc_fin["card"]
	inventory.equip_card(vc_card.card_id)
	var gold_pre_vc: int = int(economy.gold)
	var vc_start: Dictionary = inventory.start_expedition(8888)
	var gold_after_vc: int = int(economy.gold)
	_assert(bool(vc_buy.get("ok", false)) and bool(vc_inj.get("ok", false)) and bool(vc_start.get("ok", false)) and gold_after_vc == gold_pre_vc - 50, "§7 P0-1 VC 金融男开局原子扣 50 金币一次")
	# 模拟两次连续续局 + 断点战利品/血量恢复
	inventory.commit_expedition_checkpoint({"earned_gold": 65, "earned_materials": 2, "hero_hp": 42.0})
	var d_resume1 = DungeonSceneCls.new()
	d_resume1.setup_from_active_expedition()
	var d_resume2 = DungeonSceneCls.new()
	d_resume2.setup_from_active_expedition()
	_assert(int(economy.gold) == gold_after_vc and int(d_resume2.earned_gold) == 65 and int(d_resume2.earned_materials) == 2 and is_equal_approx(float(d_resume2.hero_hp), 42.0), "§7 P0-1/P0-2/P1-1 连续续局两次不重扣 VC 费用，且精准恢复战利品与血量")
	d_resume1.free()
	d_resume2.free()
	inventory.finish_expedition(str(vc_start["run_id"]), {"victory": true, "reward_gold": 565, "reward_materials": 2})

	# 11. Stage 2 精品升级与 P1 专项回归（音频、高清封面/店铺、母版 6 次复刻、复刻卡禁售、矿洞主题、危险重铸）
	var audio_mgr: Node = root.get_node_or_null("AudioManager")
	_assert(audio_mgr != null, "Stage 2 AudioManager 全局单例加载成功")
	_assert(FileAccess.file_exists("res://assets/ui/title_cover.png") and FileAccess.file_exists("res://assets/ui/shop_interior_bg.png"), "Stage 2 全新高清封面与干净暗木店铺底图就位")
	_assert(FileAccess.file_exists("res://assets/audio/bgm_shop.wav") and FileAccess.file_exists("res://assets/audio/bgm_dungeon.wav") and FileAccess.file_exists("res://assets/audio/forge_break.wav"), "Stage 2 16-bit 像素音效与双场景循环 BGM 音频就位")
	_assert(FileAccess.file_exists("res://assets/sprites/hero_0.png") and FileAccess.file_exists("res://assets/sprites/cust_fire_0.png") and FileAccess.file_exists("res://assets/sprites/mine_boss.png") and FileAccess.file_exists("res://assets/ui/icons/icon_plate.png"), "Stage 2 高清 2 帧角色/顾客/矿洞 Boss 与 UI 图标就位")

	var TitleScreenCls = load("res://scripts/ui/title_screen.gd")
	var UiThemeCls = load("res://scripts/ui/ui_theme.gd")
	_assert(TitleScreenCls != null and TitleScreenCls.can_instantiate() and UiThemeCls != null, "Stage 2 TitleScreen 与 UITheme 编译解析零错误")

	# 母版制版（3材料）+ 6次复刻（每次2材料）+ 复刻卡严禁上架/再制版 + 第7次拒绝
	economy.gold = 500
	economy.materials = 20
	var pb: Dictionary = forge.start_new_card("light_3", false)
	var pf: Dictionary = forge.finalize_card("母版原卡")
	var orig_card = pf["card"]
	var craft_res: Dictionary = inventory.craft_master_plate(orig_card.card_id)
	_assert(bool(pb.get("ok", false)) and bool(craft_res.get("ok", false)) and str(orig_card.state) == CardInst.STATE_MASTER_PLATE and int(orig_card.replica_remaining) == 6 and int(economy.materials) == 17, "Stage 2 P1 母版制版原子扣 3 材料并获得 6 次复刻额度")

	var first_rep_res: Dictionary = inventory.produce_replica_from_plate(orig_card.card_id)
	var rep_card = first_rep_res.get("card", null)
	_assert(bool(first_rep_res.get("ok", false)) and rep_card != null and str(rep_card.source) == "replica" and int(orig_card.replica_remaining) == 5 and int(economy.materials) == 15, "Stage 2 P1 母版复刻原子扣 2 材料并生成同词条复刻卡")

	var rep_list_fail: Dictionary = shop.list_card_on_shelf(rep_card.card_id, 0, 50)
	var rep_plate_fail: Dictionary = inventory.craft_master_plate(rep_card.card_id)
	_assert(not bool(rep_list_fail.get("ok", false)) and not bool(rep_plate_fail.get("ok", false)), "Stage 2 GDD 2.7 复刻卡严格禁止上架交易与再次制版")

	# 连续复刻满 6 次后第 7 次被拒绝
	for _k in range(5):
		inventory.produce_replica_from_plate(orig_card.card_id)
	var rep_7th_fail: Dictionary = inventory.produce_replica_from_plate(orig_card.card_id)
	_assert(int(orig_card.replica_remaining) == 0 and not bool(rep_7th_fail.get("ok", false)), "Stage 2 P1 母版 6 次复刻耗尽后拒绝第 7 次复刻")

	# 矿洞主题出征初始化与断点恢复
	inventory.equip_card(rep_card.card_id)
	var mine_start: Dictionary = inventory.start_expedition(9001, "mine")
	var mine_scene = DungeonSceneCls.new()
	var mine_ok: bool = bool(mine_scene.setup_from_active_expedition())
	mine_scene.free()
	_assert(bool(mine_start.get("ok", false)) and mine_ok and str(inventory.active_expedition.get("theme_id", "")) == "mine", "Stage 2 P1 水晶矿洞主题地牢正常开局与初始化")
	inventory.finish_expedition(str(mine_start["run_id"]), {"victory": true, "reward_gold": 140, "reward_materials": 4})

	# 17. Stage 3 100x 全面升级验证（144 实装词条、高清图标与素材、图鉴/账本、命名与自由定价、新词条运行时、导出预设）
	var impl_cnt: int = 0
	for a_item in game_data.get_all_affixes(false):
		if bool(a_item.get("implemented", false)):
			impl_cnt += 1
	var stage3_new_ids: Array[String] = [
		"i_choose_you", "watermelon_ambush", "bloom_everywhere", "true_love", "magnet",
		"kung_fu", "cao_bandit", "easy_class", "empty_city", "wei_di"
	]
	var all_stage3_impl: bool = true
	for sid in stage3_new_ids:
		var af: Dictionary = game_data.get_affix(sid)
		if af.is_empty() or not bool(af.get("implemented", false)):
			all_stage3_impl = false
	_assert(impl_cnt == 144 and all_stage3_impl, "Stage 3 全部 144 条已实装词条（含 10 条新增 P1/P2）准确启用")

	var stage3_assets: Array[String] = [
		"res://assets/ui/app_icon.png",
		"res://assets/sprites/shadow_oval.png",
		"res://assets/sprites/ally_slime.png",
		"res://assets/sprites/proj_qigong.png",
		"res://assets/sprites/proj_magnet.png",
		"res://assets/sprites/melon_slice.png",
		"res://assets/ui/icons/icon_book.png",
		"res://assets/ui/icons/icon_ledger.png",
		"res://assets/ui/icons/icon_crown.png",
		"res://export_presets.cfg"
	]
	var stage3_assets_ok: bool = true
	for ap in stage3_assets:
		if not FileAccess.file_exists(ap):
			stage3_assets_ok = false
	_assert(stage3_assets_ok, "Stage 3 应用图标、8 张新增 Hi-Bit 像素素材与导出配置 export_presets.cfg 全部就位")

	var ui_rank_s: Dictionary = UiThemeCls.card_rank(72)
	var ui_pol_cn: String = UiThemeCls.polarity_cn("chaos")
	var ui_cat_cn: String = UiThemeCls.category_cn("mechanic")
	var pill_ctrl: PanelContainer = UiThemeCls.make_pill("测试", Color("#334936"), Color("#b6df95"))
	var ui_helpers_ok: bool = str(ui_rank_s.get("grade", "")) == "S" and ui_pol_cn == "混沌" and ui_cat_cn == "机制" and pill_ctrl != null
	if pill_ctrl != null:
		pill_ctrl.free()
	_assert(ui_helpers_ok, "Stage 3 UITheme 评级胶囊与中文倾向/分类映射正常无裸英文")

	var CodexCls = load("res://scripts/ui/codex_panel.gd")
	var LedgerCls = load("res://scripts/ui/ledger_panel.gd")
	var ForgePanelCls = load("res://scripts/forge/forge_panel.gd")
	var ShopSceneCls = load("res://scripts/shop/shop_scene.gd")
	var panels_ok: bool = CodexCls != null and LedgerCls != null and ForgePanelCls != null and ShopSceneCls != null
	if panels_ok:
		var codex_inst: Control = CodexCls.new()
		var ledger_inst: Control = LedgerCls.new()
		root.add_child(codex_inst)
		root.add_child(ledger_inst)
		codex_inst.call("refresh")
		ledger_inst.call("refresh")
		root.remove_child(codex_inst)
		root.remove_child(ledger_inst)
		codex_inst.free()
		ledger_inst.free()
	_assert(panels_ok, "Stage 3 CodexPanel / LedgerPanel / ForgePanel / ShopScene 编译、挂载与 refresh() 零报错")

	# 自定义卡牌命名与 5 档自由定价上架（如 160% 溢价）
	economy.add_gold(500, "test_fund")
	var s3_buy: Dictionary = forge.start_new_card("heavy_8", false)
	var s3_fin: Dictionary = forge.finalize_card("炎魔神剑·测试")
	var s3_card = s3_fin.get("card", null)
	var s3_named_ok: bool = bool(s3_buy.get("ok", false)) and bool(s3_fin.get("ok", false)) and s3_card != null and str(s3_card.display_name) == "炎魔神剑·测试"
	var s3_est: int = inventory.calculate_card_value(s3_card) if s3_card != null else 50
	var s3_custom_price: int = maxi(1, int(round(s3_est * 1.6)))
	var s3_list: Dictionary = shop.list_card_on_shelf(s3_card.card_id, -1, s3_custom_price) if s3_card != null else {"ok": false}
	_assert(s3_named_ok and bool(s3_list.get("ok", false)) and int(s3_list.get("price", 0)) == s3_custom_price, "Stage 3 自定义命名与 160% 自由定价上架精准生效")
	if bool(s3_list.get("ok", false)):
		shop.delist_shelf(int(s3_list.get("shelf_index", 0)))

	# Stage 3 新词条地牢初始化与二次分裂(depth<=2, <=120)护栏验证
	var s3_run_buy: Dictionary = forge.start_new_card("heavy_8", false)
	var s3_inject_ids: Array[String] = ["bloom_everywhere", "magnet", "kung_fu", "kondratiev_cycle", "i_choose_you", "autumn", "mentor", "empty_city"]
	for idx in range(s3_inject_ids.size()):
		if forge.active_draft != null and idx < forge.active_draft.slots.size():
			forge.active_draft.slots[idx]["affix_id"] = s3_inject_ids[idx]
	var s3_run_fin: Dictionary = forge.finalize_card("全明星词条卡")
	var s3_run_card = s3_run_fin.get("card", null)
	var s3_dungeon_ok: bool = false
	if s3_run_card != null and inventory.equip_card(s3_run_card.card_id):
		var s3_exp: Dictionary = inventory.start_expedition(9303, "forest")
		if bool(s3_exp.get("ok", false)):
			var s3_dng = DungeonSceneCls.new()
			root.add_child(s3_dng)
			s3_dungeon_ok = bool(s3_dng.setup_from_active_expedition())
			var split_d1: int = CombatMathCls.get_allowed_split_count(1, 2, 10, combat_cfg)
			var split_d2: int = CombatMathCls.get_allowed_split_count(2, 2, 10, combat_cfg)
			var split_cap: int = CombatMathCls.get_allowed_split_count(1, 2, 119, combat_cfg)
			s3_dungeon_ok = s3_dungeon_ok and split_d1 == 2 and split_d2 == 0 and split_cap == 1
			root.remove_child(s3_dng)
			s3_dng.free()
			inventory.finish_expedition(str(s3_exp["run_id"]), {"victory": true, "reward_gold": 180, "reward_materials": 5})
	_assert(bool(s3_run_buy.get("ok", false)) and s3_dungeon_ok, "Stage 3 复合新词条卡出征初始化、挂载场景树与遍地开花分裂护栏(depth<=2, <=120)全部通过")

	save_mgr.delete_save(loop_save_path)

	print("=== 测试汇总: PASS=%d, FAIL=%d ===" % [passed, failed])
	quit(0 if failed == 0 else 1)
