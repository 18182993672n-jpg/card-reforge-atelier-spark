class_name CombatMath
extends RefCounted
## S03 统一战斗数值与异常状态计算管线 (Godot 4.3 无头可测)

const DEFAULT_DR_CAP := 0.90
const DEFAULT_EVASION_CAP := 0.90
const DEFAULT_ASPD_MULT_CAP := 5.0
const DEFAULT_BOSS_PCT_HP_CAP := 0.05
const DEFAULT_MAX_SPLIT_DEPTH := 2
const DEFAULT_MAX_PROJECTILES := 120


static func aggregate_player_stats(
	base_stats: Dictionary,
	affix_list: Array,
	combat_cfg: Dictionary,
	pending_penalties: Array = [],
	context: Dictionary = {}
) -> Dictionary:
	var guardrails: Dictionary = combat_cfg.get("guardrails", {})
	var dr_cap: float = float(guardrails.get("damage_reduction_cap", DEFAULT_DR_CAP))
	var eva_cap: float = float(guardrails.get("evasion_cap", DEFAULT_EVASION_CAP))
	var aspd_cap: float = float(guardrails.get("attack_speed_multiplier_cap", DEFAULT_ASPD_MULT_CAP))

	var base_atk: float = float(base_stats.get("attack", 16.0))
	var base_hp: float = float(base_stats.get("max_hp", 100.0))
	var base_aspd: float = float(base_stats.get("attack_speed", 1.5))
	var base_mspd: float = float(base_stats.get("move_speed", 190.0))
	var base_crit_rate: float = float(base_stats.get("crit_rate", 0.10))
	var base_crit_dmg: float = float(base_stats.get("crit_damage", 1.50))
	var base_dr: float = float(base_stats.get("damage_reduction", 0.0))
	var base_eva: float = float(base_stats.get("evasion", 0.0))
	var base_ls: float = float(base_stats.get("lifesteal", 0.0))

	var atk_pct := 0.0
	var hp_pct := 0.0
	var aspd_pct := 0.0
	var mspd_pct := 0.0
	var crit_rate_add := 0.0
	var crit_dmg_add := 0.0
	var dr_add := 0.0
	var eva_add := 0.0
	var ls_add := 0.0
	var dmg_taken_mult := 1.0
	var element_chance_override := -1.0
	var force_max_hp_one := false

	var pos_count := 0
	var neg_count := 0
	for a in affix_list:
		if typeof(a) != TYPE_DICTIONARY:
			continue
		var pol := str(a.get("polarity", ""))
		if pol == "positive":
			pos_count += 1
		elif pol == "negative":
			neg_count += 1

	var monster_count := int(context.get("room_monster_count", 0))
	var rooms_explored := int(context.get("rooms_explored", 0))
	var is_moving := bool(context.get("is_moving", false))

	for a in affix_list:
		if typeof(a) != TYPE_DICTIONARY:
			continue
		var aid := str(a.get("id", ""))
		var params: Dictionary = a.get("params", {})

		# 通用数值类词条 (passive_stat)
		if params.has("stat") and params.has("value"):
			var stat_name := str(params.get("stat", ""))
			var val := float(params.get("value", 0.0))
			match stat_name:
				"attack":
					atk_pct += val
				"max_hp", "hp":
					hp_pct += val
				"attack_speed":
					aspd_pct += val
				"move_speed":
					mspd_pct += val
				"crit_rate":
					crit_rate_add += val
				"crit_damage":
					crit_dmg_add += val
				"damage_reduction":
					dr_add += val
				"evasion":
					eva_add += val
				"lifesteal":
					ls_add += val
				"damage_taken":
					dmg_taken_mult += val

		# 机制/混沌/趣味静态修正（严格按 affixes.json 稳定 ID 分派）
		if aid == "good_luck":
			atk_pct += float(pos_count) * 0.05
		elif aid == "bounce_back":
			atk_pct += float(neg_count) * 0.50
		elif aid == "adult_choice":
			atk_pct += float(affix_list.size()) * 0.05
		elif aid == "bull_market_quant":
			aspd_pct += float(monster_count) * 0.10
		elif aid == "king_of_qin":
			if is_moving:
				eva_add += 0.75
		elif aid == "broaden_horizons":
			atk_pct += float(rooms_explored) * 0.05
		elif aid == "weak_kidneys":
			aspd_pct += 1.0
			atk_pct -= 0.50
		elif aid == "nicotine":
			atk_pct += 1.0
			dmg_taken_mult += 0.50
		elif aid == "capybara":
			mspd_pct -= 0.50
			dr_add += 0.30
		elif aid == "successful_person":
			atk_pct += 1.0
			hp_pct += 1.0
			aspd_pct += 1.0
			mspd_pct += 1.0
			crit_dmg_add += 1.0
		elif aid == "venture_capitalist" and bool(context.get("vc_paid_upfront", false)):
			atk_pct += 0.5
			hp_pct += 0.5
			aspd_pct += 0.5
			mspd_pct += 0.5
			crit_dmg_add += 0.5
		elif aid == "throw_the_fight":
			dmg_taken_mult += 0.50
		elif aid == "all_in":
			element_chance_override = 1.0
		elif aid == "chicken_rib":
			if element_chance_override < 0.0:
				element_chance_override = 0.75
		elif aid == "insult_the_designer":
			force_max_hp_one = true

	# 待生效战斗惩罚（如相亲金币不足 -50% 数值类属性，含 stat_groups.numeric 全部 5 项）
	for pen in pending_penalties:
		if typeof(pen) != TYPE_DICTIONARY:
			continue
		var sm := float(pen.get("stat_mult", 0.0))
		if sm != 0.0:
			atk_pct += sm
			hp_pct += sm
			aspd_pct += sm
			mspd_pct += sm
			crit_dmg_add += base_crit_dmg * sm

	var final_atk := maxf(1.0, base_atk * maxf(0.10, 1.0 + atk_pct))
	var final_hp := 1.0 if force_max_hp_one else maxf(10.0, base_hp * maxf(0.10, 1.0 + hp_pct))
	var final_aspd := maxf(0.25, base_aspd * clampf(1.0 + aspd_pct, 0.20, aspd_cap))
	var final_mspd := maxf(50.0, base_mspd * clampf(1.0 + mspd_pct, 0.25, 3.0))
	var final_dr := clampf(base_dr + dr_add, -1.0, dr_cap)
	var final_eva := clampf(base_eva + eva_add, 0.0, eva_cap)
	var final_crit_rate := clampf(base_crit_rate + crit_rate_add, 0.0, 1.0)
	var final_crit_dmg := maxf(1.0, base_crit_dmg + crit_dmg_add)
	var final_ls := clampf(base_ls + ls_add, 0.0, 2.0)

	return {
		"attack": final_atk,
		"max_hp": final_hp,
		"attack_speed": final_aspd,
		"move_speed": final_mspd,
		"damage_reduction": final_dr,
		"evasion": final_eva,
		"crit_rate": final_crit_rate,
		"crit_damage": final_crit_dmg,
		"lifesteal": final_ls,
		"damage_taken_mult": maxf(0.1, dmg_taken_mult),
		"element_chance_override": element_chance_override
	}


