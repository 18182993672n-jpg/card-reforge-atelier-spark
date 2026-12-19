extends Node2D
## 切片 04–06：实战俯视角肉鸽地牢与自动锁敌战斗场景（支持 Seed 房间拼接、4异常联动、P0 词条实装、手机摇杆、Boss 与原子结算）

signal return_to_shop_requested

const VfxPlayerScript := preload("res://scripts/combat/vfx_player.gd")
const CombatMathCls := preload("res://scripts/core/combat_math.gd")
const DungeonGenCls := preload("res://scripts/core/dungeon_generator.gd")

const UiKit := preload("res://scripts/ui/ui_theme.gd")
var theme_id: String = "forest"
var difficulty: float = 1.0
var reward_mult: float = 1.0
var wolf_time: float = 0.0
var wolf_charges: int = 0
var hot_damage: int = 0
var hot_speed: int = 0
var mushroom_time: float = 0.0
var mushrooms: Array[Sprite2D] = []
var mushroom_failure: bool = false
var choice_overlay: ColorRect
var debug_choice_seen: bool = false

const TILE_SIZE := 48.0
const GRID_W := 19
const GRID_H := 11
const ARENA_ORIGIN := Vector2(184.0, 114.0) # 19*48=912, 11*48=528 -> 居中于 1280x720

var run_id: String = ""
var map_seed: int = 0
var card: CardInstance = null
var card_affixes: Array = []
var affix_ids: Dictionary = {} # aid -> true
var affix_flags: Dictionary = {}
var battle_penalties: Array = []
var combat_cfg: Dictionary = {}
var dungeon: Dictionary = {}
var current_coord: Vector2i = Vector2i.ZERO
var cleared_coords: Dictionary = {} # Vector2i -> true
var claimed_rewards: Dictionary = {} # Vector2i -> true
var visited_coords: Dictionary = {} # Vector2i -> true

var rng := RandomNumberGenerator.new()
var room_rng_start: int = 0

# 节点引用
var camera: Camera2D
var room_layer: Node2D
var entity_layer: Node2D
var projectile_layer: Node2D
var vfx: Node2D
var hud_layer: CanvasLayer

# HUD 引用
var hp_bar: ProgressBar
var hp_label: Label
var boss_bar_wrap: PanelContainer
var boss_bar: ProgressBar
var boss_label: Label
var room_info_lbl: Label
var loot_lbl: Label
var affix_bar_lbl: Label
var minimap_ctrl: Control
var prompt_lbl: Label
var shrine_modal: PanelContainer
var settlement_modal: PanelContainer
var settlement_body: Label
var settlement_action_btn: Button
var _pending_settlement: Dictionary = {}
var _settlement_succeeded: bool = false

# 手机虚拟摇杆状态
var joy_base_pos := Vector2(116.0, 595.0)
var joy_radius := 58.0
var joy_touch_index: int = -1
var joy_vector := Vector2.ZERO
var joy_knob: Control
var mobile_controls_root: Control

# 玩家运行时状态
var hero_node: Node2D
var hero_sprite: Sprite2D
var hero_pos := Vector2.ZERO
var hero_facing := Vector2.RIGHT
var hero_hp: float = 100.0
var hero_max_hp: float = 100.0
var hero_stats: Dictionary = {}
var attack_cooldown: float = 0.0
var dash_cooldown: float = 0.0
var dash_timer: float = 0.0
var dash_dir := Vector2.RIGHT
var invuln_timer: float = 0.0
var revive_used: bool = false
var revived_bonus_active: bool = false
var ma_stacks: int = 0 # 并购层数
var ma_timer: float = 0.0
var revenge_timer: float = 0.0 # 报复 3 秒倒计时
var practice_dr_active: bool = false # 练拳第一步
var room_combat_time: float = 0.0
var hit_counter: int = 0 # 暴风雪 / 天雷滚滚 10次命中计数
var gaokao_stacks: int = 0 # 高三一百天
var dog_combo_stacks: int = 0 # 大狗叫
var dingdong_stacks: int = 0 # 叮咚鸡
var nicotine_timer: float = 0.0
var nicotine_slow_timer: float = 0.0
var frog_timer: float = 0.0
var still_timer: float = 0.0
var room_first_attack_done: bool = false
var shrine_atk_bonus: float = 0.0
var vc_paid_upfront: bool = false

# 战利品累计
var earned_gold: int = 0
var earned_materials: int = 0
var monsters_killed: int = 0
var run_ended: bool = false
var modal_paused: bool = false

# 房间实体列表
var obstacles: Array[Rect2] = []
var enemies: Array[Dictionary] = []
var projectiles: Array[Dictionary] = []
var turrets: Array[Dictionary] = []
var chest_node: Sprite2D = null
var chest_pos := Vector2.ZERO
var chest_available: bool = false
var shrine_node: Sprite2D = null
var shrine_pos := Vector2.ZERO
var shrine_available: bool = false
var portal_node: Sprite2D = null
var portal_pos := Vector2.ZERO
var portal_available: bool = false
var door_nodes: Dictionary = {} # dir -> Sprite2D

# 贴图缓存
var tex_cache: Dictionary = {}

var player_statuses: Dictionary = {}
var progress := {"autumn": 0, "hits": 0, "shots": 0, "wei": 0.0, "dot": 0.0, "previous": -1.0, "stat": "", "factor": 1.0, "pets": 0}
var pets: Array[Sprite2D] = []
var bandit_distance := 0.0
var bandits := 0
var trail_cd := 0.0
var pause_view: ColorRect
var status_bar: HFlowContainer
var status_key := ""
const ROOM_STATS := {"attack": "攻击", "attack_speed": "攻速", "move_speed": "移速", "crit_damage": "暴伤"}


static func theme_rules(id: String) -> Dictionary:
	var themes: Variant = GameData.get_combat_config().get("themes", {})
	var cfg: Dictionary = {}
	if themes is Dictionary:
		cfg = themes.get(id, {})
	elif themes is Array:
		for entry in themes:
			if str(entry.get("id", "")) == id:
				cfg = entry
				break
	return {
		"difficulty": float(cfg.get("difficulty_multiplier", cfg.get("difficulty_mult", cfg.get("monster_multiplier", 1.30 if id == "mine" else 1.0)))),
		"reward": float(cfg.get("reward_multiplier", cfg.get("reward_mult", 1.45 if id == "mine" else 1.0)))
	}


func setup_from_active_expedition() -> bool:
	if not InventoryManager.has_active_expedition():
		return false
	var exp: Dictionary = InventoryManager.active_expedition
	run_id = str(exp.get("run_id", ""))
	map_seed = int(exp.get("map_seed", 2026))
	var cid := str(exp.get("card_id", ""))
	card = InventoryManager.get_card(cid)
	if card == null:
		return false
	battle_penalties = exp.get("battle_penalties", []).duplicate(true)
	combat_cfg = GameData.get_combat_config()
	rng.seed = map_seed
	theme_id = str(exp.get("theme_id", "forest"))
	var rules := theme_rules(theme_id)
	difficulty = float(rules.difficulty)
	reward_mult = float(rules.reward)
	wolf_time = float(exp.get("wolf_time", 0.0))
	wolf_charges = int(exp.get("wolf_charges", 0))
	hot_damage = int(exp.get("hot_damage", 0))
	hot_speed = int(exp.get("hot_speed", 0))
	progress.merge(exp.get("stage3", {}), true)
	player_statuses = exp.get("player_statuses", {}).duplicate(true)

	# 解析词条与常用标记
	card_affixes.clear()
	affix_ids.clear()
	for aid in card.get_affix_ids():
		var a := GameData.get_affix(aid)
		if not a.is_empty():
			card_affixes.append(a)
			affix_ids[aid] = true

	affix_flags = {
		"burn_stackable": _has_affix("forest_arson"),
		"buy_one_get_one": _has_affix("buy_one_get_one"),
		"steam": _has_affix("steam"),
		"super_ice": _has_affix("toxic_ice"),
		"electric_spark": _has_affix("electric_spark")
	}

	# 生成确定性随机地牢并恢复存档进度
	dungeon = DungeonGenCls.generate_dungeon(map_seed, combat_cfg.get("dungeon", {}))
	var saved_cur: Array = exp.get("current_coord", [0, 0])
	current_coord = Vector2i(int(saved_cur[0]), int(saved_cur[1]))
	if not dungeon["rooms"].has(current_coord):
		current_coord = dungeon["start_coord"]

	cleared_coords.clear()
	for c in exp.get("cleared_coords", [[0, 0]]):
		if typeof(c) == TYPE_ARRAY and c.size() >= 2:
			cleared_coords[Vector2i(int(c[0]), int(c[1]))] = true
	claimed_rewards.clear()
	for c in exp.get("claimed_reward_coords", []):
		if typeof(c) == TYPE_ARRAY and c.size() >= 2:
			claimed_rewards[Vector2i(int(c[0]), int(c[1]))] = true
	visited_coords.clear()
	for c in exp.get("visited_coords", [[current_coord.x, current_coord.y]]):
		if typeof(c) == TYPE_ARRAY and c.size() >= 2:
			visited_coords[Vector2i(int(c[0]), int(c[1]))] = true
	visited_coords[current_coord] = true

	# §7 P0-1/P0-2/P1-1：只读续局快照，绝不重复扣 VC 费用，完整恢复战利品、血量与祝福状态
	vc_paid_upfront = bool(exp.get("vc_paid_upfront", false))
	earned_gold = int(exp.get("earned_gold", 0))
	earned_materials = int(exp.get("earned_materials", 0))
	monsters_killed = int(exp.get("monsters_killed", 0))
	revive_used = bool(exp.get("revive_used", false))
	revived_bonus_active = bool(exp.get("revived_bonus_active", false))
	shrine_atk_bonus = float(exp.get("shrine_atk_bonus", 0.0))

	_recompute_hero_stats(false)
	hero_max_hp = float(hero_stats.get("max_hp", 100.0))
	var saved_hp := float(exp.get("hero_hp", -1.0))
	hero_hp = clampf(saved_hp, 1.0, hero_max_hp) if saved_hp > 0.0 else hero_max_hp
	return true


func _ready() -> void:
	if card == null and not setup_from_active_expedition():
		set_physics_process(false)
		return
	_preload_textures()
	_build_scene_layers()
	_build_hud()
	status_bar = HFlowContainer.new()
	status_bar.position = Vector2(16, 96)
	status_bar.size.x = 334
	status_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(status_bar)
	for i in range(clampi(int(progress.pets), 0, 2)):
		_add_pet(hero_pos)
	_enter_room(current_coord, "", true)


func _preload_textures() -> void:
	var paths := {
		"floor_0": "res://assets/dungeon/floor_0.png",
		"floor_1": "res://assets/dungeon/floor_1.png",
		"floor_2": "res://assets/dungeon/floor_2.png",
		"floor_3": "res://assets/dungeon/floor_3.png",
		"wall_top": "res://assets/dungeon/wall_top.png",
		"wall_face": "res://assets/dungeon/wall_face.png",
		"door_locked": "res://assets/dungeon/door_locked.png",
		"door_open": "res://assets/dungeon/door_open.png",
		"crate": "res://assets/dungeon/crate.png",
		"chest_closed": "res://assets/dungeon/chest_closed.png",
		"chest_open": "res://assets/dungeon/chest_open.png",
		"shrine": "res://assets/dungeon/shrine.png",
		"portal": "res://assets/dungeon/portal.png",
		"hero": "res://assets/characters/hero_side.png",
		"capybara": "res://assets/sprites/capybara.png",
		"slime_0": "res://assets/sprites/slime_0.png",
		"slime_1": "res://assets/sprites/slime_1.png",
		"spore_0": "res://assets/sprites/spore_0.png",
		"spore_1": "res://assets/sprites/spore_1.png",
		"boss": "res://assets/monsters/forest_boss.png",
		"turret": "res://assets/sprites/turret.png",
		"proj_player": "res://assets/sprites/proj_player.png",
		"proj_fire": "res://assets/sprites/proj_fire.png",
		"proj_ice": "res://assets/sprites/proj_ice.png",
		"proj_poison": "res://assets/sprites/proj_poison.png",
		"proj_shock": "res://assets/sprites/proj_shock.png",
		"proj_enemy": "res://assets/sprites/proj_enemy.png"
	}
	var replacements := {
		"werewolf": "sprites/werewolf",
		"mushroom": "sprites/mushroom_hazard",
		"hero": "sprites/hero_0"
	}
	if theme_id == "mine":
		for tile in ["floor_0", "floor_1", "floor_2", "floor_3", "wall_top", "wall_face"]:
			replacements[tile] = "dungeon/mine_" + str(tile)
		for frame in range(2):
			replacements["slime_%d" % frame] = "sprites/mine_golem_%d" % frame
			replacements["spore_%d" % frame] = "sprites/mine_bat_%d" % frame
		replacements["boss"] = "sprites/mine_boss"
	for key in replacements:
		var path: String = "res://assets/%s.png" % replacements[key]
		if ResourceLoader.exists(path):
			paths[key] = path
	for k in paths.keys():
		if ResourceLoader.exists(paths[k]):
			tex_cache[k] = load(paths[k])
	for key: String in ["proj_magnet", "proj_qigong"]:
		tex_cache[key] = UiKit.texture("res://assets/sprites/%s.png" % key, tex_cache.get("proj_player"))


