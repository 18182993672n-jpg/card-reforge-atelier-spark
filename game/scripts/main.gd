extends Node
## 主入口控制器：串联店铺场景、制卡器弹窗、仓库货架面板、地牢出征场景与 S10 调试浮层

const UiKit := preload("res://scripts/ui/ui_theme.gd")
const Title := preload("res://scripts/ui/title_screen.gd")
var cover_layer: CanvasLayer
var cover: Title
var picker: ColorRect

const ShopSceneScript := preload("res://scripts/shop/shop_scene.gd")
const ForgePanelScript := preload("res://scripts/forge/forge_panel.gd")
const DungeonSceneScript := preload("res://scripts/combat/dungeon_scene.gd")

var shop_scene: ShopSceneScript
var dungeon_scene: DungeonSceneScript = null
var hud_layer: CanvasLayer
var top_bar: PanelContainer
var gold_lbl: Label
var mat_lbl: Label
var inv_lbl: Label
var mod_lbl: Label
var toast_lbl: Label
var toast_timer: float = 0.0

var forge_panel: ForgePanelScript
var warehouse_panel: PanelContainer
var warehouse_list: VBoxContainer
var debug_panel: PanelContainer
var inject_input: LineEdit
var seed_input: LineEdit
var extra_panel: Control
var guide: PanelContainer
var guide_text: Label
var guide_step := 0
const GUIDE_PATH := "user://stage3_guide.cfg"
const PRICE_TIERS := [80, 100, 130, 160, 200]


func _ready() -> void:
	cover_layer = CanvasLayer.new()
	cover_layer.layer = 20
	add_child(cover_layer)
	cover = Title.new()
	cover.has_save = SaveManager.load_game()
	cover.continue_requested.connect(_begin.bind(false))
	cover.new_game_requested.connect(_begin.bind(true))
	cover_layer.add_child(cover)


func _begin(fresh: bool) -> void:
	if shop_scene != null:
		return
	if fresh:
		var prior := SaveManager.build_save_payload()
		EconomyManager.reset_to_defaults()
		InventoryManager.reset_all()
		ShopManager.reset_all()
		CardForgeSystem.deserialize({})
		if not SaveManager.save_game():
			EconomyManager.deserialize(prior.economy)
			InventoryManager.deserialize(prior.inventory)
			ShopManager.deserialize(prior.shop)
			CardForgeSystem.deserialize(prior.forge)
			cover.notice.text = "新档保存失败，原进度已保留"
			return
	_build_world_and_ui()
	var fade := create_tween()
	fade.tween_property(cover, "modulate:a", 0.0, 0.32)
	fade.tween_callback(cover_layer.queue_free)
	UiKit.sound(self, "shop", true)
	_connect_signals()
	_refresh_hud()
	# 若上次出征中途退出/崩溃，自动恢复活动地牢局（不重复扣惩罚、防刷卡）
	if InventoryManager.has_active_expedition():
		_enter_active_dungeon()
		EventBus.emit_toast("检测到未完成的出征记录，已自动恢复原地图与卡牌锁！", "info")