static func calculate_hit(
	attacker_stats: Dictionary,
	defender_stats: Dictionary,
	context: Dictionary = {},
	rng: RandomNumberGenerator = null
) -> Dictionary:
	var r := rng if rng != null else RandomNumberGenerator.new()
	var def_eva := clampf(float(defender_stats.get("evasion", 0.0)), 0.0, DEFAULT_EVASION_CAP)
	if r.randf() < def_eva:
		return {
			"evaded": true,
			"is_crit": false,
			"final_damage": 0.0,
			"lifesteal_heal": 0.0
		}

	var dmg := float(attacker_stats.get("attack", 10.0))

	# 荆轲：正面-50%，侧/背面+100%
	if bool(context.get("has_jingke", false)):
		if bool(context.get("is_front_attack", false)):
			dmg *= 0.50
		else:
			dmg *= 2.00

	# 甲方：目标身上每多 1 种元素异常 +50% 伤害
	if bool(context.get("has_client_a", false)):
		var status_kinds := int(context.get("target_status_kind_count", 0))
		dmg *= (1.0 + 0.50 * float(status_kinds))

	# 暴击判定
	var crit_rate := clampf(float(attacker_stats.get("crit_rate", 0.0)), 0.0, 1.0)
	var is_crit := r.randf() < crit_rate
	if is_crit:
		dmg *= maxf(1.0, float(attacker_stats.get("crit_damage", 1.5)))

	# 减伤与易伤（先算最终伤害，再算吸血）
	var def_dr := clampf(float(defender_stats.get("damage_reduction", 0.0)), -1.0, DEFAULT_DR_CAP)
	var def_taken_mult := maxf(0.1, float(defender_stats.get("damage_taken_mult", 1.0)))
	if bool(context.get("target_is_shocked", false)):
		def_taken_mult += 0.10
	dmg = dmg * (1.0 - def_dr) * def_taken_mult

	# 主力尝试回调：50% 最终伤害+100%，50% 最终伤害-100%
	if bool(context.get("has_pullback", false)):
		if r.randf() < 0.50:
			dmg *= 2.0
		else:
			dmg = 0.0

	var final_damage := maxf(0.0, dmg)
	var ls := maxf(0.0, float(attacker_stats.get("lifesteal", 0.0)))
	var heal := final_damage * ls

	return {
		"evaded": false,
		"is_crit": is_crit,
		"final_damage": final_damage,
		"lifesteal_heal": heal
	}