func _build_scene_layers() -> void:
	var backdrop := ColorRect.new()
	backdrop.size = Vector2(1280, 720)
	backdrop.color = Color(0.06, 0.05, 0.06)
	backdrop.z_index = -20
	add_child(backdrop)

	camera = Camera2D.new()
	camera.position = Vector2(640, 360)
	camera.enabled = true
	add_child(camera)

	room_layer = Node2D.new()
	room_layer.name = "RoomLayer"
	add_child(room_layer)

	entity_layer = Node2D.new()
	entity_layer.name = "EntityLayer"
	entity_layer.y_sort_enabled = true
	add_child(entity_layer)

	projectile_layer = Node2D.new()
	projectile_layer.name = "ProjectileLayer"
	projectile_layer.z_index = 25
	add_child(projectile_layer)

	vfx = VfxPlayerScript.new()
	vfx.name = "VfxPlayer"
	vfx.target_camera = camera
	add_child(vfx)

	# 主角节点
	hero_node = Node2D.new()
	hero_node.name = "Hero"
	UiKit.shadow(hero_node, 19)
	hero_sprite = Sprite2D.new()
	hero_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var use_capy := _has_affix("capybara") and tex_cache.has("capybara")
	var htex: Texture2D = tex_cache["capybara"] if use_capy else tex_cache.get("hero", null)
	if htex != null:
		hero_sprite.texture = htex
		var sz := htex.get_size()
		var s := 54.0 / maxf(1.0, sz.y)
		hero_sprite.scale = Vector2(s, s)
		hero_sprite.offset = Vector2(0, -sz.y * 0.35)
	hero_node.add_child(hero_sprite)
	_update_form()

	prompt_lbl = Label.new()
	prompt_lbl.position = Vector2(-120, -68)
	prompt_lbl.size = Vector2(240, 24)
	prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_lbl.add_theme_font_size_override("font_size", 13)
	prompt_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.55))
	prompt_lbl.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.04))
	prompt_lbl.add_theme_constant_override("outline_size", 4)
	prompt_lbl.visible = false
	hero_node.add_child(prompt_lbl)
	entity_layer.add_child(hero_node)


func _build_hud() -> void:
	hud_layer = CanvasLayer.new()
	hud_layer.name = "CombatHUD"
	add_child(hud_layer)

	# 顶部状态条
	var top := PanelContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.custom_minimum_size = Vector2(0, 62)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.10, 0.07, 0.07, 0.94)
	st.border_color = Color(0.62, 0.45, 0.25)
	st.border_width_bottom = 2
	st.set_content_margin_all(8)
	top.add_theme_stylebox_override("panel", st)
	hud_layer.add_child(top)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 14)
	top.add_child(hbox)

	var hp_wrap := VBoxContainer.new()
	hp_wrap.custom_minimum_size = Vector2(220, 0)
	hp_label = Label.new()
	hp_label.add_theme_font_size_override("font_size", 13)
	hp_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.72))
	hp_bar = ProgressBar.new()
	hp_bar.custom_minimum_size = Vector2(210, 18)
	hp_bar.show_percentage = false
	hp_wrap.add_child(hp_label)
	hp_wrap.add_child(hp_bar)
	hbox.add_child(hp_wrap)

	room_info_lbl = Label.new()
	room_info_lbl.add_theme_font_size_override("font_size", 15)
	room_info_lbl.add_theme_color_override("font_color", Color(0.98, 0.88, 0.62))
	hbox.add_child(room_info_lbl)

	loot_lbl = Label.new()
	loot_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	loot_lbl.add_theme_font_size_override("font_size", 15)
	loot_lbl.add_theme_color_override("font_color", Color(0.76, 0.95, 0.72))
	hbox.add_child(loot_lbl)

	var retreat_btn := Button.new()
	retreat_btn.text = "提前撤退结算"
	retreat_btn.pressed.connect(func() -> void:
		if not modal_paused:
			_end_expedition(false, true)
	)
	hbox.add_child(retreat_btn)

	# 词条条幅（顶部下方）
	affix_bar_lbl = Label.new()
	affix_bar_lbl.position = Vector2(16, 66)
	affix_bar_lbl.size = Vector2(1000, 26)
	affix_bar_lbl.add_theme_font_size_override("font_size", 12)
	affix_bar_lbl.add_theme_color_override("font_color", Color(0.90, 0.82, 0.66))
	hud_layer.add_child(affix_bar_lbl)

	# Boss 专属大血条
	boss_bar_wrap = PanelContainer.new()
	boss_bar_wrap.position = Vector2(360, 74)
	boss_bar_wrap.custom_minimum_size = Vector2(560, 38)
	boss_bar_wrap.visible = false
	var bst := StyleBoxFlat.new()
	bst.bg_color = Color(0.16, 0.06, 0.07, 0.92)
	bst.border_color = Color(0.95, 0.42, 0.25)
	bst.set_border_width_all(2)
	bst.set_content_margin_all(6)
	boss_bar_wrap.add_theme_stylebox_override("panel", bst)
	var bv := VBoxContainer.new()
	boss_label = Label.new()
	boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_label.add_theme_font_size_override("font_size", 13)
	boss_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.52))
	boss_bar = ProgressBar.new()
	boss_bar.custom_minimum_size = Vector2(540, 14)
	boss_bar.show_percentage = false
	bv.add_child(boss_label)
	bv.add_child(boss_bar)
	boss_bar_wrap.add_child(bv)
	hud_layer.add_child(boss_bar_wrap)

	# 右上角迷你地图
	var map_panel := PanelContainer.new()
	map_panel.position = Vector2(1118, 72)
	map_panel.custom_minimum_size = Vector2(148, 148)
	var mst := StyleBoxFlat.new()
	mst.bg_color = Color(0.08, 0.06, 0.07, 0.88)
	mst.border_color = Color(0.62, 0.48, 0.30)
	mst.set_border_width_all(1)
	map_panel.add_theme_stylebox_override("panel", mst)
	minimap_ctrl = Control.new()
	minimap_ctrl.custom_minimum_size = Vector2(140, 140)
	minimap_ctrl.draw.connect(_draw_minimap)
	map_panel.add_child(minimap_ctrl)
	hud_layer.add_child(map_panel)

	# 手机端触控虚拟摇杆 + 右侧冲刺/交互按钮（TapTap 移动端兼容）
	_build_mobile_controls()
	_build_shrine_modal()
	_build_settlement_modal()


func _build_mobile_controls() -> void:
	mobile_controls_root = Control.new()
	mobile_controls_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mobile_controls_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# §7 P1-3：触屏设备默认显示，桌面端可随时点击角落按钮开关预览
	mobile_controls_root.visible = DisplayServer.is_touchscreen_available()
	hud_layer.add_child(mobile_controls_root)

	var ring := Panel.new()
	ring.position = joy_base_pos - Vector2(joy_radius, joy_radius)
	ring.size = Vector2(joy_radius * 2.0, joy_radius * 2.0)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rst := StyleBoxFlat.new()
	rst.bg_color = Color(0.95, 0.85, 0.65, 0.10)
	rst.border_color = Color(0.95, 0.82, 0.50, 0.38)
	rst.set_border_width_all(2)
	rst.set_corner_radius_all(int(joy_radius))
	ring.add_theme_stylebox_override("panel", rst)
	mobile_controls_root.add_child(ring)

	joy_knob = Panel.new()
	joy_knob.size = Vector2(40, 40)
	joy_knob.position = joy_base_pos - Vector2(20, 20)
	joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var kst := StyleBoxFlat.new()
	kst.bg_color = Color(0.98, 0.82, 0.46, 0.50)
	kst.set_corner_radius_all(20)
	joy_knob.add_theme_stylebox_override("panel", kst)
	mobile_controls_root.add_child(joy_knob)

	var dash_btn := Button.new()
	dash_btn.text = "冲刺\n[Space]"
	dash_btn.position = Vector2(1152, 565)
	dash_btn.size = Vector2(96, 68)
	dash_btn.focus_mode = Control.FOCUS_NONE
	dash_btn.pressed.connect(_trigger_dash)
	mobile_controls_root.add_child(dash_btn)

	var use_btn := Button.new()
	use_btn.text = "交互 [E]"
	use_btn.position = Vector2(1152, 495)
	use_btn.size = Vector2(96, 56)
	use_btn.focus_mode = Control.FOCUS_NONE
	use_btn.pressed.connect(_try_interact)
	mobile_controls_root.add_child(use_btn)

	var toggle_touch_btn := Button.new()
	toggle_touch_btn.text = "触控摇杆"
	toggle_touch_btn.position = Vector2(16, 676)
	toggle_touch_btn.size = Vector2(92, 30)
	toggle_touch_btn.focus_mode = Control.FOCUS_NONE
	toggle_touch_btn.pressed.connect(func():
		mobile_controls_root.visible = not mobile_controls_root.visible
		_reset_joystick()
	)
	hud_layer.add_child(toggle_touch_btn)


func _build_shrine_modal() -> void:
	shrine_modal = PanelContainer.new()
	shrine_modal.visible = false
	shrine_modal.position = Vector2(360, 200)
	shrine_modal.custom_minimum_size = Vector2(560, 290)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.12, 0.09, 0.08, 0.97)
	st.border_color = Color(0.45, 0.86, 0.72)
	st.set_border_width_all(2)
	st.set_corner_radius_all(8)
	st.set_content_margin_all(18)
	shrine_modal.add_theme_stylebox_override("panel", st)
	hud_layer.add_child(shrine_modal)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	shrine_modal.add_child(vb)

	var title := Label.new()
	title.text = "森林古祭坛 — 选择一项祝福"
	title.add_theme_font_size_override("font_size", 21)
	title.add_theme_color_override("font_color", Color(0.65, 1.0, 0.86))
	vb.add_child(title)

	var b1 := Button.new()
	b1.text = "1. 饮用泉水：立即恢复 45% 最大生命值"
	b1.custom_minimum_size = Vector2(0, 44)
	b1.pressed.connect(func():
		var prev_hp := hero_hp
		hero_hp = minf(hero_max_hp, hero_hp + hero_max_hp * 0.45)
		if not _claim_shrine("恢复 45% 生命值！", 0):
			hero_hp = prev_hp
	)
	var b2 := Button.new()
	b2.text = "2. 战意祝福：本局剩余房间攻击力 +25%"
	b2.custom_minimum_size = Vector2(0, 44)
	b2.pressed.connect(func():
		var prev_bonus := shrine_atk_bonus
		shrine_atk_bonus += 0.25
		if not _claim_shrine("本局攻击力 +25%！", 0):
			shrine_atk_bonus = prev_bonus
		_recompute_hero_stats(false)
	)
	var b3 := Button.new()
	b3.text = "3. 献祭 25 金币：祈求 3 份锻造材料"
	b3.custom_minimum_size = Vector2(0, 44)
	b3.pressed.connect(func():
		if not EconomyManager.can_afford_gold(25):
			vfx.spawn_floating_text(hero_pos, "金币不足！", Color(1.0, 0.45, 0.45), 16)
			return
		var prev_mat := earned_materials
		var boss_materials := roundi(3.0 * reward_mult)
		earned_materials += boss_materials
		if not _claim_shrine("献祭成功，额外获得 3 材料！", 25):
			earned_materials = prev_mat
	)
	var b4 := Button.new()
	b4.text = "离开祭坛"
	b4.pressed.connect(func():
		shrine_modal.visible = false
		modal_paused = false
	)
	vb.add_child(b1)
	vb.add_child(b2)
	vb.add_child(b3)
	vb.add_child(b4)


func _build_settlement_modal() -> void:
	settlement_modal = PanelContainer.new()
	settlement_modal.visible = false
	settlement_modal.position = Vector2(340, 165)
	settlement_modal.custom_minimum_size = Vector2(600, 380)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.11, 0.08, 0.08, 0.98)
	st.border_color = Color(0.95, 0.76, 0.36)
	st.set_border_width_all(2)
	st.set_corner_radius_all(8)
	st.set_content_margin_all(20)
	settlement_modal.add_theme_stylebox_override("panel", st)
	hud_layer.add_child(settlement_modal)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	settlement_modal.add_child(vb)

	var title := Label.new()
	title.text = "出征结算报告"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(1.0, 0.89, 0.56))
	vb.add_child(title)

	settlement_body = Label.new()
	settlement_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	settlement_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	settlement_body.add_theme_font_size_override("font_size", 16)
	settlement_body.add_theme_color_override("font_color", Color(0.94, 0.88, 0.78))
	vb.add_child(settlement_body)

	settlement_action_btn = Button.new()
	settlement_action_btn.text = "返回店铺继续锻造"
	settlement_action_btn.custom_minimum_size = Vector2(0, 48)
	settlement_action_btn.pressed.connect(_on_settlement_action_pressed)
	vb.add_child(settlement_action_btn)


