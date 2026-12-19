class_name CodexPanel
extends PanelContainer

signal closed

const UiKit = preload("res://scripts/ui/ui_theme.gd")
const MUTED: Color = Color("#c0aa94")
const GREEN: Color = Color("#b6df95")
const RED: Color = Color("#eda69a")
const PURPLE: Color = Color("#e0c1e8")

var _affixes: Array = []
var _polarity_filter: String = ""
var _implemented_only: bool = false
var _stats: Label
var _search: LineEdit
var _scroll: ScrollContainer
var _grid: GridContainer
var _empty: Label
var _flavor_font: FontVariation


func _ready() -> void:
	custom_minimum_size = Vector2(1040, 590)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_theme_stylebox_override("panel", UiKit.box(UiKit.WOOD.darkened(0.22), UiKit.GOLD, 0))

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 16)
	add_child(margin)

	var body: VBoxContainer = VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	margin.add_child(body)

	_flavor_font = FontVariation.new()
	_flavor_font.base_font = get_theme_font("font", "Label")
	_flavor_font.variation_transform = Transform2D(
		Vector2.RIGHT, Vector2(-0.20, 1.0), Vector2.ZERO
	)

	_build_title(body)
	_build_quick_reference(body)
	_build_filters(body)
	_build_results(body)
	refresh()

	if not (get_parent() is Container):
		set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)


func refresh() -> void:
	if _grid == null:
		return
	_affixes = GameData.get_all_affixes(false)
	_rebuild_grid()


func _build_title(body: VBoxContainer) -> void:
	var bar: HBoxContainer = HBoxContainer.new()
	bar.add_theme_constant_override("separation", 10)
	body.add_child(bar)

	var icon: TextureRect = TextureRect.new()
	icon.custom_minimum_size = Vector2(32, 32)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.texture = UiKit.icon("book")
	bar.add_child(icon)

	var title: Label = _label("词条图鉴 & 元素反应速查", 25, UiKit.GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(title)

	_stats = _label("", 15, MUTED)
	bar.add_child(_stats)

	var close_button: Button = _button("关闭")
	close_button.pressed.connect(_on_close_pressed)
	bar.add_child(close_button)


func _build_quick_reference(body: VBoxContainer) -> void:
	var frame: PanelContainer = PanelContainer.new()
	frame.add_theme_stylebox_override(
		"panel", UiKit.box(UiKit.WOOD.darkened(0.12), UiKit.GOLD.darkened(0.44), 9)
	)
	body.add_child(frame)

	var columns: HBoxContainer = HBoxContainer.new()
	columns.add_theme_constant_override("separation", 20)
	frame.add_child(columns)

	var reactions: VBoxContainer = _reference_column(columns, "三大元素反应")
	reactions.add_child(_label("燃烧 + 冰冻 = 水蒸气（额外扣 5% 最大血量）", 15))
	reactions.add_child(_label("中毒 + 冰冻 = 我超冰（范围冰冻 + 扩散中毒）", 15))
	reactions.add_child(_label("燃烧 + 感电 = 电火花（引爆 20% 伤害 + 5 秒免疫）", 15))

	var ailments: VBoxContainer = _reference_column(columns, "三大玩家负面异常")
	ailments.add_child(_label("萎缩（持续 5 秒，每秒生命上限 -5%）", 15))
	ailments.add_child(_label("压制（持续 5 秒，攻击和攻速正向加成减半）", 15))
	ailments.add_child(_label("创伤（持续 5 秒，受到的伤害 +25%）", 15))


func _reference_column(columns: HBoxContainer, heading: String) -> VBoxContainer:
	var column: VBoxContainer = VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 3)
	columns.add_child(column)
	column.add_child(_label(heading, 17, UiKit.GOLD))
	return column


func _build_filters(body: VBoxContainer) -> void:
	var filters: HBoxContainer = HBoxContainer.new()
	filters.add_theme_constant_override("separation", 7)
	body.add_child(filters)

	var group: ButtonGroup = ButtonGroup.new()
	group.allow_unpress = false
	var labels: Array[String] = ["全部", "正向", "负面", "混沌"]
	for index in range(labels.size()):
		var text: String = labels[index]
		var key: String = "" if index == 0 else text
		var button: Button = _button(text)
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = key == _polarity_filter
		button.pressed.connect(_set_polarity.bind(key))
		filters.add_child(button)

	var implemented_button: Button = _button("仅看已实装")
	implemented_button.toggle_mode = true
	implemented_button.button_pressed = _implemented_only
	implemented_button.toggled.connect(_set_implemented_only)
	filters.add_child(implemented_button)

	_search = LineEdit.new()
	_search.placeholder_text = "搜索名称、描述、梗文案或 ID"
	_search.clear_button_enabled = true
	_search.custom_minimum_size = Vector2(230, 36)
	_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search.add_theme_stylebox_override(
		"normal", UiKit.box(UiKit.WOOD.darkened(0.36), UiKit.GOLD.darkened(0.46), 8)
	)
	_search.add_theme_color_override("font_color", UiKit.PAPER)
	_search.add_theme_color_override("font_placeholder_color", MUTED)
	_search.text_changed.connect(_on_search_changed)
	filters.add_child(_search)