func _build_world_and_ui() -> void:
	shop_scene = ShopSceneScript.new()
	shop_scene.name = "ShopScene"
	add_child(shop_scene)

	hud_layer = CanvasLayer.new()
	hud_layer.name = "HUD"
	add_child(hud_layer)

	# 顶部 HUD 栏
	top_bar = PanelContainer.new()
	var top_theme := UiKit.make()
	top_theme.default_font_size = 14
	for st_name: String in ["normal", "hover", "pressed", "disabled"]:
		var btn_sb := top_theme.get_stylebox(st_name, "Button") as StyleBoxFlat
		if btn_sb != null:
			var compact := btn_sb.duplicate() as StyleBoxFlat
			compact.content_margin_left = 7
			compact.content_margin_right = 7
			compact.content_margin_top = 4
			compact.content_margin_bottom = 4
			top_theme.set_stylebox(st_name, "Button", compact)
	top_bar.theme = top_theme
	top_bar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	top_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top_bar.custom_minimum_size = Vector2(0, 62)
	var top_style := StyleBoxFlat.new()
	top_style.bg_color = Color(0.11, 0.08, 0.08, 0.96)
	top_style.border_color = Color(0.62, 0.45, 0.26)
	top_style.border_width_bottom = 2
	top_style.set_content_margin_all(6)
	top_bar.add_theme_stylebox_override("panel", top_style)
	hud_layer.add_child(top_bar)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 6)
	top_bar.add_child(hbox)

	var title := Label.new()
	title.text = "重铸小店"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(0.98, 0.87, 0.62))
	hbox.add_child(title)

	var coin := TextureRect.new()
	coin.texture = UiKit.icon("gold")
	coin.custom_minimum_size = Vector2(22, 22)
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hbox.add_child(coin)
	gold_lbl = Label.new()
	gold_lbl.add_theme_font_size_override("font_size", 16)
	gold_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	hbox.add_child(gold_lbl)

	var crystal := TextureRect.new()
	crystal.texture = UiKit.icon("material")
	crystal.custom_minimum_size = Vector2(22, 22)
	crystal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	crystal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hbox.add_child(crystal)
	mat_lbl = Label.new()
	mat_lbl.add_theme_font_size_override("font_size", 16)
	mat_lbl.add_theme_color_override("font_color", Color(0.75, 0.90, 1.0))
	hbox.add_child(mat_lbl)

	inv_lbl = Label.new()
	inv_lbl.add_theme_font_size_override("font_size", 14)
	inv_lbl.clip_text = true
	inv_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(inv_lbl)

	mod_lbl = Label.new()
	mod_lbl.add_theme_font_size_override("font_size", 13)
	mod_lbl.add_theme_color_override("font_color", Color(1.0, 0.60, 0.60))
	hbox.add_child(mod_lbl)

	var btn_forge := Button.new()
	btn_forge.text = "制卡台"
	btn_forge.pressed.connect(_open_forge)
	hbox.add_child(btn_forge)

	var btn_wh := Button.new()
	btn_wh.text = "仓库/货架"
	btn_wh.pressed.connect(_open_warehouse)
	hbox.add_child(btn_wh)

	var btn_go := Button.new()
	btn_go.text = "出征冒险"
	btn_go.pressed.connect(_on_start_expedition_requested)
	hbox.add_child(btn_go)

	var btn_cust := Button.new()
	btn_cust.text = "招揽顾客"
	btn_cust.pressed.connect(func(): DebugTools.force_spawn_customer())
	hbox.add_child(btn_cust)

	var btn_dbg := Button.new()
	btn_dbg.text = "S10[F1]"
	btn_dbg.pressed.connect(_toggle_debug)
	hbox.add_child(btn_dbg)
	hbox.add_child(UiKit.mute_button(self))
	for key: String in ["codex", "ledger"]:
		var shortcut := Button.new()
		shortcut.text = "图鉴" if key == "codex" else "账本"
		shortcut.icon = UiKit.icon("book" if key == "codex" else key)
		shortcut.add_theme_constant_override("icon_max_width", 20)
		shortcut.pressed.connect(_open_extra.bind(key))
		hbox.add_child(shortcut)
	_build_guide()

	forge_panel = ForgePanelScript.new()
	forge_panel.visible = false
	forge_panel.closed.connect(_close_all_modals)
	hud_layer.add_child(forge_panel)

	_build_warehouse_panel()
	_build_debug_panel()
	_build_picker()

	toast_lbl = Label.new()
	toast_lbl.position = Vector2(310, 668)
	toast_lbl.size = Vector2(660, 38)
	toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var tst := StyleBoxFlat.new()
	tst.bg_color = Color(0.10, 0.08, 0.08, 0.94)
	tst.border_color = Color(0.92, 0.74, 0.36)
	tst.set_border_width_all(1)
	tst.set_corner_radius_all(6)
	toast_lbl.add_theme_stylebox_override("normal", tst)
	toast_lbl.visible = false
	hud_layer.add_child(toast_lbl)