func _enter_room(coord: Vector2i, entered_from_dir: String, restoring: bool = false) -> void:
	var checkpoint: Dictionary = InventoryManager.active_expedition
	if restoring and checkpoint.has("room_rng_start"):
		rng.state = int(str(checkpoint.room_rng_start))
	room_rng_start = rng.state
	current_coord = coord
	var fresh := not visited_coords.has(coord) or (restoring and not checkpoint.has("room_rng_start"))
	bandits = 0
	bandit_distance = 0.0
	visited_coords[coord] = true
	room_combat_time = 0.0
	room_first_attack_done = false
	frog_timer = 5.0 if _has_affix("boiling_frog") else 0.0

	_clear_room_objects()
	var room: Dictionary = dungeon["rooms"][coord]
	var rtype := str(room.get("type", "combat"))
	var doors: Array = room.get("doors", [])

	# 1. 绘制地面与石墙
	var room_rng := RandomNumberGenerator.new()
	room_rng.seed = map_seed * 31 + coord.x * 97 + coord.y * 193
	for gx in range(GRID_W):
		for gy in range(GRID_H):
			var is_border := (gx == 0 or gx == GRID_W - 1 or gy == 0 or gy == GRID_H - 1)
			var spr := Sprite2D.new()
			spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			spr.centered = false
			spr.position = ARENA_ORIGIN + Vector2(gx * TILE_SIZE, gy * TILE_SIZE)
			var key := "wall_top" if is_border else ("floor_%d" % room_rng.randi_range(0, 3))
			if is_border and gy == 0:
				key = "wall_face"
			var t: Texture2D = tex_cache.get(key, null)
			if t != null:
				spr.texture = t
				spr.scale = Vector2(TILE_SIZE / t.get_size().x, TILE_SIZE / t.get_size().y)
			room_layer.add_child(spr)

	# 2. 放置 N/S/E/W 门
	door_nodes.clear()
	for d in doors:
		var ds := Sprite2D.new()
		ds.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ds.position = _door_world_pos(str(d))
		ds.z_index = 5
		var dt: Texture2D = tex_cache.get("door_open", null)
		if dt != null:
			ds.texture = dt
		room_layer.add_child(ds)
		door_nodes[str(d)] = ds

	# 3. 放置安全室内掩体箱（绝不堵门与中心出生点）
	obstacles.clear()
	if rtype in ["combat", "exit"]:
		var crate_cells := [Vector2i(5, 3), Vector2i(13, 3), Vector2i(5, 7), Vector2i(13, 7)]
		for cell in crate_cells:
			if room_rng.randf() < 0.72:
				var cpos := ARENA_ORIGIN + Vector2(cell.x * TILE_SIZE, cell.y * TILE_SIZE)
				obstacles.append(Rect2(cpos + Vector2(4, 4), Vector2(TILE_SIZE - 8, TILE_SIZE - 8)))
				var cs := Sprite2D.new()
				cs.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				cs.centered = false
				cs.position = cpos
				cs.z_index = 4
				var ct: Texture2D = tex_cache.get("crate", null)
				if ct != null:
					cs.texture = ct
					cs.scale = Vector2(TILE_SIZE / ct.get_size().x, TILE_SIZE / ct.get_size().y)
				room_layer.add_child(cs)

	# 4. 放置主角入场位置
	var center := ARENA_ORIGIN + Vector2(GRID_W * TILE_SIZE * 0.5, GRID_H * TILE_SIZE * 0.5)
	match entered_from_dir:
		"N": hero_pos = _door_world_pos("N") + Vector2(0, 62)
		"S": hero_pos = _door_world_pos("S") + Vector2(0, -62)
		"E": hero_pos = _door_world_pos("E") + Vector2(-62, 0)
		"W": hero_pos = _door_world_pos("W") + Vector2(62, 0)
		_: hero_pos = center
	# 刷怪会排除主角周围区域，恢复站位必须早于重建敌人。
	if restoring:
		var saved_pos: Array = checkpoint.get("hero_pos", [])
		if saved_pos.size() == 2:
			var restored_pos := Vector2(float(saved_pos[0]), float(saved_pos[1]))
			var bounds := Rect2(ARENA_ORIGIN, Vector2(GRID_W, GRID_H) * TILE_SIZE).grow(-TILE_SIZE)
			if bounds.has_point(restored_pos) and not _point_in_obstacle(restored_pos, 16.0):
				hero_pos = restored_pos
	hero_node.position = hero_pos

	# 5. 生成房型内容（怪物 / 宝箱 / 祭坛 / Boss）
	var already_cleared := cleared_coords.has(coord)
	if rtype == "combat" and not already_cleared:
		_spawn_combat_wave(room_rng)
	elif rtype == "exit" and not already_cleared:
		_spawn_boss_wave(room_rng)
	elif rtype == "exit" and already_cleared:
		_spawn_extraction_portal(center)
	elif rtype == "reward":
		cleared_coords[coord] = true
		_spawn_reward_chest(center, not claimed_rewards.has(coord))
	elif rtype == "event":
		cleared_coords[coord] = true
		_spawn_shrine(center, not claimed_rewards.has(coord))
	else:
		cleared_coords[coord] = true

	if restoring and checkpoint.has("combat_rng"):
		rng.state = int(str(checkpoint.combat_rng))
	if fresh or not restoring:
		progress.stat = ""
		progress.factor = 1.0
		if fresh and _has_affix("internet_addiction"):
			var keys := ROOM_STATS.keys()
			progress.stat = str(keys[rng.randi_range(0, keys.size() - 1)])
			var outcomes: Array = _params("internet_addiction").outcomes
			progress.factor = 1.0 + float(outcomes[0 if rng.randf() < float(outcomes[0].chance) else 1].value)
			vfx.spawn_floating_text(hero_pos, _internet_text(), UiKit.GOLD, 20)
	for pet in pets:
		pet.position = hero_pos
	var fade := ColorRect.new()
	fade.color = Color("#100b0a")
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(fade)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var transition := fade.create_tween()
	transition.tween_property(fade, "modulate:a", 0.0, 0.18)
	transition.tween_callback(fade.queue_free)
	_recompute_hero_stats(false)
	_update_door_visuals()
	_save_room()
	_refresh_hud()
	minimap_ctrl.queue_redraw()


func _clear_room_objects() -> void:
	_clear_mushrooms()
	for c in room_layer.get_children():
		c.queue_free()
	for e in enemies:
		if is_instance_valid(e.get("node")):
			e["node"].queue_free()
	enemies.clear()
	for p in projectiles:
		if is_instance_valid(p.get("node")):
			p["node"].queue_free()
	projectiles.clear()
	for t in turrets:
		if is_instance_valid(t.get("node")):
			t["node"].queue_free()
	turrets.clear()
	chest_node = null
	chest_available = false
	shrine_node = null
	shrine_available = false
	portal_node = null
	portal_available = false


func _door_world_pos(dir: String) -> Vector2:
	var w := GRID_W * TILE_SIZE
	var h := GRID_H * TILE_SIZE
	match dir:
		"N": return ARENA_ORIGIN + Vector2(w * 0.5, TILE_SIZE * 0.5)
		"S": return ARENA_ORIGIN + Vector2(w * 0.5, h - TILE_SIZE * 0.5)
		"W": return ARENA_ORIGIN + Vector2(TILE_SIZE * 0.5, h * 0.5)
		"E": return ARENA_ORIGIN + Vector2(w - TILE_SIZE * 0.5, h * 0.5)
		_: return ARENA_ORIGIN + Vector2(w * 0.5, h * 0.5)


func _spawn_combat_wave(room_rng: RandomNumberGenerator) -> void:
	var base_count := room_rng.randi_range(3, 5)
	if _has_affix("come_here"):
		base_count = int(ceil(float(base_count) * 1.5))
	var sleeping := _has_affix("advanced_math")
	var atk_mult := 1.5 if _has_affix("legendary_gaming") else 1.0
	for i in range(base_count):
		var is_ranged := (i % 2 == 1)
		var pos := _find_safe_spawn_pos(room_rng)
		_spawn_enemy("ranged" if is_ranged else "melee", pos, atk_mult, sleeping)


func _spawn_boss_wave(room_rng: RandomNumberGenerator) -> void:
	var center := ARENA_ORIGIN + Vector2(GRID_W * TILE_SIZE * 0.5, GRID_H * TILE_SIZE * 0.42)
	var atk_mult := 1.5 if _has_affix("legendary_gaming") else 1.0
	_spawn_enemy("boss", center, atk_mult, false)
	# 附带 2 只森林小怪护卫
	for _k in range(2):
		_spawn_enemy("melee", _find_safe_spawn_pos(room_rng), atk_mult, false)


func _find_safe_spawn_pos(room_rng: RandomNumberGenerator) -> Vector2:
	for _attempt in range(30):
		var gx := room_rng.randi_range(2, GRID_W - 3)
		var gy := room_rng.randi_range(2, GRID_H - 3)
		var pos := ARENA_ORIGIN + Vector2((gx + 0.5) * TILE_SIZE, (gy + 0.5) * TILE_SIZE)
		if pos.distance_to(hero_pos) < 160.0:
			continue
		if _point_in_obstacle(pos, 20.0):
			continue
		return pos
	return ARENA_ORIGIN + Vector2(GRID_W * TILE_SIZE * 0.5, GRID_H * TILE_SIZE * 0.5)


func _spawn_enemy(kind: String, pos: Vector2, atk_mult: float, sleeping: bool) -> void:
	var node := Node2D.new()
	node.position = pos
	var spr := Sprite2D.new()
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	var max_hp := 62.0
	var atk := 11.0
	var speed := 82.0
	var shoot_cd := 1.9
	var radius := 20.0
	var is_boss := false
	var tex_key := "slime_0"
	var alt_tex_key := "slime_1"

	if kind == "ranged":
		max_hp = 48.0
		atk = 10.0
		speed = 68.0
		tex_key = "spore_0"
		alt_tex_key = "spore_1"
	elif kind == "boss":
		max_hp = 520.0
		atk = 18.0
		speed = 92.0
		shoot_cd = 2.1
		radius = 44.0
		is_boss = true
		tex_key = "boss"
		alt_tex_key = "boss"

	max_hp *= difficulty
	atk *= difficulty
	var t: Texture2D = tex_cache.get(tex_key, null)
	if t != null:
		spr.texture = t
		var target_h := 104.0 if is_boss else 48.0
		var s := target_h / maxf(1.0, t.get_size().y)
		spr.scale = Vector2(s, s)
	node.add_child(spr)
	UiKit.shadow(node, radius, radius)
	if kind != "melee":
		var ring := Line2D.new()
		ring.name = "Telegraph"
		ring.default_color = Color("#ff443e")
		ring.width = 3
		for i in range(33):
			ring.add_point(Vector2.from_angle(i * TAU / 32.0) * (radius + 6))
		ring.hide()
		node.add_child(ring)

	var mini_bar := ColorRect.new()
	mini_bar.size = Vector2(44 if not is_boss else 84, 5)
	mini_bar.position = Vector2(-mini_bar.size.x * 0.5, -34 if not is_boss else -62)
	mini_bar.color = Color(0.92, 0.24, 0.22)
	node.add_child(mini_bar)
	entity_layer.add_child(node)

	enemies.append({
		"kind": kind,
		"is_boss": is_boss,
		"node": node,
		"sprite": spr,
		"hp_rect": mini_bar,
		"hp_bar_full_w": mini_bar.size.x,
		"tex_a": tex_key,
		"tex_b": alt_tex_key,
		"anim_t": rng.randf(),
		"hp": max_hp,
		"max_hp": max_hp,
		"atk": atk * atk_mult,
		"speed": speed,
		"radius": radius,
		"attack_cd": rng.randf_range(0.6, shoot_cd),
		"base_cd": shoot_cd,
		"facing": Vector2.LEFT,
		"statuses": {},
		"dot_acc": 0.0,
		"doctor_dmg_acc": 0.0,
		"doctor_timer": 0.0,
		"flash_t": 0.0,
		"sleeping": sleeping,
		"boss_phase_idx": 0
	})


func _spawn_reward_chest(pos: Vector2, unopened: bool) -> void:
	chest_pos = pos
	chest_available = unopened
	chest_node = Sprite2D.new()
	chest_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	chest_node.position = pos
	chest_node.z_index = 6
	var t: Texture2D = tex_cache.get("chest_closed" if unopened else "chest_open", null)
	if t != null:
		chest_node.texture = t
		chest_node.scale = Vector2(1.2, 1.2)
	room_layer.add_child(chest_node)


func _spawn_shrine(pos: Vector2, available: bool) -> void:
	shrine_pos = pos
	shrine_available = available
	shrine_node = Sprite2D.new()
	shrine_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	shrine_node.position = pos
	shrine_node.z_index = 6
	var t: Texture2D = tex_cache.get("shrine", null)
	if t != null:
		shrine_node.texture = t
		shrine_node.scale = Vector2(1.3, 1.3)
	if not available:
		shrine_node.modulate = Color(0.5, 0.5, 0.55)
	room_layer.add_child(shrine_node)


func _spawn_extraction_portal(pos: Vector2) -> void:
	portal_pos = pos
	portal_available = true
	portal_node = Sprite2D.new()
	portal_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portal_node.position = pos
	portal_node.z_index = 6
	var t: Texture2D = tex_cache.get("portal", null)
	if t != null:
		portal_node.texture = t
		portal_node.scale = Vector2(1.25, 1.25)
	room_layer.add_child(portal_node)


func _update_door_visuals() -> void:
	var open := enemies.is_empty()
	var tex_key := "door_open" if open else "door_locked"
	var dt: Texture2D = tex_cache.get(tex_key, null)
	for d in door_nodes.keys():
		var spr: Sprite2D = door_nodes[d]
		if is_instance_valid(spr) and dt != null:
			spr.texture = dt


func _physics_process(delta: float) -> void:
	if run_ended or modal_paused or card == null:
		return
	if vfx.is_in_hitstop():
		return

	_update_timers(delta)
	if run_ended:
		return
	_update_hero_movement(delta)
	if run_ended:
		return
	_update_mushrooms(delta)
	if run_ended:
		return
	_update_hero_auto_attack(delta)
	if modal_paused:
		return
	_update_turrets(delta)
	_update_pets(delta)
	_update_enemies(delta)
	if run_ended or modal_paused:
		return
	_update_projectiles(delta)
	if run_ended or modal_paused:
		return
	_check_doors_and_prompts()
	_refresh_hud()


func _update_timers(delta: float) -> void:
	_tick_player_statuses(delta)
	if run_ended:
		return
	if wolf_time > 0.0:
		wolf_time = maxf(0.0, wolf_time - delta)
		if wolf_time == 0.0:
			_change_form(false)
	if not enemies.is_empty():
		room_combat_time += delta
	if dash_cooldown > 0.0:
		dash_cooldown = maxf(0.0, dash_cooldown - delta)
	if dash_timer > 0.0:
		dash_timer = maxf(0.0, dash_timer - delta)
	if invuln_timer > 0.0:
		invuln_timer = maxf(0.0, invuln_timer - delta)
		hero_sprite.modulate.a = 0.55 if int(invuln_timer * 20.0) % 2 == 0 else 1.0
	else:
		hero_sprite.modulate.a = 1.0

	if ma_timer > 0.0:
		ma_timer -= delta
		if ma_timer <= 0.0:
			ma_stacks = 0
	if revenge_timer > 0.0:
		revenge_timer = maxf(0.0, revenge_timer - delta)

	# 尼古丁：每 12 秒移速减半 2 秒
	if _has_affix("nicotine") and not enemies.is_empty():
		nicotine_timer += delta
		if nicotine_timer >= 12.0:
			nicotine_timer = 0.0
			nicotine_slow_timer = 2.0
			vfx.spawn_floating_text(hero_pos, "尼古丁减速!", Color(0.8, 0.6, 1.0), 14)
	if nicotine_slow_timer > 0.0:
		nicotine_slow_timer = maxf(0.0, nicotine_slow_timer - delta)

	# 温水煮青蛙：战斗开始前 5 秒每秒扣 5% 最大血量
	if frog_timer > 0.0 and not enemies.is_empty():
		var prev_sec := int(ceil(frog_timer))
		frog_timer = maxf(0.0, frog_timer - delta)
		if int(ceil(frog_timer)) < prev_sec:
			_damage_hero(hero_max_hp * 0.05, true, "温水煮青蛙")


