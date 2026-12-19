class_name TitleScreen
extends Control

signal continue_requested
signal new_game_requested

const UiKit := preload("res://scripts/ui/ui_theme.gd")
var has_save: bool = false
var elapsed: float = 0.0
var notice: Label
var veil := TextureRect.new()


func _ready() -> void:
	theme = UiKit.make()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var cover := TextureRect.new()
	cover.texture = UiKit.texture("res://assets/ui/title_cover.png")
	cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cover.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	cover.texture_filter = Control.TEXTURE_FILTER_LINEAR
	add_child(cover)
	cover.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var shade := GradientTexture2D.new()
	shade.gradient = Gradient.new()
	shade.gradient.offsets = PackedFloat32Array([0.0, 0.32, 0.58, 1.0])
	shade.gradient.colors = PackedColorArray([Color("#190e0bc0"), Color.TRANSPARENT, Color.TRANSPARENT, Color("#100808ee")])
	shade.fill_from = Vector2.ZERO
	shade.fill_to = Vector2.DOWN
	veil.texture = shade
	add_child(veil)
	veil.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	veil.draw.connect(_draw_sparks)

	var plaque := PanelContainer.new()
	add_child(plaque)
	plaque.set_anchors_preset(PRESET_CENTER_TOP)
	plaque.offset_left = -290
	plaque.offset_right = 290
	plaque.offset_top = 36
	plaque.offset_bottom = 152
	var titles := VBoxContainer.new()
	plaque.add_child(titles)
	for line: String in ["卡牌词条重铸大师", "锻造词条   ✦   经营小店   ✦   探索地牢"]:
		var label := Label.new()
		label.text = line
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 46 if titles.get_child_count() == 0 else 18)
		label.add_theme_color_override("font_color", Color("#ffda85"))
		titles.add_child(label)

	var menu := VBoxContainer.new()
	add_child(menu)
	menu.set_anchors_preset(PRESET_CENTER_BOTTOM)
	menu.offset_left = -185
	menu.offset_right = 185
	menu.offset_top = -240
	menu.offset_bottom = -24
	menu.add_theme_constant_override("separation", 8)
	notice = Label.new()
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.text = "%d 金币   ·   %d 张可用卡牌" % [EconomyManager.gold, InventoryManager.get_active_playable_card_count()] if has_save else "从第一张白卡开始"
	menu.add_child(notice)
	var resume := Button.new()
	resume.text = "继续经营"
	resume.disabled = not has_save
	if has_save:
		resume.add_theme_stylebox_override("normal", UiKit.box(Color("#86501e"), Color("#ffe391")))
	resume.custom_minimum_size.y = 54
	resume.pressed.connect(func() -> void: continue_requested.emit())
	menu.add_child(resume)
	var fresh := Button.new()
	fresh.text = "全新开局"
	menu.add_child(fresh)
	var confirm := ConfirmationDialog.new()
	confirm.dialog_text = "全新开局将覆盖当前进度，确定继续？"
	add_child(confirm)
	confirm.confirmed.connect(func() -> void: new_game_requested.emit())
	fresh.pressed.connect(func() -> void:
		if has_save:
			confirm.popup_centered()
		else:
			new_game_requested.emit()
	)
	menu.add_child(UiKit.mute_button(self))
	for child in menu.get_children():
		if child is Button:
			child.button_down.connect(func() -> void: UiKit.sound(self, "ui_click"))
	confirm.get_ok_button().button_down.connect(func() -> void: UiKit.sound(self, "ui_click"))
	var badge := UiKit.make_pill("TapTap 试玩版 · Stage 3", UiKit.WOOD, UiKit.PAPER)
	add_child(badge)
	badge.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT, PRESET_MODE_MINSIZE, 18)
	UiKit.sound(self, "title", true)
	set_process(DisplayServer.get_name() != "headless")


func _process(delta: float) -> void:
	elapsed += delta
	veil.queue_redraw()


func _draw_sparks() -> void:
	for i in range(54):
		var t := fposmod(elapsed * (0.06 + 0.012 * (i % 5)) + i * 0.618, 1.0)
		var pos := Vector2(fposmod(i * 173.0, maxf(size.x, 1.0)) + sin(t * 7.0 + i) * 24.0, size.y * (1.0 - t))
		veil.draw_rect(Rect2(pos.round(), Vector2.ONE * (2 + i % 3)), Color(1.0, 0.72, 0.28, sin(t * PI) * 0.85))