static func apply_status_and_reactions(
	target_statuses: Dictionary,
	new_status: String,
	stacks: int,
	is_boss: bool,
	target_max_hp: float,
	combat_cfg: Dictionary,
	affix_flags: Dictionary = {}
) -> Dictionary:
	var guardrails: Dictionary = combat_cfg.get("guardrails", {})
	var boss_pct_cap: float = float(guardrails.get("boss_percent_hp_damage_cap", DEFAULT_BOSS_PCT_HP_CAP))

	var total_pct_hp_damage := 0.0
	var triggered_reactions: Array[String] = []
	var immune_until: Dictionary = target_statuses.get("_immune", {})

	if float(immune_until.get(new_status, 0.0)) > 0.0:
		return {"applied": false, "bonus_damage": 0.0, "reactions": triggered_reactions}

	# 联动 1：水蒸气（冰冻命中燃烧目标 -> 扣 5% 上限并降命中 20%）
	if new_status == "freeze" and target_statuses.has("burn") and bool(affix_flags.get("steam", false)):
		total_pct_hp_damage += 0.05
		triggered_reactions.append("steam")

	# 联动 2：我超，冰！（冰冻命中中毒目标 -> 周围冰冻+1层中毒）
	if new_status == "freeze" and target_statuses.has("poison") and bool(affix_flags.get("super_ice", false)):
		triggered_reactions.append("super_ice_aoe")

	# 联动 3：电火花（感电命中燃烧目标 -> 20% 总血量爆发，清空感电与燃烧，5 秒免疫）
	if new_status == "shock" and target_statuses.has("burn") and bool(affix_flags.get("electric_spark", false)):
		total_pct_hp_damage += 0.20
		target_statuses.erase("burn")
		target_statuses.erase("shock")
		immune_until["burn"] = 5.0
		immune_until["shock"] = 5.0
		target_statuses["_immune"] = immune_until
		triggered_reactions.append("electric_spark")
		var capped_spark_pct := minf(total_pct_hp_damage, boss_pct_cap) if is_boss else total_pct_hp_damage
		return {"applied": true, "bonus_damage": target_max_hp * capped_spark_pct, "reactions": triggered_reactions}

	# 基础状态写入/叠层/刷新
	var max_stacks := 5 if (new_status == "burn" and bool(affix_flags.get("burn_stackable", false))) else 1
	if bool(affix_flags.get("buy_one_get_one", false)):
		max_stacks = maxi(max_stacks, 2)
		stacks = mini(max_stacks, stacks * 2)

	var duration := 2.0 if new_status == "freeze" else 5.0
	if target_statuses.has(new_status):
		var cur: Dictionary = target_statuses[new_status]
		cur["stacks"] = mini(max_stacks, int(cur.get("stacks", 1)) + stacks)
		cur["remaining"] = duration
	else:
		target_statuses[new_status] = {
			"stacks": mini(max_stacks, maxi(1, stacks)),
			"remaining": duration
		}
		if new_status == "freeze":
			total_pct_hp_damage += 0.05

	# 单次命中事件统一汇总百分比生命伤害后对 Boss 统一封顶（杜绝水蒸气+首次冰冻叠加突破 5%）
	var final_pct := minf(total_pct_hp_damage, boss_pct_cap) if is_boss else total_pct_hp_damage
	return {
		"applied": true,
		"bonus_damage": target_max_hp * final_pct,
		"reactions": triggered_reactions
	}


static func tick_statuses(target_statuses: Dictionary, delta: float) -> void:
	var expired_keys: Array[String] = []
	for k in target_statuses.keys():
		if str(k) == "_immune":
			var imm: Dictionary = target_statuses["_immune"]
			var exp_imm: Array[String] = []
			for ik in imm.keys():
				var rem_i := float(imm[ik]) - delta
				if rem_i <= 0.0:
					exp_imm.append(str(ik))
				else:
					imm[ik] = rem_i
			for ik in exp_imm:
				imm.erase(ik)
			continue
		var entry = target_statuses[k]
		if typeof(entry) == TYPE_DICTIONARY:
			var rem := float(entry.get("remaining", 0.0)) - delta
			if rem <= 0.0:
				expired_keys.append(str(k))
			else:
				entry["remaining"] = rem
	for ek in expired_keys:
		target_statuses.erase(ek)


static func get_allowed_split_count(
	current_depth: int,
	requested_count: int,
	active_projectile_count: int,
	combat_cfg: Dictionary
) -> int:
	var guardrails: Dictionary = combat_cfg.get("guardrails", {})
	var max_depth: int = int(guardrails.get("projectile_split_max_depth", DEFAULT_MAX_SPLIT_DEPTH))
	var max_proj: int = int(guardrails.get("max_active_projectiles", DEFAULT_MAX_PROJECTILES))
	if current_depth >= max_depth or requested_count <= 0:
		return 0
	var remaining_cap := maxi(0, max_proj - active_projectile_count)
	return mini(requested_count, remaining_cap)


static func can_split_projectile(
	current_depth: int,
	active_projectile_count: int,
	combat_cfg: Dictionary
) -> bool:
	return get_allowed_split_count(current_depth, 1, active_projectile_count, combat_cfg) >= 1