func _update_hero_movement(delta: float) -> void:
	var move_vec := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	)
	if joy_vector.length() > 0.12:
		move_vec = joy_vector
	if move_vec.length() > 1.0:
		move_vec = move_vec.normalized()

	var is_moving := move_vec.length() > 0.1 or dash_timer > 0.0
	_recompute_hero_stats(is_moving)

	# 永动机：停止移动时每秒扣 2% 血量
	if _has_affix("perpetual_motion") and not enemies.is_empty():
		if not is_moving:
			still_timer += delta
			if still_timer >= 1.0:
				still_timer -= 1.0
				_damage_hero(hero_max_hp * 0.02, true, "永动机扣血")
		else:
			still_timer = 0.0

	var spd := float(hero_stats.get("move_speed", 190.0))
	if nicotine_slow_timer > 0.0:
		spd *= 0.5
	var velocity := Vector2.ZERO
	if dash_timer > 0.0:
		velocity = dash_dir * (spd * 2.75)
	else:
		velocity = move_vec * spd
		if move_vec.length() > 0.1:
			hero_facing = move_vec.normalized()
			if absf(move_vec.x) > 0.08:
				hero_sprite.flip_h = move_vec.x > 0.0

	hero_pos = _move_with_collision(hero_pos, velocity * delta, 16.0)
	_track_movement(hero_pos.distance_to(hero_node.position), delta)
	hero_node.position = hero_pos


func _move_with_collision(pos: Vector2, step: Vector2, radius: float) -> Vector2:
	var min_x := ARENA_ORIGIN.x + TILE_SIZE + radius
	var max_x := ARENA_ORIGIN.x + (GRID_W - 1) * TILE_SIZE - radius
	var min_y := ARENA_ORIGIN.y + TILE_SIZE + radius
	var max_y := ARENA_ORIGIN.y + (GRID_H - 1) * TILE_SIZE - radius

	var next_x := Vector2(clampf(pos.x + step.x, min_x, max_x), pos.y)
	if not _point_in_obstacle(next_x, radius):
		pos.x = next_x.x
	var next_y := Vector2(pos.x, clampf(pos.y + step.y, min_y, max_y))
	if not _point_in_obstacle(next_y, radius):
		pos.y = next_y.y
	return pos


func _point_in_obstacle(pos: Vector2, radius: float) -> bool:
	var box := Rect2(pos - Vector2(radius, radius), Vector2(radius * 2.0, radius * 2.0))
	for rect in obstacles:
		if rect.intersects(box):
			return true
	return false


func _params(id: String) -> Dictionary:
	return GameData.get_affix(id).get("params", {})


func _update_form() -> void:
	var key := "capybara" if _has_affix("capybara") else "hero"
	if wolf_time > 0.0 and tex_cache.has("werewolf"):
		key = "werewolf"
	var tex: Texture2D = tex_cache.get(key, tex_cache.get("hero"))
	if tex != null:
		hero_sprite.texture = tex
		hero_sprite.scale = Vector2.ONE * (64.0 if wolf_time > 0.0 else 54.0) / maxf(1.0, tex.get_size().y)
		hero_sprite.offset = Vector2(0, -tex.get_size().y * 0.35)


func _change_form(active: bool) -> void:
	var ratio := hero_hp / maxf(1.0, hero_max_hp)
	if active:
		wolf_charges -= 1
		wolf_time = float(_params("bold_werewolf").get("duration_sec", 5.0))
		vfx.spawn_floating_text(hero_pos, "悍跳狼！必暴击 · 吸血", Color("#ffac47"), 24)
	_recompute_hero_stats(false)
	hero_max_hp = float(hero_stats.max_hp)
	hero_hp = ratio * hero_max_hp
	_update_form()


func _clear_mushrooms() -> void:
	for item in mushrooms:
		item.queue_free()
	mushrooms.clear()
	mushroom_time = 0.0


func _update_mushrooms(delta: float) -> void:
	if enemies.is_empty() or not _has_affix("mushroom_lover"):
		return
	for i in range(mushrooms.size() - 1, -1, -1):
		if hero_pos.distance_to(mushrooms[i].position) <= 32.0:
			mushrooms[i].queue_free()
			mushrooms.remove_at(i)
	var params := _params("mushroom_lover")
	mushroom_time += delta
	var interval := float(params.get("spawn_interval_sec", 5.0))
	if mushroom_time < interval:
		return
	mushroom_time -= interval
	var cells: Array[Vector2] = []
	for x in range(2, GRID_W - 2):
		for y in range(2, GRID_H - 2):
			var pos := ARENA_ORIGIN + Vector2(x + 0.5, y + 0.5) * TILE_SIZE
			if pos.distance_to(hero_pos) < 64.0 or _point_in_obstacle(pos, 20.0):
				continue
			var occupied := false
			for item in mushrooms:
				if item.position == pos:
					occupied = true
					break
			if not occupied:
				cells.append(pos)
	if cells.is_empty():
		return
	var mushroom := Sprite2D.new()
	mushroom.texture = tex_cache.get("mushroom", tex_cache.get("spore_0"))
	mushroom.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mushroom.position = cells[rng.randi_range(0, cells.size() - 1)]
	entity_layer.add_child(mushroom)
	mushrooms.append(mushroom)
	vfx.spawn_floating_text(mushroom.position, "踩掉蘑菇！", Color("#ff855e"), 18)
	if mushrooms.size() > int(params.get("max_uncollected", 2)):
		mushroom_failure = true
		earned_gold = 0
		earned_materials = 0
		_end_expedition(false, false)


func _roll_choice() -> void:
	for id in ["programmer", "product_manager"]:
		if not _has_affix(id):
			continue
		var force_debug: bool = OS.is_debug_build() and DebugTools.fixed_map_seed >= 0 and not debug_choice_seen
		if force_debug or rng.randf() < float(_params(id).get("chance", 0.005)):
			debug_choice_seen = true
			_show_choice(id == "programmer")
		return


func _show_choice(programmer: bool) -> void:
	modal_paused = true
	_reset_joystick()
	choice_overlay = ColorRect.new()
	choice_overlay.theme = UiKit.make()
	choice_overlay.color = Color(0.05, 0.03, 0.02, 0.8)
	hud_layer.add_child(choice_overlay)
	choice_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	choice_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var options := VBoxContainer.new()
	options.add_theme_constant_override("separation", 12)
	panel.add_child(options)
	var heading := Label.new()
	heading.text = "程序猿热修控制台" if programmer else "产品经理需求评审窗"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 24)
	options.add_child(heading)
	var labels: Array = ["接下来 5 次攻击伤害 ×2.5", "接下来 5 次攻击攻速 ×2", "立即恢复 50% 最大生命"] if programmer else ["砍掉一只普通怪", "全部普通怪当前生命减半", "本局额外奖励 +35 金币"]
	var has_normal := enemies.any(func(e: Dictionary) -> bool: return not bool(e.is_boss))
	for i in range(labels.size()):
		var button := Button.new()
		button.text = labels[i]
		button.custom_minimum_size = Vector2(400, 56)
		button.disabled = not programmer and i < 2 and not has_normal
		button.pressed.connect(_choose.bind(programmer, i))
		options.add_child(button)
	UiKit.sound(self, "ui_open")


func _choose(programmer: bool, option: int) -> void:
	if choice_overlay == null or run_ended:
		return
	choice_overlay.queue_free()
	choice_overlay = null
	modal_paused = false
	UiKit.sound(self, "ui_click")
	if programmer:
		match option:
			0: hot_damage += 5
			1:
				if hot_speed == 0:
					attack_cooldown *= 0.5
				hot_speed += 5
			2: hero_hp = minf(hero_max_hp, hero_hp + hero_max_hp * 0.5)
	elif option == 2:
		earned_gold += 35
	else:
		for enemy in enemies.duplicate():
			var live := enemies.find(enemy)
			if live < 0 or bool(enemy.is_boss):
				continue
			_apply_damage_to_enemy(live, float(enemy.hp) * (1.0 if option == 0 else 0.5), false, "review")
			if option == 0:
				break
	_refresh_hud()


func _update_hero_auto_attack(delta: float) -> void:
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	if enemies.is_empty() or attack_cooldown > 0.0:
		return

	var melee := wolf_time > 0.0 or wolf_charges > 0
	var target := _find_nearest_enemy(hero_pos, 108.0 if wolf_time > 0.0 else 460.0)
	if target.is_empty():
		return

	if not melee and CombatMathCls.get_allowed_split_count(0, 1, projectiles.size(), combat_cfg) < 1:
		return
	if wolf_charges > 0:
		_change_form(true)
	var damage_scale := 2.5 if hot_damage > 0 else 1.0
	hot_damage = maxi(0, hot_damage - 1)
	hot_speed = maxi(0, hot_speed - 1)
	UiKit.sound(self, "attack_shoot")
	var aspd := maxf(0.25, float(hero_stats.get("attack_speed", 1.5)))
	if hot_speed > 0:
		var base_speed := float(combat_cfg.get("player_base", {}).get("attack_speed", 1.5))
		aspd = minf(aspd * 2.0, base_speed * float(combat_cfg.get("guardrails", {}).get("attack_speed_multiplier_cap", 5.0)))
	attack_cooldown = 1.0 / aspd

	# 违章建筑：每房第一次攻击召唤箭塔
	if not room_first_attack_done:
		room_first_attack_done = true
		if _has_affix("illegal_turret"):
			_spawn_turret(hero_pos + Vector2(0, 12))

	var target_pos: Vector2 = target["node"].position
	var dir := (target_pos - hero_pos).normalized()
	if dir.length() > 0.1:
		hero_facing = dir
		if absf(dir.x) > 0.08:
			hero_sprite.flip_h = dir.x > 0.0

	# 高三一百天：每次攻击 20% 概率叠层（上限 200%）
	if _has_affix("hundred_days_to_exam") and rng.randf() < 0.20:
		gaokao_stacks = mini(40, gaokao_stacks + 1)

	var element := _roll_element()
	var paid := false
	if _has_affix("magnet"):
		var cost := int(_params("magnet").gold_cost)
		if EconomyManager.can_afford_gold(cost) and str(InventoryManager.active_expedition.get("run_id", "")) == run_id:
			# 只提交费用，避免断线重刷未清房间时重复领取中途掉落。
			paid = InventoryManager.commit_expedition_checkpoint({}, cost, "magnet")
	_attack_effects(dir, damage_scale, element, melee)
	if melee:
		# 触发变身的首次攻击沿用原锁定目标，随后按近战距离索敌。
		_resolve_player_hit_enemy(enemies.find(target), {"dmg_scale": damage_scale, "vel": dir, "depth": 0, "element": element, "kind": "proj_magnet" if paid else ""})
		if not enemies.is_empty():
			_roll_choice()
		return

	# 决定本次发弹数量与角度（大狗叫 / 叮咚鸡）
	var shot_count := 1
	var spread_angle := 0.0
	if _has_affix("big_dog_bark"):
		dog_combo_stacks = mini(5, dog_combo_stacks + 1)
		shot_count += mini(2, 1 + dog_combo_stacks / 2)
		spread_angle = 0.12
	if _has_affix("ding_dong_chicken"):
		dingdong_stacks = mini(5, dingdong_stacks + 1)
		shot_count = maxi(shot_count, 2 + dingdong_stacks)
		spread_angle = 0.22

	var allowed := CombatMathCls.get_allowed_split_count(0, shot_count, projectiles.size(), combat_cfg)
	var proj_tex_key := "proj_magnet" if paid else _pick_player_proj_texture()
	for i in range(allowed):
		var offset_ang := 0.0 if allowed == 1 else (float(i) - float(allowed - 1) * 0.5) * spread_angle
		_spawn_projectile(true, hero_pos + dir * 18.0, dir.rotated(offset_ang), 470.0, 0, proj_tex_key, damage_scale, element)
	_roll_choice()


func _pick_player_proj_texture() -> String:
	if _has_any_burn():
		return "proj_fire"
	if _has_any_freeze():
		return "proj_ice"
	if _has_any_shock():
		return "proj_shock"
	if _has_any_poison():
		return "proj_poison"
	return "proj_player"


func _spawn_turret(pos: Vector2) -> void:
	var spr := Sprite2D.new()
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.position = pos
	var t: Texture2D = tex_cache.get("turret", null)
	if t != null:
		spr.texture = t
	UiKit.shadow(spr, 17, 16)
	entity_layer.add_child(spr)
	turrets.append({"node": spr, "pos": pos, "cd": 0.4})
	vfx.spawn_floating_text(pos, "违章箭塔就位!", Color(1.0, 0.86, 0.45), 14)


func _update_turrets(delta: float) -> void:
	for tr in turrets:
		tr["cd"] = float(tr["cd"]) - delta
		if float(tr["cd"]) <= 0.0 and not enemies.is_empty():
			var target := _find_nearest_enemy(tr["pos"], 440.0)
			if not target.is_empty():
				tr["cd"] = 1.0 / maxf(0.5, float(hero_stats.get("attack_speed", 1.5)))
				var dir := ((target["node"].position as Vector2) - (tr["pos"] as Vector2)).normalized()
				if CombatMathCls.get_allowed_split_count(0, 1, projectiles.size(), combat_cfg) >= 1:
					_spawn_projectile(true, tr["pos"], dir, 440.0, 1, "proj_player", 0.85, "", 0, false)


func _spawn_projectile(from_player: bool, pos: Vector2, dir: Vector2, speed: float, depth: int, tex_key: String, dmg_scale: float, element: String = "", attacker: int = 0, can_resplit: bool = true) -> void:
	if depth > 2 or projectiles.size() >= 120 or CombatMathCls.get_allowed_split_count(maxi(0, depth - 1), 1, projectiles.size(), combat_cfg) == 0:
		return
	var spr := Sprite2D.new()
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.position = pos
	spr.rotation = dir.angle()
	var t: Texture2D = tex_cache.get(tex_key, null)
	if t != null:
		spr.texture = t
		spr.scale = Vector2(1.4, 1.4)
	projectile_layer.add_child(spr)
	projectiles.append({
		"from_player": from_player,
		"kind": tex_key,
		"split": depth == 1 and can_resplit,
		"attacker": attacker,
		"element": element if element != "" or not from_player else _roll_element(),
		"node": spr,
		"pos": pos,
		"vel": dir.normalized() * speed,
		"depth": depth,
		"dmg_scale": dmg_scale,
		"life": 1.8,
		"hit_ids": {}
	})