func _build_results(body: VBoxContainer) -> void:
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_scroll)

	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 8)
	_scroll.add_child(_grid)

	_empty = _label("没有符合条件的词条。可以调整筛选或换个关键词。", 16, MUTED)
	_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_empty.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_empty.hide()
	body.add_child(_empty)


func _rebuild_grid() -> void:
	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()

	var query: String = _search.text.strip_edges().to_lower()
	var shown: int = 0
	var implemented_count: int = 0
	for index in range(_affixes.size()):
		var item: Dictionary = _affixes[index]
		var implemented: bool = bool(item.get("implemented", false))
		if implemented:
			implemented_count += 1
		if _implemented_only and not implemented:
			continue

		var polarity: String = str(item.get("polarity", ""))
		var polarity_label: String = UiKit.polarity_cn(polarity)
		var group: String = _polarity_group(polarity, polarity_label)
		if not _polarity_filter.is_empty() and group != _polarity_filter:
			continue

		var affix_id: String = str(item.get("id", ""))
		var affix_name: String = str(item.get("name", affix_id))
		var description: String = str(item.get("description", ""))
		var flavor: String = str(item.get("flavor_text", ""))
		if not query.is_empty() and not (
			affix_name.to_lower().contains(query)
			or description.to_lower().contains(query)
			or flavor.to_lower().contains(query)
			or affix_id.to_lower().contains(query)
		):
			continue

		_grid.add_child(_make_affix_card(
			item, affix_name, description, flavor, polarity_label, group, implemented
		))
		shown += 1

	_stats.text = "显示 %d / %d 条 · 已实装 %d 条" % [shown, _affixes.size(), implemented_count]
	_scroll.visible = shown > 0
	_empty.visible = shown == 0


func _make_affix_card(
	item: Dictionary,
	affix_name: String,
	description: String,
	flavor: String,
	polarity_label: String,
	group: String,
	implemented: bool
) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override(
		"panel", UiKit.box(UiKit.WOOD.darkened(0.07), UiKit.GOLD.darkened(0.53), 9)
	)

	var content: VBoxContainer = VBoxContainer.new()
	content.add_theme_constant_override("separation", 5)
	card.add_child(content)

	var heading: HBoxContainer = HBoxContainer.new()
	heading.add_theme_constant_override("separation", 8)
	content.add_child(heading)

	var title: Label = _label(affix_name, 19)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(title)

	var score: String = str(item.get("value_score", 0))
	heading.add_child(_label("估值 %s" % score, 14, UiKit.GOLD))

	var badges: HBoxContainer = HBoxContainer.new()
	badges.add_theme_constant_override("separation", 6)
	content.add_child(badges)

	var polarity_fill: Color = Color("#493834")
	var polarity_text: Color = MUTED
	match group:
		"正向":
			polarity_fill = Color("#334936")
			polarity_text = GREEN
		"负面":
			polarity_fill = Color("#542e32")
			polarity_text = RED
		"混沌":
			polarity_fill = Color("#483451")
			polarity_text = PURPLE
	badges.add_child(UiKit.make_pill(polarity_label, polarity_fill, polarity_text))

	var category: String = str(item.get("category", ""))
	badges.add_child(UiKit.make_pill(
		UiKit.category_cn(category), Color("#514032"), UiKit.PAPER
	))
	if implemented:
		badges.add_child(UiKit.make_pill("已实装", Color("#304632"), GREEN))
	else:
		badges.add_child(UiKit.make_pill("规划中", Color("#493d36"), MUTED))

	var description_label: Label = _label(description, 16)
	description_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(description_label)

	if not flavor.strip_edges().is_empty():
		var flavor_label: Label = _label(flavor, 14, MUTED)
		flavor_label.add_theme_font_override("font", _flavor_font)
		flavor_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		content.add_child(flavor_label)

	return card


func _polarity_group(polarity: String, translated: String) -> String:
	match translated:
		"正向", "正面":
			return "正向"
		"负面", "负向":
			return "负面"
		"混沌":
			return "混沌"
	match polarity:
		"positive":
			return "正向"
		"negative":
			return "负面"
		"chaos", "chaotic":
			return "混沌"
	return ""


func _set_polarity(key: String) -> void:
	if key != _polarity_filter:
		_polarity_filter = key
		_on_search_changed(_search.text)


func _set_implemented_only(enabled: bool) -> void:
	_implemented_only = enabled
	_on_search_changed(_search.text)


func _on_search_changed(_text: String) -> void:
	_rebuild_grid()
	_scroll.scroll_vertical = 0


func _on_close_pressed() -> void:
	UiKit.sound(self, "ui_click")
	closed.emit()


func _label(text: String, font_size: int, tint: Color = UiKit.PAPER) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	return label


func _button(text: String) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(68, 36)
	button.add_theme_font_size_override("font_size", 15)
	button.add_theme_color_override("font_color", UiKit.PAPER)
	button.add_theme_color_override("font_pressed_color", UiKit.PAPER)
	button.add_theme_stylebox_override(
		"normal", UiKit.box(UiKit.WOOD.darkened(0.10), UiKit.GOLD.darkened(0.44), 6)
	)
	button.add_theme_stylebox_override(
		"hover", UiKit.box(UiKit.WOOD.lightened(0.08), UiKit.GOLD.darkened(0.12), 6)
	)
	button.add_theme_stylebox_override(
		"pressed", UiKit.box(Color("#694629"), UiKit.GOLD, 6)
	)
	return button