func _build_warehouse_panel() -> void:
	warehouse_panel = PanelContainer.new()
	warehouse_panel.theme = UiKit.make()
	warehouse_panel.visible = false
	warehouse_panel.position = Vector2(180, 96)
	warehouse_panel.custom_minimum_size = Vector2(920, 540)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.13, 0.09, 0.08, 0.97)
	st.border_color = Color(0.76, 0.56, 0.30)
	st.set_border_width_all(2)
	st.set_corner_radius_all(8)
	st.set_content_margin_all(16)
	warehouse_panel.add_theme_stylebox_override("panel", st)
	hud_layer.add_child(warehouse_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	warehouse_panel.add_child(vbox)

	var header := HBoxContainer.new()
	var title := Label.new()
	title.text = "仓库与货架管理（上架售卖 / 装备出征 / 废卡回收）"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(0.98, 0.87, 0.62))
	header.add_child(title)
	var close_btn := Button.new()
	close_btn.text = "关闭 [ESC]"
	close_btn.pressed.connect(_close_all_modals)
	header.add_child(close_btn)
	vbox.add_child(header)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	warehouse_list = VBoxContainer.new()
	warehouse_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	warehouse_list.add_theme_constant_override("separation", 8)
	scroll.add_child(warehouse_list)


func _build_debug_panel() -> void:
	debug_panel = PanelContainer.new()
	debug_panel.theme = UiKit.make()
	debug_panel.visible = false
	debug_panel.position = Vector2(900, 74)
	debug_panel.custom_minimum_size = Vector2(360, 355)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.08, 0.10, 0.14, 0.96)
	st.border_color = Color(0.40, 0.76, 0.98)
	st.set_border_width_all(2)
	st.set_corner_radius_all(6)
	st.set_content_margin_all(12)
	debug_panel.add_theme_stylebox_override("panel", st)
	hud_layer.add_child(debug_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	debug_panel.add_child(vbox)

	var t := Label.new()
	t.text = "S10 策划调试台 (F1)"
	t.add_theme_font_size_override("font_size", 16)
	t.add_theme_color_override("font_color", Color(0.55, 0.86, 1.0))
	vbox.add_child(t)

	var row1 := HBoxContainer.new()
	var b_gold := Button.new()
	b_gold.text = "+500 金币"
	b_gold.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_gold.pressed.connect(func(): DebugTools.grant_gold(500))
	var b_mat := Button.new()
	b_mat.text = "+20 材料"
	b_mat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_mat.pressed.connect(func(): DebugTools.grant_materials(20))
	row1.add_child(b_gold)
	row1.add_child(b_mat)
	vbox.add_child(row1)

	var row2 := HBoxContainer.new()
	inject_input = LineEdit.new()
	inject_input.placeholder_text = "词条ID (如 tech_bro / capybara)"
	inject_input.text = "tech_bro"
	inject_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var b_inj := Button.new()
	b_inj.text = "注入槽1"
	b_inj.pressed.connect(func():
		var res := DebugTools.inject_affix_into_draft(0, inject_input.text.strip_edges())
		EventBus.emit_toast("注入结果: %s" % str(res.get("ok", false)), "info")
	)
	row2.add_child(inject_input)
	row2.add_child(b_inj)
	vbox.add_child(row2)

	var row_seed := HBoxContainer.new()
	seed_input = LineEdit.new()
	seed_input.placeholder_text = "地牢固定种子 (留空随机)"
	seed_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var b_seed := Button.new()
	b_seed.text = "锁定种子"
	b_seed.pressed.connect(func():
		var txt := seed_input.text.strip_edges()
		if txt.is_valid_int():
			DebugTools.set_fixed_seed(txt.to_int())
			EventBus.emit_toast("地牢种子已锁定: %d" % txt.to_int(), "info")
		else:
			DebugTools.fixed_map_seed = -1
			EventBus.emit_toast("已恢复随机地牢种子", "info")
	)
	row_seed.add_child(seed_input)
	row_seed.add_child(b_seed)
	vbox.add_child(row_seed)

	var b_mode := Button.new()
	b_mode.text = "切换重铸模式（覆盖 / 预览确认）"
	b_mode.pressed.connect(func():
		var rules: Dictionary = GameData.cards_config.get("forge_rules", {})
		var cur := str(rules.get("reforge_mode", "overwrite"))
		rules["reforge_mode"] = "preview_confirm" if cur == "overwrite" else "overwrite"
		EventBus.emit_toast("当前重铸模式切换为: %s" % rules["reforge_mode"], "info")
	)
	vbox.add_child(b_mode)

	var b_save := Button.new()
	b_save.text = "立即原子存档"
	b_save.pressed.connect(func():
		var ok := SaveManager.save_game()
		EventBus.emit_toast("存档%s" % ("成功" if ok else "失败"), "success" if ok else "error")
	)
	vbox.add_child(b_save)

	var b_reset := Button.new()
	b_reset.text = "清空存档并重置开局"
	b_reset.pressed.connect(func():
		if dungeon_scene != null:
			_exit_dungeon_to_shop()
		SaveManager.delete_save()
		EconomyManager.reset_to_defaults()
		InventoryManager.reset_all()
		ShopManager.reset_all()
		CardForgeSystem.active_draft = null
		EventBus.draft_changed.emit({})
		_refresh_hud()
		EventBus.emit_toast("已重置为全新存档", "info")
	)
	vbox.add_child(b_reset)


func _connect_signals() -> void:
	shop_scene.open_forge_requested.connect(_open_forge)
	shop_scene.open_warehouse_requested.connect(_open_warehouse)
	shop_scene.open_expedition_preview_requested.connect(_on_start_expedition_requested)
	EventBus.economy_changed.connect(func(_g, _m, _r): _refresh_hud())
	EventBus.card_created.connect(func(_c, _s): _refresh_hud(); _refresh_warehouse_list())
	EventBus.card_updated.connect(func(_c): _refresh_hud(); _refresh_warehouse_list())
	EventBus.shop_modifier_added.connect(func(_m): _refresh_hud())
	EventBus.toast_requested.connect(_show_toast)


func _process(delta: float) -> void:
	if toast_timer > 0.0:
		toast_timer -= delta
		if toast_timer <= 0.0:
			toast_lbl.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if shop_scene == null or dungeon_scene != null:
		return
	if picker.visible:
		if event.is_action_pressed("ui_cancel"):
			_close_all_modals()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("toggle_debug"):
		_toggle_debug()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		if dungeon_scene == null and (forge_panel.visible or warehouse_panel.visible or extra_panel != null or debug_panel.visible):
			_close_all_modals()
			get_viewport().set_input_as_handled()


func _open_forge() -> void:
	if dungeon_scene != null:
		return
	_close_all_modals()
	warehouse_panel.visible = false
	forge_panel.visible = true
	forge_panel.refresh()
	shop_scene.set_modal_blocked(true)


func _open_warehouse() -> void:
	if dungeon_scene != null:
		return
	_close_all_modals()
	forge_panel.visible = false
	warehouse_panel.visible = true
	_refresh_warehouse_list()
	shop_scene.set_modal_blocked(true)


func _close_all_modals() -> void:
	picker.hide()
	if extra_panel != null:
		extra_panel.hide()
		extra_panel.queue_free()
		extra_panel = null
	debug_panel.hide()
	forge_panel.visible = false
	warehouse_panel.visible = false
	shop_scene.set_modal_blocked(false)


func _toggle_debug() -> void:
	var opening := not debug_panel.visible
	_close_all_modals()
	debug_panel.visible = opening
	shop_scene.set_modal_blocked(opening)


func _on_start_expedition_requested() -> void:
	if dungeon_scene != null:
		return
	if InventoryManager.has_active_expedition():
		_enter_active_dungeon()
		return
	var eq := InventoryManager.get_primary_equipped_card()
	if eq == null:
		EventBus.emit_toast("请先在【仓库/货架】装备 1 张成卡再通过传送门出征！", "info")
		_open_warehouse()
		return

	_close_all_modals()
	debug_panel.hide()
	shop_scene.set_modal_blocked(true)
	get_viewport().gui_release_focus()
	picker.show()
	UiKit.sound(self, "ui_open")


func _build_picker() -> void:
	picker = ColorRect.new()
	picker.color = Color(0.05, 0.03, 0.02, 0.76)
	picker.theme = UiKit.make()
	hud_layer.add_child(picker)
	picker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picker.hide()
	var center := CenterContainer.new()
	picker.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var options := VBoxContainer.new()
	options.add_theme_constant_override("separation", 12)
	panel.add_child(options)
	var heading := Label.new()
	heading.text = "选择出征地点 · 结算后消耗装备卡"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	options.add_child(heading)
	for id in ["forest", "mine"]:
		var button := Button.new()
		var config := DungeonSceneScript.theme_rules(id)
		button.text = "迷雾森林 [1.0×]" if id == "forest" else "水晶矿洞 [难度%.1f× / 收益%.2f×]" % [config.difficulty, config.reward]
		button.custom_minimum_size = Vector2(410, 56)
		button.pressed.connect(_start_theme.bind(id))
		options.add_child(button)
	var cancel := Button.new()
	cancel.text = "取消"
	cancel.pressed.connect(_close_all_modals)
	options.add_child(cancel)


func _start_theme(theme_id: String) -> void:
	if dungeon_scene != null or not picker.visible:
		return
	var map_seed := DebugTools.fixed_map_seed if DebugTools.fixed_map_seed >= 0 else int(Time.get_ticks_usec() % 899999 + 100000)
	var start_res := InventoryManager.start_expedition(map_seed, theme_id)
	if not bool(start_res.get("ok", false)):
		EventBus.emit_toast(str(start_res.get("error", "出征启动失败")), "error")
		return
	_enter_active_dungeon()


func _enter_active_dungeon() -> void:
	_close_all_modals()
	shop_scene.visible = false
	shop_scene.set_process_unhandled_input(false)
	debug_panel.hide()
	UiKit.sound(self, "dungeon", true)
	shop_scene.set_process(false)
	shop_scene.set_physics_process(false)
	top_bar.visible = false
	guide.hide()

	dungeon_scene = DungeonSceneScript.new()
	dungeon_scene.name = "DungeonScene"
	dungeon_scene.setup_from_active_expedition()
	dungeon_scene.return_to_shop_requested.connect(_exit_dungeon_to_shop)
	add_child(dungeon_scene)


func _exit_dungeon_to_shop() -> void:
	if dungeon_scene != null:
		dungeon_scene.queue_free()
		dungeon_scene = null
	shop_scene.visible = true
	shop_scene.set_process_unhandled_input(true)
	UiKit.sound(self, "shop", true)
	shop_scene.set_process(true)
	shop_scene.set_physics_process(true)
	shop_scene.set_modal_blocked(false)
	top_bar.visible = true
	_refresh_hud()
	_refresh_warehouse_list()


func _refresh_hud() -> void:
	gold_lbl.text = "金币：%d" % EconomyManager.gold
	mat_lbl.text = "材料：%d" % EconomyManager.materials
	var wh_cnt := InventoryManager.get_cards_by_state(CardInstance.STATE_IN_WAREHOUSE).size()
	var list_cnt := InventoryManager.get_cards_by_state(CardInstance.STATE_LISTED).size()
	var eq_cnt := InventoryManager.equipped_card_ids.size()
	inv_lbl.text = "库存 %d · 在售 %d · 装备 %d · 成交 %d" % [wh_cnt, list_cnt, eq_cnt, int(ShopManager.stats.get("total_sales", 0))]
	var mult := ShopManager.get_customer_spawn_rate_multiplier()
	mod_lbl.text = ("客流 %.0f%%" % ((mult - 1.0) * 100.0)) if absf(mult - 1.0) > 0.01 else ""
	if dungeon_scene == null:
		_refresh_guide.call_deferred()


func _refresh_warehouse_list() -> void:
	if warehouse_list == null:
		return
	for c in warehouse_list.get_children():
		c.queue_free()

	var all_cards: Array[CardInstance] = []
	all_cards.append_array(InventoryManager.get_cards_by_state(CardInstance.STATE_EQUIPPED))
	all_cards.append_array(InventoryManager.get_cards_by_state(CardInstance.STATE_LISTED))
	all_cards.append_array(InventoryManager.get_cards_by_state(CardInstance.STATE_IN_WAREHOUSE))

	all_cards.append_array(InventoryManager.get_cards_by_state(CardInstance.STATE_MASTER_PLATE))
	if all_cards.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "仓库暂无可用成卡，请先去左侧【制卡台】锻造卡牌！"
		warehouse_list.add_child(empty_lbl)
		return

	var rules := InventoryManager.plate_rules()
	var last_group := ""
	for card in all_cards:
		var group := "母版 · 复刻卡仅限出征" if card.state == CardInstance.STATE_MASTER_PLATE else "卡牌 · 装备与货架"
		if group != last_group:
			var header := Label.new()
			header.text = group
			header.add_theme_color_override("font_color", UiKit.GOLD)
			warehouse_list.add_child(header)
			last_group = group
		var row := PanelContainer.new()
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.18, 0.13, 0.11)
		st.border_color = Color(0.55, 0.42, 0.26)
		st.set_border_width_all(1)
		st.set_content_margin_all(10)
		row.add_theme_stylebox_override("panel", st)

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 10)
		row.add_child(hbox)

		var affix_names: Array[String] = []
		for aid in card.get_affix_ids():
			var a := GameData.get_affix(aid)
			affix_names.append(str(a.get("name", aid)))

		var info := Label.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.text = "[%s] %s | 估值 %d 金币%s\n词条：%s" % [
			str({"equipped": "装备中", "listed": "在售", "master_plate": "母版"}.get(card.state, "库存")),
			card.display_name,
			card.estimated_value,
			(" | 标价 %d (货架%d)" % [card.listed_price, card.shelf_index + 1]) if card.state == CardInstance.STATE_LISTED else "",
			"、".join(affix_names) if not affix_names.is_empty() else "无"
		]
		hbox.add_child(info)

		var cid := card.card_id
		if card.state == CardInstance.STATE_MASTER_PLATE:
			var copy := Button.new()
			copy.icon = UiKit.icon("plate")
			copy.text = "母版复刻(%d材料 | 剩%d/%d)" % [rules.replica_material_cost, card.replica_remaining, rules.max_copies]
			copy.disabled = not rules.enabled or card.replica_remaining <= 0
			copy.pressed.connect(_plate_action.bind(cid, true))
			hbox.add_child(copy)
		elif card.state == CardInstance.STATE_IN_WAREHOUSE:
			var b_list := Button.new()
			var prices := VBoxContainer.new()
			prices.visible = card.source != "replica"
			hbox.add_child(prices)
			var tier := OptionButton.new()
			for title: String in ["80% 促销", "100% 估值", "130% 溢价", "160% 暴利", "200% 坑土豪"]:
				tier.add_item(title)
			tier.select(1)
			prices.add_child(tier)
			var estimate := InventoryManager.calculate_card_value(card)
			tier.item_selected.connect(_price_hint.bind(b_list, estimate))
			_price_hint(1, b_list, estimate)
			b_list.pressed.connect(func():
				var chosen_price := _price(estimate, tier.selected)
				var r := ShopManager.list_card_on_shelf(cid, -1, chosen_price)
				EventBus.emit_toast("上架成功！" if bool(r.get("ok", false)) else str(r.get("error", "")), "success" if bool(r.get("ok", false)) else "error")
			)
			var b_eq := Button.new()
			b_eq.text = "装备出征"
			b_eq.pressed.connect(func():
				if InventoryManager.equip_card(cid):
					EventBus.emit_toast("已装备出征卡！点击顶部【出征冒险】或走向传送门出发！", "success")
			)
			var b_rec := Button.new()
			b_rec.text = "回收"
			b_rec.pressed.connect(func():
				var refund := InventoryManager.recycle_card(cid)
				if refund >= 0:
					EventBus.emit_toast("熔炉回收获得 +%d 金币" % refund, "info")
			)
			prices.add_child(b_list)
			hbox.add_child(b_eq)
			hbox.add_child(b_rec)
			b_rec.visible = card.source != "replica"
			b_list.visible = card.source != "replica"
			if rules.enabled and card.source != "replica":
				var craft := Button.new()
				craft.text = "铸造母版(%d材料)" % rules.craft_material_cost
				craft.pressed.connect(_plate_action.bind(cid, false))
				hbox.add_child(craft)
		elif card.state == CardInstance.STATE_LISTED:
			var shelf_idx := card.shelf_index
			var b_del := Button.new()
			b_del.text = "下架回库"
			b_del.pressed.connect(func():
				if ShopManager.delist_shelf(shelf_idx):
					EventBus.emit_toast("已下架回仓库", "info")
			)
			hbox.add_child(b_del)
		elif card.state == CardInstance.STATE_EQUIPPED:
			var b_go2 := Button.new()
			b_go2.text = "立刻出征!"
			b_go2.pressed.connect(_on_start_expedition_requested)
			var b_un := Button.new()
			b_un.text = "卸下"
			b_un.pressed.connect(func():
				if InventoryManager.unequip_card(cid):
					EventBus.emit_toast("已卸下回仓库", "info")
			)
			hbox.add_child(b_go2)
			hbox.add_child(b_un)

		warehouse_list.add_child(row)