func _update_projectiles(delta: float) -> void:
	var to_remove: Array[int] = []
	var arena_rect := Rect2(
		ARENA_ORIGIN + Vector2(TILE_SIZE, TILE_SIZE),
		Vector2((GRID_W - 2) * TILE_SIZE, (GRID_H - 2) * TILE_SIZE)
	)
	for i in range(projectiles.size()):
		if run_ended or modal_paused:
			break
		var p: Dictionary = projectiles[i]
		p["life"] = float(p["life"]) - delta
		var next_pos: Vector2 = p["pos"] + p["vel"] * delta
		p["pos"] = next_pos
		p["node"].position = next_pos

		if float(p["life"]) <= 0.0 or not arena_rect.has_point(next_pos) or (p.kind != "proj_qigong" and _point_in_obstacle(next_pos, 4.0)):
			to_remove.append(i)
			continue

		if bool(p["from_player"]):
			var hit_done := false
			for e_idx in range(enemies.size() - 1, -1, -1):
				if run_ended or modal_paused:
					break
				if e_idx >= enemies.size():
					continue
				var enemy: Dictionary = enemies[e_idx]
				var uid := int(enemy.node.get_instance_id())
				if p.hit_ids.has(uid):
					continue
				var epos: Vector2 = enemy["node"].position
				if next_pos.distance_to(epos) <= float(enemy["radius"]) + 8.0:
					p.hit_ids[uid] = true
					_resolve_player_hit_enemy(e_idx, p)
					if p.kind == "proj_qigong":
						continue
					hit_done = true
					break
			if hit_done:
				to_remove.append(i)
		else:
			if next_pos.distance_to(hero_pos) <= 20.0:
				_damage_hero(float(p["dmg_scale"]), false, "远程命中", int(p.attacker))
				to_remove.append(i)

	to_remove.reverse()
	for idx in to_remove:
		if idx < projectiles.size():
			if is_instance_valid(projectiles[idx]["node"]):
				projectiles[idx]["node"].queue_free()
			projectiles.remove_at(idx)


func _resolve_player_hit_enemy(enemy_idx: int, proj: Dictionary) -> void:
	if enemy_idx < 0 or enemy_idx >= enemies.size():
		return
	var enemy: Dictionary = enemies[enemy_idx]
	var epos: Vector2 = enemy["node"].position
	enemy["sleeping"] = false

	# 刻舟求剑：怪物 20% 概率闪避
	var def_eva := 0.20 if _has_affix("carve_the_boat") else 0.0
	var def_dr := 0.0
	if _has_affix("survivorship_bias"):
		def_dr += minf(0.25, float(monsters_killed % 6) * 0.05)

	var atk_stats := hero_stats.duplicate(true)
	atk_stats["attack"] = float(atk_stats["attack"]) * float(proj["dmg_scale"])
	if float(enemy.get("moral", 0.0)) > 0.0:
		atk_stats.attack = float(atk_stats.attack) * float(_params("moral_victory").damage_multiplier)

	var status_kinds := 0
	for sk in ["burn", "poison", "freeze", "shock"]:
		if enemy["statuses"].has(sk):
			status_kinds += 1

	var hit_dir: Vector2 = (proj["vel"] as Vector2).normalized()
	var is_front := hit_dir.dot(enemy["facing"] as Vector2) < -0.25

	var ctx := {
		"has_jingke": _has_affix("jing_ke"),
		"is_front_attack": is_front,
		"has_client_a": _has_affix("demanding_client"),
		"target_status_kind_count": status_kinds,
		"target_is_shocked": enemy["statuses"].has("shock"),
		"has_pullback": _has_affix("market_correction")
	}

	var res := CombatMathCls.calculate_hit(atk_stats, {"evasion": def_eva, "damage_reduction": def_dr}, ctx, rng)
	if bool(res["evaded"]):
		vfx.spawn_floating_text(epos, "闪避", Color(0.8, 0.85, 0.95), 14)
		return

	var dmg := float(res["final_damage"])
	var is_crit := bool(res["is_crit"])
	if _has_affix("empty_city"):
		player_statuses.empty_city = float(_params("empty_city").duration_sec)
	if str(proj.get("kind", "")) == "proj_magnet":
		enemy.stun = float(_params("magnet").stun_sec)
	var element := str(proj.get("element", ""))
	if element != "":
		vfx.spawn_floating_text(epos - Vector2(0, 32), "这瓜保熟吗？", Color("#a8ff87"), 15)
	if _has_affix("heartbreaker") and _has_affix("true_love"):
		dmg *= 1.0 + mini(3, enemies.size() - 1)
	_apply_damage_to_enemy(enemy_idx, dmg, is_crit, "attack")

	# 吸血回复
	var heal := float(res["lifesteal_heal"])
	if heal > 0.5:
		hero_hp = minf(hero_max_hp, hero_hp + heal)
		_proc_status("western_branch")

	# 并购：命中叠攻击上限 1000%
	if _has_affix("acquisition"):
		ma_stacks = mini(200, ma_stacks + 1)
		ma_timer = 10.0

	# 命中计数（暴风雪 / 天雷滚滚 每 10 次触发全屏）
	hit_counter += 1
	if hit_counter % 10 == 0:
		if _has_affix("blizzard"):
			_trigger_full_room_status("freeze")
		if _has_affix("rolling_thunder"):
			_trigger_full_room_status("shock")

	# 施加元素异常（若敌人仍存活）
	if enemy_idx < enemies.size() and enemies[enemy_idx] == enemy:
		_try_apply_on_hit_statuses(enemy_idx, element)

	# §7 P0-4：渣男按对象引用排除主目标并无放回抽样最多 3 名存活敌人，按实时索引扣血绝不越界
	if _has_affix("heartbreaker") and not _has_affix("true_love") and dmg > 0.0:
		var others: Array = []
		for oe in enemies:
			if oe != enemy and float(oe.get("hp", 0.0)) > 0.0:
				others.append(oe)
		var picks := mini(3, others.size())
		for _p in range(picks):
			var ridx := rng.randi_range(0, others.size() - 1)
			var chosen: Dictionary = others[ridx]
			others.remove_at(ridx)
			var live_idx := enemies.find(chosen)
			if live_idx >= 0:
				_apply_damage_to_enemy(live_idx, dmg, false, "splash")

	# 大狗叫叫叫：命中后分裂为 3 发（严格遵守深度 <=2 与 120 上限）
	var next_depth := int(proj["depth"]) + 1
	var bloom := next_depth == 2 and _has_affix("bloom_everywhere") and bool(proj.get("split", true))
	if proj.has("node") and (bloom or (_has_affix("triple_bark") and next_depth == 1)):
		var split_n := mini(120 - projectiles.size(), CombatMathCls.get_allowed_split_count(next_depth - 1, 2 if bloom else 3, projectiles.size(), combat_cfg))
		if split_n > 0:
			var base_ang := hit_dir.angle()
			for k in range(split_n):
				var ang := base_ang + (float(k) - (split_n - 1) * 0.5) * 0.65
				_spawn_projectile(true, epos, Vector2.from_angle(ang), 430.0, next_depth, _pick_player_proj_texture(), 0.65, element)


func _try_apply_on_hit_statuses(enemy_idx: int, element: String = "") -> void:
	if enemy_idx < 0 or enemy_idx >= enemies.size():
		return
	var enemy: Dictionary = enemies[enemy_idx]
	var base_chance := 0.50
	var override_c := float(hero_stats.get("element_chance_override", -1.0))
	if override_c > 0.0:
		base_chance = override_c

	var tries: Array[String] = []
	if _has_any_burn(): tries.append("burn")
	if _has_any_poison(): tries.append("poison")
	if _has_any_freeze(): tries.append("freeze")
	if _has_any_shock(): tries.append("shock")
	if element != "":
		tries.clear()
		tries.append(element)
		base_chance = 1.0

	# §7 P0-5：单次命中对 Boss 汇总所有异常与反应百分比伤害，严格统一封顶 <= 5%
	var is_boss := bool(enemy["is_boss"])
	var max_hp := float(enemy["max_hp"])
	var boss_cap_dmg := max_hp * float(combat_cfg.get("guardrails", {}).get("boss_percent_hp_damage_cap", 0.05))
	var hit_bonus_used := 0.0

	for st_name in tries:
		if rng.randf() <= base_chance:
			var r := CombatMathCls.apply_status_and_reactions(
				enemy["statuses"], st_name, 1, is_boss, max_hp, combat_cfg, affix_flags
			)
			if bool(r["applied"]):
				UiKit.sound(self, "status_" + str({"burn": "fire", "freeze": "ice"}.get(st_name, st_name)))
				vfx.play_vfx(st_name, enemy["node"].position, 1.35)
				for react in r["reactions"]:
					vfx.spawn_floating_text(enemy["node"].position + Vector2(0, -16), _reaction_cn(str(react)), Color(1.0, 0.72, 0.30), 18)
					if str(react) == "electric_spark":
						UiKit.sound(self, "explosion")
						vfx.play_vfx("explosion", enemy["node"].position, 1.6)
						vfx.trigger_shake(7.0)
					elif str(react) == "super_ice_aoe":
						_spread_status_around(enemy["node"].position, "freeze", 130.0, enemy)
						_spread_status_around(enemy["node"].position, "poison", 130.0, enemy)
				var raw_bonus := float(r["bonus_damage"])
				if is_boss and raw_bonus > 0.0:
					raw_bonus = minf(raw_bonus, maxf(0.0, boss_cap_dmg - hit_bonus_used))
				if raw_bonus > 0.5:
					hit_bonus_used += raw_bonus
					var live_idx := enemies.find(enemy)
					if live_idx >= 0:
						_apply_damage_to_enemy(live_idx, raw_bonus, true, "reaction")
					if enemies.find(enemy) < 0:
						return


func _trigger_full_room_status(st_name: String) -> void:
	vfx.spawn_floating_text(hero_pos + Vector2(0, -30), "全屏%s！" % ("冰冻" if st_name == "freeze" else "感电"), Color(0.55, 0.90, 1.0), 20)
	var snapshot := enemies.duplicate()
	for e in snapshot:
		var live_i := enemies.find(e)
		if live_i < 0:
			continue
		if rng.randf() < 0.50:
			var r := CombatMathCls.apply_status_and_reactions(e["statuses"], st_name, 1, bool(e["is_boss"]), float(e["max_hp"]), combat_cfg, affix_flags)
			if bool(r["applied"]):
				UiKit.sound(self, "status_" + str({"burn": "fire", "freeze": "ice"}.get(st_name, st_name)))
				vfx.play_vfx(st_name, e["node"].position, 1.45)
				if float(r["bonus_damage"]) > 0.5:
					_apply_damage_to_enemy(live_i, float(r["bonus_damage"]), false, "reaction")


func _spread_status_around(origin: Vector2, st_name: String, radius: float, source_enemy = null) -> void:
	# §7 P1-2：排除传染源对象防止自刷新死循环，并结算扩散触发的额外伤害
	var targets: Array = []
	for e in enemies:
		if e == source_enemy:
			continue
		if (e["node"].position as Vector2).distance_to(origin) <= radius:
			targets.append(e)
	for e in targets:
		var live_idx := enemies.find(e)
		if live_idx < 0:
			continue
		var r := CombatMathCls.apply_status_and_reactions(e["statuses"], st_name, 1, bool(e["is_boss"]), float(e["max_hp"]), combat_cfg, affix_flags)
		if bool(r["applied"]):
			UiKit.sound(self, "status_" + str({"burn": "fire", "freeze": "ice"}.get(st_name, st_name)))
			vfx.play_vfx(st_name, e["node"].position, 1.1)
			if float(r["bonus_damage"]) > 0.5:
				_apply_damage_to_enemy(live_idx, float(r["bonus_damage"]), false, "reaction")


func _apply_damage_to_enemy(enemy_idx: int, dmg: float, is_crit: bool, source: String) -> void:
	if enemy_idx < 0 or enemy_idx >= enemies.size():
		return
	var enemy: Dictionary = enemies[enemy_idx]
	enemy["hp"] = float(enemy["hp"]) - dmg
	enemy["flash_t"] = 0.12
	if enemy["statuses"].has("poison"):
		enemy["doctor_dmg_acc"] = float(enemy["doctor_dmg_acc"]) + dmg

	var epos: Vector2 = enemy["node"].position
	var col := Color(1.0, 0.85, 0.25) if is_crit else (Color(1.0, 0.52, 0.28) if source == "burn" else Color(1.0, 0.96, 0.90))
	vfx.spawn_floating_text(epos, "%d%s" % [maxi(1, int(round(dmg))), "!" if is_crit else ""], col, 19 if is_crit else 15)
	if source == "attack":
		UiKit.sound(self, "hit_crit" if is_crit else "hit_normal")
		vfx.play_vfx("crit" if is_crit else "hit", epos, 1.4 if is_crit else 1.1)
		if is_crit:
			vfx.trigger_hitstop(0.025)
			vfx.trigger_shake(4.0)

	var ratio := clampf(float(enemy["hp"]) / maxf(1.0, float(enemy["max_hp"])), 0.0, 1.0)
	enemy["hp_rect"].size.x = float(enemy["hp_bar_full_w"]) * ratio

	if float(enemy["hp"]) <= 0.0:
		_on_enemy_killed(enemy_idx, source)


func _on_enemy_killed(enemy_idx: int, kill_source: String) -> void:
	if enemy_idx < 0 or enemy_idx >= enemies.size():
		return
	var enemy: Dictionary = enemies[enemy_idx]
	var epos: Vector2 = enemy["node"].position
	var was_burning: bool = enemy["statuses"].has("burn")
	var is_boss: bool = bool(enemy["is_boss"])

	if is_instance_valid(enemy["node"]):
		enemy["node"].queue_free()
	enemies.remove_at(enemy_idx)
	monsters_killed += 1
	if kill_source == "burn":
		_proc_status("paraquat")
	if _has_affix("mother_in_law") and monsters_killed % maxi(1, int(_params("mother_in_law").kills_per_check)) == 0:
		_proc_status("mother_in_law")
	if not is_boss:
		if _has_affix("quant_financier") and rng.randf() < float(_params("quant_financier").chance_bonus):
			earned_materials += 1
			vfx.spawn_floating_text(epos, "量化 · 材料 +1", UiKit.GOLD, 16)
		if _has_affix("i_choose_you") and rng.randf() < float(_params("i_choose_you").chance):
			_add_pet(epos)
	if _has_affix("bold_werewolf") and monsters_killed % maxi(1, int(_params("bold_werewolf").get("kills", 10))) == 0:
		wolf_charges += 1
		vfx.spawn_floating_text(hero_pos, "悍跳狼就绪！", UiKit.GOLD, 22)

	# 掉落金币与材料
	var gold_drop := roundi(reward_mult * (55 if is_boss else rng.randi_range(8, 15)))
	earned_gold += gold_drop
	if is_boss:
		var boss_materials := maxi(3, roundi(3.0 * reward_mult))
		earned_materials += boss_materials
		UiKit.sound(self, "explosion")
		vfx.play_vfx("explosion", epos, 2.4)
		vfx.trigger_shake(11.0)
		vfx.spawn_floating_text(epos, "Boss 击败！+%d金 +%d材料" % [gold_drop, boss_materials], Color(1.0, 0.88, 0.35), 21)
	else:
		vfx.play_vfx("coin", epos, 1.2)
		if _has_affix("legendary_gaming") and rng.randf() < 0.05:
			earned_materials += 1
			vfx.spawn_floating_text(epos, "贪玩传奇爆材料+1!", Color(0.55, 0.95, 1.0), 16)

	# 艺术家：击杀燃烧中怪物爆炸扩散燃烧
	if was_burning and _has_affix("artist"):
		UiKit.sound(self, "explosion")
		vfx.play_vfx("explosion", epos, 1.6)
		_spread_status_around(epos, "burn", 145.0, enemy)

	# 氢弹：因燃烧 DoT 击杀 -> 全房 20% 血量爆发 + 2 层中毒（Boss 封顶 5%，快照列表防连锁越界）
	if kill_source == "burn" and _has_affix("hydrogen_bomb"):
		UiKit.sound(self, "explosion")
		vfx.play_vfx("explosion", epos, 2.4)
		vfx.trigger_shake(10.0)
		vfx.spawn_floating_text(epos, "氢弹引爆！！", Color(1.0, 0.35, 0.25), 22)
		var boss_cap := float(combat_cfg.get("guardrails", {}).get("boss_percent_hp_damage_cap", 0.05))
		var snapshot := enemies.duplicate()
		for oe in snapshot:
			var live_j := enemies.find(oe)
			if live_j < 0:
				continue
			var pct := minf(0.20, boss_cap) if bool(oe["is_boss"]) else 0.20
			CombatMathCls.apply_status_and_reactions(oe["statuses"], "poison", 2, bool(oe["is_boss"]), float(oe["max_hp"]), combat_cfg, affix_flags)
			_apply_damage_to_enemy(live_j, float(oe["max_hp"]) * pct, true, "reaction")

	# 检查房间清空（仅执行一次，防递归重复生成传送门）
	if enemies.is_empty() and not cleared_coords.has(current_coord):
		_clear_mushrooms()
		progress.previous = room_combat_time
		cleared_coords[current_coord] = true
		_update_door_visuals()
		var rtype := str(dungeon["rooms"][current_coord].get("type", "combat"))
		if rtype == "exit":
			var center := ARENA_ORIGIN + Vector2(GRID_W * TILE_SIZE * 0.5, GRID_H * TILE_SIZE * 0.5)
			_spawn_extraction_portal(center)
			vfx.spawn_floating_text(hero_pos, "地牢通关！前往传送门凯旋！", Color(0.55, 1.0, 0.72), 20)
		else:
			vfx.spawn_floating_text(hero_pos, "房间清空，石门开启！", Color(1.0, 0.90, 0.50), 18)
		_save_room()
		minimap_ctrl.queue_redraw()


func _update_enemies(delta: float) -> void:
	var has_doctor := _has_affix("doctor")
	var has_toxic_master := _has_affix("breaking_bad")
	var has_shock_chain := _has_affix("chain_conduction")

	for current_enemy in enemies.duplicate():
		if run_ended or modal_paused:
			return
		var i := enemies.find(current_enemy)
		if i < 0 or i >= enemies.size():
			continue
		var e: Dictionary = enemies[i]
		var node: Node2D = e["node"]
		var spr: Sprite2D = e["sprite"]

		# 推进异常倒计时与 _immune 倒计时（遵守 Plus Codex §6.2 契约）
		CombatMathCls.tick_statuses(e["statuses"], delta)

		# 燃烧/中毒每秒 DoT
		e["dot_acc"] = float(e["dot_acc"]) + delta
		e.moral = maxf(0.0, float(e.get("moral", 0.0)) - delta)
		e.stun = maxf(0.0, float(e.get("stun", 0.0)) - delta)
		if float(e["dot_acc"]) >= 1.0:
			e["dot_acc"] = float(e["dot_acc"]) - 1.0
			var remaining_pct := float(combat_cfg.guardrails.boss_percent_hp_damage_cap) if bool(e.is_boss) else 1.0
			if e["statuses"].has("burn"):
				var stacks := int(e["statuses"]["burn"].get("stacks", 1))
				var pct := 0.02 * float(stacks)
				if bool(e["is_boss"]):
					pct = minf(pct, float(combat_cfg.get("guardrails", {}).get("boss_percent_hp_damage_cap", 0.05)))
				remaining_pct = maxf(0.0, remaining_pct - pct)
				_apply_damage_to_enemy(i, float(e["max_hp"]) * pct, false, "burn")
				if i >= enemies.size() or enemies[i] != e:
					continue
			if e["statuses"].has("poison"):
				var pct_p := minf(remaining_pct, 0.02)
				if pct_p > 0.0:
					_apply_damage_to_enemy(i, float(e["max_hp"]) * pct_p, false, "poison")
				if i >= enemies.size() or enemies[i] != e:
					continue
			if has_shock_chain and e["statuses"].has("shock"):
				_spread_status_around(node.position, "shock", 110.0, e)
				if not enemies.has(e):
					continue

		# 医生词条：每 5 秒按中毒敌人累计受伤的 10% 回血
		if has_doctor and e["statuses"].has("poison"):
			e["doctor_timer"] = float(e["doctor_timer"]) + delta
			if float(e["doctor_timer"]) >= 5.0:
				e["doctor_timer"] = 0.0
				var heal := float(e["doctor_dmg_acc"]) * 0.10
				e["doctor_dmg_acc"] = 0.0
				if heal >= 1.0:
					hero_hp = minf(hero_max_hp, hero_hp + heal)
					vfx.spawn_floating_text(hero_pos, "+%d 医生回血" % int(round(heal)), Color(0.45, 1.0, 0.58), 15)

		# 受击闪白 + 2帧跳动动画
		if float(e["flash_t"]) > 0.0:
			e["flash_t"] = maxf(0.0, float(e["flash_t"]) - delta)
			spr.modulate = Color(2.0, 2.0, 2.0)
		elif e["statuses"].has("freeze"):
			spr.modulate = Color(0.55, 0.88, 1.2)
		elif e["statuses"].has("burn"):
			spr.modulate = Color(1.25, 0.72, 0.55)
		elif e["statuses"].has("poison"):
			spr.modulate = Color(0.68, 1.20, 0.68)
		else:
			spr.modulate = Color.WHITE

		e["anim_t"] = float(e["anim_t"]) + delta
		var frame_key := str(e["tex_a"]) if int(float(e["anim_t"]) * 3.5) % 2 == 0 else str(e["tex_b"])
		if tex_cache.has(frame_key):
			spr.texture = tex_cache[frame_key]

		var disabled: bool = bool(e["sleeping"]) or e["statuses"].has("freeze") or float(e.stun) > 0.0
		var ring := node.get_node_or_null("Telegraph") as Line2D
		if ring != null:
			ring.visible = not disabled and float(e.attack_cd) <= 0.35
			ring.scale = Vector2.ONE * (1.0 + maxf(0.0, float(e.attack_cd)) * 2.0)
		if disabled:
			continue

		var to_hero := hero_pos - node.position
		var dist := to_hero.length()
		var dir := to_hero.normalized() if dist > 1.0 else Vector2.LEFT
		e["facing"] = dir
		if absf(dir.x) > 0.08:
			spr.flip_h = dir.x > 0.0

		var spd := float(e["speed"])
		if e["statuses"].has("shock"):
			spd *= 0.80

		var kind := str(e["kind"])
		if kind == "melee":
			node.position = _move_with_collision(node.position, dir * spd * delta, float(e["radius"]))
			e["attack_cd"] = float(e["attack_cd"]) - delta
			if dist <= float(e["radius"]) + 18.0 and float(e["attack_cd"]) <= 0.0:
				e["attack_cd"] = 1.0
				_enemy_attack_hero(e, has_toxic_master)
		elif kind == "ranged":
			if dist > 250.0:
				node.position = _move_with_collision(node.position, dir * spd * delta, float(e["radius"]))
			elif dist < 140.0:
				node.position = _move_with_collision(node.position, -dir * spd * 0.7 * delta, float(e["radius"]))
			e["attack_cd"] = float(e["attack_cd"]) - delta
			if float(e["attack_cd"]) <= 0.0:
				var cd := float(e["base_cd"]) * (1.25 if e["statuses"].has("shock") else 1.0)
				e["attack_cd"] = cd
				if CombatMathCls.get_allowed_split_count(0, 1, projectiles.size(), combat_cfg) >= 1:
					var dmg := float(e["atk"]) * (0.8 if (has_toxic_master and e["statuses"].has("poison")) else 1.0)
					_spawn_projectile(false, node.position, dir, 255.0, 0, "proj_enemy", dmg, "", node.get_instance_id())
		elif kind == "boss":
			node.position = _move_with_collision(node.position, dir * spd * delta, float(e["radius"]))
			e["attack_cd"] = float(e["attack_cd"]) - delta
			if dist <= float(e["radius"]) + 20.0:
				_enemy_attack_hero(e, has_toxic_master)
			if float(e["attack_cd"]) <= 0.0:
				e["attack_cd"] = float(e["base_cd"])
				e["boss_phase_idx"] = int(e["boss_phase_idx"]) + 1
				var volley := 8 if int(e["boss_phase_idx"]) % 2 == 0 else 5
				var allowed := CombatMathCls.get_allowed_split_count(0, volley, projectiles.size(), combat_cfg)
				var base_a := dir.angle()
				for k in range(allowed):
					var ang := base_a + (TAU / float(maxi(1, allowed))) * float(k)
					_spawn_projectile(false, node.position, Vector2.from_angle(ang), 235.0, 0, "proj_enemy", float(e["atk"]), "", node.get_instance_id())


func _enemy_attack_hero(e: Dictionary, has_toxic_master: bool) -> void:
	if has_toxic_master and e["statuses"].has("poison") and rng.randf() < 0.50:
		vfx.spawn_floating_text(hero_pos, "毒雾致盲!", Color(0.55, 0.95, 0.55), 14)
		return
	var dmg := float(e["atk"]) * (0.8 if (has_toxic_master and e["statuses"].has("poison")) else 1.0)
	_damage_hero(dmg, false, "怪物命中", int(e.node.get_instance_id()))


func _damage_hero(raw_dmg: float, ignore_invuln: bool, reason: String, attacker: int = 0) -> void:
	if run_ended:
		return
	if not ignore_invuln and (invuln_timer > 0.0 or dash_timer > 0.0):
		return

	if not ignore_invuln:
		var eva := clampf(float(hero_stats.get("evasion", 0.0)), 0.0, 0.90)
		if rng.randf() < eva:
			vfx.spawn_floating_text(hero_pos, "闪避！", Color(0.65, 0.92, 1.0), 16)
			return
		invuln_timer = 0.45
		if _has_affix("revenge"):
			revenge_timer = 3.0
		if _has_affix("boxing_first_step"):
			practice_dr_active = true

	var dr := clampf(float(hero_stats.get("damage_reduction", 0.0)), -1.0, 0.90)
	var taken_mult := float(hero_stats.get("damage_taken_mult", 1.0))
	if player_statuses.has("trauma"):
		taken_mult *= 1.25
	if player_statuses.has("empty_city"):
		taken_mult *= 1.0 + float(_params("empty_city").enemy_attack_pct)
	if not ignore_invuln:
		_received_hit(attacker)
	var final_dmg := raw_dmg if ignore_invuln else maxf(1.0, raw_dmg * (1.0 - dr) * taken_mult)
	hero_hp -= final_dmg
	vfx.spawn_floating_text(hero_pos, "-%d" % maxi(1, int(round(final_dmg))), Color(1.0, 0.30, 0.30), 18)
	vfx.trigger_shake(5.5)

	if hero_hp <= 0.0:
		# 这一世，我发誓夺回属于我的一切！免费重生 1 次
		if not revive_used and _has_affix("second_life"):
			revive_used = true
			revived_bonus_active = true
			_recompute_hero_stats(false)
			hero_max_hp = float(hero_stats.get("max_hp", 100.0))
			hero_hp = hero_max_hp
			invuln_timer = 2.0
			vfx.play_vfx("forge_glow", hero_pos, 2.2)
			vfx.spawn_floating_text(hero_pos, "这一世，夺回属于我的一切！(全属性+100%)", Color(1.0, 0.85, 0.25), 20)
			return
		hero_hp = 0.0
		_end_expedition(false, false)