func _plate_action(cid: String, copying: bool) -> void:
	var result := InventoryManager.produce_replica_from_plate(cid) if copying else InventoryManager.craft_master_plate(cid)
	if result.ok:
		_refresh_guide.call_deferred()
		UiKit.sound(self, "forge_jackpot")
		EventBus.emit_toast("复刻卡已入库" if copying else "母版铸造成功", "success")
	else:
		EventBus.emit_toast(str(result.error), "error")


func _price(estimate: int, index: int) -> int:
	return maxi(1, roundi(estimate * float(PRICE_TIERS[index]) / 100.0))


func _price_hint(index: int, button: Button, estimate: int) -> void:
	var hints := ["很易成交", "正常", "较挑客", "较难成交", "极难成交"]
	button.text = "上架 %d 金 · %s" % [_price(estimate, index), hints[index]]
	button.add_theme_font_size_override("font_size", 14)


func _open_extra(key: String) -> void:
	if dungeon_scene != null:
		return
	var path := "res://scripts/ui/%s_panel.gd" % key
	var panel_script: Script = load(path) as Script if ResourceLoader.exists(path) else null
	if panel_script == null or not panel_script.can_instantiate():
		EventBus.emit_toast("该面板暂未安装", "info")
		return
	_close_all_modals()
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.04, 0.025, 0.02, 0.64)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.add_child(center)
	var panel: PanelContainer = panel_script.new() as PanelContainer
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	panel.theme = UiKit.make()
	panel.connect("closed", _close_all_modals)
	center.add_child(panel)
	hud_layer.add_child(backdrop)
	panel.call("refresh")
	extra_panel = backdrop
	UiKit.sound(self, "ui_open")
	shop_scene.set_modal_blocked(true)