func _check_doors_and_prompts() -> void:
	prompt_lbl.visible = false
	if enemies.is_empty():
		# 检测走进开启的门切房
		var doors: Array = dungeon["rooms"][current_coord].get("doors", [])
		for d in doors:
			var dpos := _door_world_pos(str(d))
			if hero_pos.distance_to(dpos) <= 44.0:
				var nxt: Vector2i = current_coord + DungeonGenCls.DIRS[str(d)]
				if dungeon["rooms"].has(nxt):
					var opp: String = DungeonGenCls.OPPOSITE[str(d)]
					_enter_room(nxt, opp)
					return

	if chest_available and hero_pos.distance_to(chest_pos) <= 64.0:
		prompt_lbl.text = "[E] 开启战利品宝箱"
		prompt_lbl.visible = true
	elif shrine_available and hero_pos.distance_to(shrine_pos) <= 68.0:
		prompt_lbl.text = "[E] 触碰古祭坛"
		prompt_lbl.visible = true
	elif portal_available and hero_pos.distance_to(portal_pos) <= 72.0:
		prompt_lbl.text = "[E] 步入传送门·满载凯旋"
		prompt_lbl.visible = true


func _try_interact() -> void:
	if run_ended or modal_paused:
		return
	if chest_available and hero_pos.distance_to(chest_pos) <= 76.0:
		var rng_before := rng.state
		var bonus_g := roundi(reward_mult * rng.randi_range(40, 75))
		var bonus_m := roundi(reward_mult * rng.randi_range(2, 4))
		earned_gold += bonus_g
		earned_materials += bonus_m
		claimed_rewards[current_coord] = true
		if not _sync_expedition_progress():
			# §7 P0-2：落盘失败完整回滚领取标记与战利品
			earned_gold -= bonus_g
			earned_materials -= bonus_m
			rng.state = rng_before
			claimed_rewards.erase(current_coord)
			vfx.spawn_floating_text(chest_pos, "存档失败，请重试开箱", Color(1.0, 0.45, 0.45), 16)
			return
		chest_available = false
		if is_instance_valid(chest_node) and tex_cache.has("chest_open"):
			chest_node.texture = tex_cache["chest_open"]
		UiKit.sound(self, "chest_open")
		vfx.play_vfx("chest", chest_pos, 1.5)
		vfx.play_vfx("coin", chest_pos + Vector2(0, -14), 1.3)
		vfx.spawn_floating_text(chest_pos, "宝箱 +%d金币 +%d材料!" % [bonus_g, bonus_m], Color(1.0, 0.90, 0.42), 18)
	elif shrine_available and hero_pos.distance_to(shrine_pos) <= 80.0:
		_reset_joystick()
		shrine_modal.visible = true
		modal_paused = true
	elif portal_available and hero_pos.distance_to(portal_pos) <= 86.0:
		_end_expedition(true, false)


func _claim_shrine(msg: String, gold_cost: int = 0) -> bool:
	claimed_rewards[current_coord] = true
	if not _sync_expedition_progress(gold_cost, "shrine_gamble"):
		claimed_rewards.erase(current_coord)
		vfx.spawn_floating_text(hero_pos, "祭坛提交失败，请重试", Color(1.0, 0.45, 0.45), 16)
		return false
	shrine_available = false
	shrine_modal.visible = false
	modal_paused = false
	if is_instance_valid(shrine_node):
		shrine_node.modulate = Color(0.5, 0.5, 0.55)
	vfx.play_vfx("forge_glow", shrine_pos, 1.5)
	vfx.spawn_floating_text(hero_pos, msg, Color(0.65, 1.0, 0.84), 18)
	return true


func _trigger_dash() -> void:
	if run_ended or modal_paused or dash_cooldown > 0.0:
		return
	dash_dir = hero_facing.normalized()
	UiKit.sound(self, "dash")
	dash_timer = 0.16
	trail_cd = 0.0
	dash_cooldown = 0.85
	vfx.play_vfx("hit", hero_pos, 1.0, Color(0.7, 0.9, 1.0))


func _end_expedition(victory: bool, retreated: bool) -> void:
	if run_ended:
		return
	run_ended = true
	modal_paused = true
	_reset_joystick()

	UiKit.sound(self, "victory" if victory else "defeat")
	var final_gold := earned_gold
	var final_mat := earned_materials

	if _has_affix("investment_banker"):
		final_gold *= 3
		final_mat *= 3
	if _has_affix("bear_market_retailer"):
		final_gold = int(round(float(final_gold) * 0.5))
		final_mat = int(round(float(final_mat) * 0.5))
	if victory and vc_paid_upfront and _has_affix("venture_capitalist"):
		final_gold += 500
	if _has_affix("fundraising"):
		final_mat = final_mat * 5 if victory else 0
	if not victory and not retreated:
		final_gold = int(round(float(final_gold) * 0.4))

	# §7 P0-3：冻结结算参数，结算失败允许原局 run_id 重试，成功前禁止销毁场景返回店铺
	_pending_settlement = {
		"victory": victory,
		"retreated": retreated,
		"reward_gold": final_gold,
		"reward_materials": final_mat,
		"rooms_cleared": cleared_coords.size(),
		"monsters_killed": monsters_killed
	}
	_attempt_commit_settlement()


func _attempt_commit_settlement() -> void:
	var settle_res := InventoryManager.finish_expedition(run_id, _pending_settlement)
	_settlement_succeeded = bool(settle_res.get("ok", false))
	var victory := bool(_pending_settlement.get("victory", false))
	var retreated := bool(_pending_settlement.get("retreated", false))
	var final_gold := int(_pending_settlement.get("reward_gold", 0))
	var final_mat := int(_pending_settlement.get("reward_materials", 0))
	var status_title := "满载凯旋！" if victory else ("安全撤退" if retreated else "力竭倒下")

	if mushroom_failure:
		status_title = "蘑菇超过上限，本局奖励清零"
	if _settlement_succeeded:
		settlement_body.text = (
			"结果：%s\n" +
			"本次使用卡牌：【%s】（已按一次出征寿命消耗）\n" +
			"地牢种子：%d | 探索房间：%d/%d | 击败怪物：%d\n\n" +
			"结算入账金币：+%d 金币（当前余额：%d）\n" +
			"结算入账材料：+%d 材料（当前库存：%d）\n" +
			"原子存档状态：已安全落盘"
		) % [
			status_title, card.display_name if card != null else "",
			map_seed, cleared_coords.size(), dungeon["rooms"].size(), monsters_killed,
			final_gold, EconomyManager.gold, final_mat, EconomyManager.materials
		]
		settlement_action_btn.text = "返回店铺继续锻造"
	else:
		settlement_body.text = (
			"结果：%s（结算落盘暂时失败，原局已保留未丢档）\n" +
			"原因：%s\n" +
			"待入账奖励：+%d 金币 / +%d 材料\n\n请点击下方按钮重试原子结算。"
		) % [status_title, str(settle_res.get("error", "I/O 错误")), final_gold, final_mat]
		settlement_action_btn.text = "重试原子结算"
	settlement_modal.visible = true


func _on_settlement_action_pressed() -> void:
	if _settlement_succeeded:
		return_to_shop_requested.emit()
	else:
		_attempt_commit_settlement()


func _save_room() -> void:
	if _sync_expedition_progress():
		return
	modal_paused = true
	_reset_joystick()
	var retry := Button.new()
	retry.theme = UiKit.make()
	retry.text = "房间存档失败 · 点击重试"
	retry.custom_minimum_size = Vector2(360, 68)
	retry.position = Vector2(460, 320)
	hud_layer.add_child(retry)
	retry.pressed.connect(func() -> void:
		if _sync_expedition_progress():
			retry.queue_free()
			modal_paused = false
	)


func _sync_expedition_progress(gold_cost: int = 0, cost_reason: String = "") -> bool:
	if not InventoryManager.has_active_expedition() or str(InventoryManager.active_expedition.get("run_id", "")) != run_id:
		return false
	var cleared_arr: Array = []
	for c in cleared_coords.keys():
		cleared_arr.append([c.x, c.y])
	var claimed_arr: Array = []
	for c in claimed_rewards.keys():
		claimed_arr.append([c.x, c.y])
	var visited_arr: Array = []
	for c in visited_coords.keys():
		visited_arr.append([c.x, c.y])
	return InventoryManager.commit_expedition_checkpoint({
		"stage3": progress,
		"player_statuses": player_statuses,
		"current_coord": [current_coord.x, current_coord.y],
		"cleared_coords": cleared_arr,
		"claimed_reward_coords": claimed_arr,
		"visited_coords": visited_arr,
		"earned_gold": earned_gold,
		"earned_materials": earned_materials,
		"monsters_killed": monsters_killed,
		"hero_hp": hero_hp,
		"hero_pos": [hero_pos.x, hero_pos.y],
		"combat_rng": str(rng.state),
		"room_rng_start": str(room_rng_start),
		"wolf_time": wolf_time,
		"wolf_charges": wolf_charges,
		"hot_speed": hot_speed,
		"hot_damage": hot_damage,
		"revive_used": revive_used,
		"revived_bonus_active": revived_bonus_active,
		"shrine_atk_bonus": shrine_atk_bonus
	}, gold_cost, cost_reason)


func _recompute_hero_stats(is_moving: bool) -> void:
	var base: Dictionary = combat_cfg.get("player_base", {})
	var ctx := {
		"room_monster_count": enemies.size(),
		"rooms_explored": visited_coords.size(),
		"is_moving": is_moving,
		"vc_paid_upfront": vc_paid_upfront
	}
	hero_stats = CombatMathCls.aggregate_player_stats(base, card_affixes, combat_cfg, battle_penalties, ctx)

	# 叠加当局实时动态词条（始终基于 aggregate_player_stats 的干净基准，绝不滚雪球）
	var dyn_atk_mult := 1.0 + shrine_atk_bonus
	var dyn_aspd_mult := 1.0
	var dyn_dr_add := 0.0
	if ma_stacks > 0:
		dyn_atk_mult += minf(10.0, float(ma_stacks) * 0.05)
	if gaokao_stacks > 0:
		dyn_atk_mult += minf(2.0, float(gaokao_stacks) * 0.05)
		dyn_aspd_mult += minf(2.0, float(gaokao_stacks) * 0.01)
	if revenge_timer > 0.0:
		dyn_atk_mult += 1.0
		dyn_aspd_mult += 1.0
	if practice_dr_active:
		dyn_dr_add += 0.50
	if _has_affix("overtime"):
		dyn_aspd_mult += minf(3.0, room_combat_time * 0.05)
		dyn_dr_add += minf(0.90, room_combat_time * 0.015)
	if revived_bonus_active:
		dyn_atk_mult += 1.0
		dyn_aspd_mult += 1.0
		hero_stats["max_hp"] = float(hero_stats["max_hp"]) * 2.0

	hero_stats["attack"] = float(hero_stats["attack"]) * dyn_atk_mult
	if wolf_time > 0.0:
		var factor := 1.0 + float(_params("bold_werewolf").get("numeric_stat_pct", 2.0))
		for stat in ["max_hp", "move_speed", "attack", "crit_damage"]:
			hero_stats[stat] = float(hero_stats[stat]) * factor
		dyn_aspd_mult *= factor
		hero_stats.crit_rate = 1.0
		hero_stats.lifesteal = float(hero_stats.lifesteal) * factor + 0.30
		hero_stats.evasion = minf(0.9, float(hero_stats.evasion) * factor)
		hero_stats.damage_reduction = (float(hero_stats.damage_reduction) + dyn_dr_add) * factor
		dyn_dr_add = 0.0
	var base_aspd := float(base.get("attack_speed", 1.5))
	var aspd_cap := float(combat_cfg.get("guardrails", {}).get("attack_speed_multiplier_cap", 5.0))
	hero_stats["attack_speed"] = minf(base_aspd * aspd_cap, float(hero_stats["attack_speed"]) * dyn_aspd_mult)
	var dr_cap := float(combat_cfg.get("guardrails", {}).get("damage_reduction_cap", 0.90))
	hero_stats["damage_reduction"] = minf(dr_cap, float(hero_stats["damage_reduction"]) + dyn_dr_add)
	_apply_room_modifiers(base, base_aspd * aspd_cap)


func _refresh_hud() -> void:
	_refresh_status_bar()
	hp_bar.max_value = maxf(1.0, hero_max_hp)
	hp_bar.value = clampf(hero_hp, 0.0, hero_max_hp)
	hp_label.text = "生命：%d / %d  攻:%d  速:%.1f" % [
		int(ceil(hero_hp)), int(round(hero_max_hp)),
		int(round(float(hero_stats.get("attack", 16)))),
		float(hero_stats.get("attack_speed", 1.5))
	]

	var room: Dictionary = dungeon["rooms"].get(current_coord, {})
	var rtype := str(room.get("type", "combat"))
	var rtype_cn: String = str({"start": "起点", "combat": "战斗房", "reward": "宝箱房", "event": "祭坛房", "exit": "Boss 终点"}.get(rtype, rtype))
	room_info_lbl.text = "种子:%d | %s (%d,%d) | 剩怪:%d" % [map_seed, rtype_cn, current_coord.x, current_coord.y, enemies.size()]
	loot_lbl.text = "本局战利品：+%d 金币  +%d 材料" % [earned_gold, earned_materials]

	if wolf_time > 0.0:
		loot_lbl.text += "  狼人 %.1fs" % wolf_time
	if not mushrooms.is_empty():
		loot_lbl.text += "  蘑菇 ×%d" % mushrooms.size()
	var names: Array[String] = []
	for a in card_affixes:
		names.append(str(a.get("name", "")))
	affix_bar_lbl.text = "当前卡牌【%s】词条：%s" % [card.display_name if card != null else "", " · ".join(names)]

	# Boss 血条显示
	var boss_found := false
	for e in enemies:
		if bool(e["is_boss"]):
			boss_found = true
			boss_bar_wrap.visible = true
			boss_label.text = "%s — %d / %d" % ["水晶巨像 Boss" if theme_id == "mine" else "森林鹿王 Boss", maxi(0, int(ceil(float(e["hp"])))), int(round(float(e["max_hp"])))]
			boss_bar.max_value = float(e["max_hp"])
			boss_bar.value = maxf(0.0, float(e["hp"]))
			break
	if not boss_found:
		boss_bar_wrap.visible = false


func _draw_minimap() -> void:
	if dungeon.is_empty():
		return
	var rooms: Dictionary = dungeon.get("rooms", {})
	var center := Vector2(70.0, 70.0)
	var step := 22.0
	for coord in rooms.keys():
		var r: Dictionary = rooms[coord]
		var p := center + Vector2((coord.x - current_coord.x) * step, (coord.y - current_coord.y) * step)
		for d in r.get("doors", []):
			var np := p + Vector2(DungeonGenCls.DIRS[str(d)].x * step * 0.5, DungeonGenCls.DIRS[str(d)].y * step * 0.5)
			minimap_ctrl.draw_line(p, np, Color(0.55, 0.45, 0.35), 2.0)

	for coord in rooms.keys():
		var r: Dictionary = rooms[coord]
		var p := center + Vector2((coord.x - current_coord.x) * step, (coord.y - current_coord.y) * step)
		var col := Color(0.35, 0.32, 0.34)
		var t := str(r.get("type", "combat"))
		if coord == current_coord:
			col = Color(1.0, 0.88, 0.35)
		elif t == "exit":
			col = Color(0.95, 0.30, 0.28)
		elif t == "reward":
			col = Color(0.45, 0.90, 0.55)
		elif t == "event":
			col = Color(0.45, 0.80, 1.0)
		elif cleared_coords.has(coord):
			col = Color(0.60, 0.52, 0.40)
		minimap_ctrl.draw_rect(Rect2(p - Vector2(6, 6), Vector2(12, 12)), col, true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_reset_joystick()


func _reset_joystick() -> void:
	joy_touch_index = -1
	joy_vector = Vector2.ZERO
	if is_instance_valid(joy_knob):
		joy_knob.position = joy_base_pos - Vector2(20, 20)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not run_ended and (not modal_paused or pause_view != null):
		get_viewport().set_input_as_handled()
		_toggle_pause()
		return
	if run_ended or modal_paused:
		return
	if event.is_action_pressed("interact") and not event.is_echo():
		_try_interact()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
		_trigger_dash()
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch and mobile_controls_root != null and mobile_controls_root.visible:
		if event.pressed and event.position.distance_to(joy_base_pos) <= joy_radius * 1.8 and joy_touch_index == -1:
			joy_touch_index = event.index
			_update_joystick(event.position)
		elif not event.pressed and event.index == joy_touch_index:
			_reset_joystick()
	elif event is InputEventScreenDrag and event.index == joy_touch_index:
		_update_joystick(event.position)


func _update_joystick(screen_pos: Vector2) -> void:
	var diff := screen_pos - joy_base_pos
	if diff.length() > joy_radius:
		diff = diff.normalized() * joy_radius
	joy_vector = diff / joy_radius
	joy_knob.position = joy_base_pos + diff - Vector2(20, 20)


func _find_nearest_enemy(origin: Vector2, max_range: float) -> Dictionary:
	var best: Dictionary = {}
	var best_d := max_range
	for e in enemies:
		var d := origin.distance_to(e["node"].position)
		if d < best_d:
			best_d = d
			best = e
	return best


func _has_affix(aid: String) -> bool:
	return affix_ids.has(aid)


func _has_any_burn() -> bool:
	return _has_affix("ignite") or _has_affix("forest_arson") or _has_affix("artist")


func _has_any_poison() -> bool:
	return _has_affix("envenom") or _has_affix("plague_doctor") or _has_affix("breaking_bad")


func _has_any_freeze() -> bool:
	return _has_affix("ice_ice_ice") or _has_affix("steam") or _has_affix("toxic_ice")


func _has_any_shock() -> bool:
	# §7 P1-2：仅触发感电的词条主动掷感电，电火花属于反应强化词条不单独施加感电
	return _has_affix("electric_shock")


func _reaction_cn(key: String) -> String:
	match key:
		"steam": return "水蒸气爆发!"
		"super_ice_aoe": return "我超，冰！"
		"electric_spark": return "电火花引爆!"
		_: return key


func _proc_status(id: String) -> bool:
	if not _has_affix(id):
		return false
	var cfg := _params(id)
	if rng.randf() >= float(cfg.chance):
		return false
	var key := str(cfg.status)
	player_statuses[key] = maxf(float(player_statuses.get(key, 0.0)), float(cfg.get("duration_sec", 5.0)))
	return true


func _tick_player_statuses(delta: float) -> void:
	if player_statuses.has("atrophy"):
		progress.dot = float(progress.dot) + minf(delta, float(player_statuses.atrophy))
		while float(progress.dot) >= 0.99999 and not run_ended:
			progress.dot = maxf(0.0, float(progress.dot) - 1.0)
			_damage_hero(hero_max_hp * 0.05, true, "萎缩")
	for key in player_statuses.keys():
		player_statuses[key] = float(player_statuses[key]) - delta
		if float(player_statuses[key]) <= 0.00001:
			player_statuses.erase(key)
			if key == "atrophy":
				progress.dot = 0.0
	if _has_affix("wei_di"):
		progress.wei = float(progress.wei) + delta
		var interval := float(_params("wei_di").interval_sec)
		if float(progress.wei) >= interval:
			progress.wei = float(progress.wei) - interval
			_proc_status("wei_di")


func _received_hit(attacker: int) -> void:
	progress.hits = int(progress.hits) + 1
	_proc_status("salt_in_the_wound")
	if _has_affix("buzz_cut") and int(progress.hits) % maxi(1, int(_params("buzz_cut").hits_received_per_check)) == 0:
		_proc_status("buzz_cut")
	if _has_affix("moral_victory") and attacker != 0:
		vfx.spawn_floating_text(hero_pos - Vector2(0, 48), "赢！", Color.GOLD, 36)
		UiKit.sound(self, "victory")
		for enemy in enemies:
			if int(enemy.node.get_instance_id()) == attacker:
				enemy.moral = float(_params("moral_victory").duration_sec)
				break


func _roll_element() -> String:
	if not _has_affix("watermelon_ambush"):
		return ""
	var elements: Array = _params("watermelon_ambush").statuses
	return str(elements[rng.randi_range(0, elements.size() - 1)])


func _attack_effects(dir: Vector2, scale_factor: float, element: String, melee: bool) -> void:
	if _has_affix("autumn") and int(progress.autumn) < int(_params("autumn").max_triggers_per_expedition) and _proc_status("autumn"):
		progress.autumn = int(progress.autumn) + 1
	_proc_status("mentor")
	_proc_status("student_council_officer")
	progress.shots = int(progress.shots) + 1
	if _has_affix("kung_fu") and int(progress.shots) % 3 == 0:
		if melee or CombatMathCls.get_allowed_split_count(0, 2, projectiles.size(), combat_cfg) >= 2:
			_spawn_projectile(true, hero_pos, dir, 540.0, 0, "proj_qigong", scale_factor * 1.35, element)


func _cycle_bonus() -> float:
	if not _has_affix("kondratiev_cycle"):
		return 0.0
	var cfg := _params("kondratiev_cycle")
	var index := floori(maxi(0, visited_coords.size() - 1) / maxf(1.0, float(cfg.rooms_per_step)))
	return float(cfg["values"][index % cfg["values"].size()])


func _easy_bonus() -> float:
	if not _has_affix("easy_class") or float(progress.previous) < 0.0:
		return 0.0
	return float(_params("easy_class").max_value) * clampf((30.0 - float(progress.previous)) / 25.0, 0.0, 1.0)


func _apply_room_modifiers(base: Dictionary, speed_cap: float) -> void:
	var stat := str(progress.stat)
	if ROOM_STATS.has(stat):
		hero_stats[stat] = float(hero_stats[stat]) * float(progress.factor)
	hero_stats.attack = float(hero_stats.attack) * (1.0 + _cycle_bonus()) * (1.0 + _easy_bonus())
	if player_statuses.has("empty_city"):
		hero_stats.attack = float(hero_stats.attack) * (1.0 + float(_params("empty_city").player_attack_pct))
	hero_stats.attack_speed = minf(speed_cap, float(hero_stats.attack_speed))
	if player_statuses.has("suppression"):
		for key: String in ["attack", "attack_speed"]:
			var value := float(hero_stats[key])
			hero_stats[key] = value - maxf(0.0, value - float(base.get(key, value))) * 0.5


func _internet_text() -> String:
	return "网瘾 %s%s" % [str(ROOM_STATS.get(progress.stat, "")), "+100%" if float(progress.factor) > 1.0 else "-50%"]


func _refresh_status_bar() -> void:
	if status_bar == null:
		return
	var tags: Dictionary = {}
	var names := {"atrophy": "萎缩", "suppression": "压制", "trauma": "创伤", "empty_city": "空城"}
	for key in player_statuses:
		tags["%s %ds" % [str(names.get(key, "异常")), ceili(float(player_statuses[key]))]] = false
	if wolf_time > 0:
		tags["狼人 %ds" % ceili(wolf_time)] = true
	if ma_stacks > 0:
		tags["并购 +%d%%" % (ma_stacks * 5)] = true
	if progress.stat != "":
		tags[_internet_text()] = float(progress.factor) > 1.0
	var cycle := _cycle_bonus()
	if cycle != 0.0:
		tags["康波上行 +100%" if cycle > 0 else "康波下行 -50%"] = cycle > 0
	if _easy_bonus() > 0:
		tags["水课 +%d%%" % roundi(_easy_bonus() * 100)] = true
	var signature := str(tags)
	if status_key == signature:
		return
	status_key = signature
	for child in status_bar.get_children():
		child.queue_free()
	for caption in tags:
		status_bar.add_child(UiKit.make_pill(str(caption), UiKit.WOOD, Color("#83ffc0") if bool(tags[caption]) else Color("#ff8669")))


func _add_pet(pos: Vector2) -> void:
	if pets.size() >= clampi(int(_params("i_choose_you").get("max_tamed", 2)), 1, 2):
		var oldest: Sprite2D = pets.pop_front()
		oldest.queue_free()
	var pet := Sprite2D.new()
	pet.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pet.texture = UiKit.texture("res://assets/sprites/ally_slime.png")
	if pet.texture == null:
		pet.texture = tex_cache.get("slime_0")
		pet.self_modulate = Color(1.6, 1.35, 0.45)
	if pet.texture != null:
		pet.scale = Vector2.ONE * 34.0 / maxf(1.0, pet.texture.get_height())
	pet.position = pos
	UiKit.shadow(pet, 14.0 / pet.scale.x, 14.0 / pet.scale.x)
	entity_layer.add_child(pet)
	pets.append(pet)
	progress.pets = pets.size()


func _update_pets(delta: float) -> void:
	for i in range(pets.size()):
		var pet: Sprite2D = pets[i]
		var target := _find_nearest_enemy(pet.position, 600.0)
		var goal := hero_pos + Vector2(64 * i - 32, 42)
		if not target.is_empty():
			var pos: Vector2 = target.node.position
			goal = pos + pos.direction_to(hero_pos) * 110.0
			var cd := float(pet.get_meta("cooldown", 0.0)) - delta
			if cd <= 0.0:
				_spawn_projectile(true, pet.position, pet.position.direction_to(pos), 425.0, 0, "proj_player", 0.65)
				cd = 0.85
			pet.set_meta("cooldown", cd)
		pet.flip_h = goal.x > pet.position.x
		pet.position = pet.position.move_toward(goal, delta * 240.0)


func _track_movement(distance: float, delta: float) -> void:
	if dash_timer > 0.0:
		trail_cd -= delta
		if trail_cd <= 0.0:
			trail_cd += 0.04
			var ghost := hero_sprite.duplicate() as Sprite2D
			ghost.position = hero_node.position
			ghost.modulate = Color(0.48, 0.85, 1.0, 0.55)
			entity_layer.add_child(ghost)
			var fade := ghost.create_tween()
			fade.tween_property(ghost, "modulate:a", 0.0, 0.22)
			fade.tween_callback(ghost.queue_free)
	if enemies.is_empty() or bandits >= 3 or not _has_affix("cao_bandit"):
		return
	bandit_distance += distance
	while bandit_distance >= 48.0 and bandits < 3:
		bandit_distance -= 48.0
		if rng.randf() >= float(_params("cao_bandit").chance):
			continue
		for attempt in range(12):
			var offset := Vector2.from_angle(rng.randf() * TAU) * 125.0
			var candidate := _move_with_collision(hero_pos, offset, 22.0)
			if candidate.distance_to(hero_pos) < 95.0 or _point_in_obstacle(candidate, 22.0) or not _find_nearest_enemy(candidate, 48).is_empty():
				continue
			_spawn_enemy("melee", candidate, 1.5 if _has_affix("legendary_gaming") else 1.0, false)
			bandits += 1
			vfx.spawn_floating_text(candidate, "前面那个有胡子的就是曹贼！", UiKit.GOLD, 16)
			break


func _toggle_pause() -> void:
	_reset_joystick()
	if pause_view != null:
		pause_view.queue_free()
		pause_view = null
		modal_paused = false
		return
	modal_paused = true
	pause_view = ColorRect.new()
	pause_view.theme = UiKit.make()
	pause_view.color = Color("#110b09cc")
	hud_layer.add_child(pause_view)
	pause_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	pause_view.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	column.custom_minimum_size.x = 380
	column.add_child(UiKit.make_pill("战斗暂停", UiKit.WOOD, UiKit.GOLD))
	var resume := Button.new()
	resume.text = "继续战斗 [ESC]"
	resume.pressed.connect(_toggle_pause)
	column.add_child(resume)
	column.add_child(UiKit.mute_button(self))
	var inspect := Button.new()
	inspect.text = "查看词条"
	column.add_child(inspect)
	var details := RichTextLabel.new()
	details.custom_minimum_size = Vector2(480, 270)
	for affix: Dictionary in card_affixes:
		details.text += "%s · %s\n\n" % [str(affix.get("name", "")), str(affix.get("description", ""))]
	details.hide()
	column.add_child(details)
	inspect.pressed.connect(func() -> void: details.visible = not details.visible)
	var retreat := Button.new()
	retreat.theme_type_variation = "DangerButton"
	retreat.text = "撤退结算"
	retreat.pressed.connect(func() -> void:
		_toggle_pause()
		_end_expedition(false, true)
	)
	column.add_child(retreat)