func _build_guide() -> void:
	var config := ConfigFile.new()
	if config.load(GUIDE_PATH) == OK:
		guide_step = clampi(int(config.get_value("guide", "step", 0)), 0, 4)
	guide = PanelContainer.new()
	guide.theme = UiKit.make()
	guide.position = Vector2(324, 68)
	guide.add_theme_stylebox_override("panel", UiKit.box(Color("#201310da"), UiKit.GOLD, 5))
	hud_layer.add_child(guide)
	var row := HBoxContainer.new()
	guide.add_child(row)
	guide_text = Label.new()
	row.add_child(guide_text)
	var hide_btn := Button.new()
	hide_btn.text = "× 隐藏引导"
	hide_btn.pressed.connect(_advance_guide.bind(4))
	row.add_child(hide_btn)
	guide.hide()


func _advance_guide(step: int) -> void:
	guide_step = step
	var config := ConfigFile.new()
	config.set_value("guide", "step", step)
	if config.save(GUIDE_PATH) != OK:
		EventBus.emit_toast("引导进度保存失败", "error")
	guide_text.modulate = Color("#76ff9c")
	guide_text.create_tween().tween_property(guide_text, "modulate", Color.WHITE, 1.2)
	if step == 4:
		guide.hide()


func _refresh_guide() -> void:
	if dungeon_scene != null or guide_step >= 4:
		return
	var step := guide_step
	if InventoryManager.get_active_playable_card_count() > 0:
		step = maxi(step, 1)
	if not InventoryManager.equipped_card_ids.is_empty() or not InventoryManager.get_cards_by_state(CardInstance.STATE_LISTED).is_empty() or int(ShopManager.stats.get("total_sales", 0)) > 0:
		step = maxi(step, 2)
	if not InventoryManager.settled_run_ids.is_empty():
		step = 3
	if not InventoryManager.get_cards_by_state(CardInstance.STATE_MASTER_PLATE).is_empty():
		step = 4
	if step > guide_step:
		_advance_guide(step)
	if step < 4:
		var tips := ["点击制卡台或走近按 E，完成第一张卡", "在仓库上架卖给顾客，或装备卡牌出征", "装备卡牌后点击出征冒险，探索地牢获取材料", "在仓库用 %d 材料铸造母版，尝试复刻" % int(InventoryManager.plate_rules().craft_material_cost)]
		guide_text.text = "  新手指引  %d/4   ·   %s   " % [step + 1, tips[step]]
		guide.show()


func _show_toast(message: String, severity: String) -> void:
	toast_lbl.add_theme_color_override("font_color", Color("#ff8062") if severity == "error" else Color("#fff0cd"))
	toast_lbl.text = message
	toast_lbl.visible = true
	toast_timer = 3.2
