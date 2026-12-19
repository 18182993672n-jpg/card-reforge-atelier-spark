class_name LedgerPanel
extends PanelContainer

signal closed

const UiKit = preload("res://scripts/ui/ui_theme.gd")
const MUTED: Color = Color("#c0aa94")
const GREEN: Color = Color("#b6df95")
const RED: Color = Color("#f0a198")
const SALES_LIMIT: int = 30
const LEDGER_LIMIT: int = 12

const VISIT_REASONS: Dictionary = {
	"no_cards": "店内没有在售卡牌",
	"no_listings": "店内没有在售卡牌",
	"empty_shop": "店内没有在售卡牌",
	"out_of_stock": "店内没有在售卡牌",
	"no_match": "没有找到符合偏好的卡牌",
	"no_suitable_card": "没有找到合适的卡牌",
	"too_expensive": "卡牌价格超出预算",
	"over_budget": "卡牌价格超出预算",
	"price_too_high": "卡牌价格超出预期",
	"unaffordable": "卡牌价格超出预算",
	"not_interested": "顾客未看中在售卡牌",
	"declined": "顾客放弃购买",
}

const ECONOMY_REASONS: Dictionary = {
	"buy_blank": "购买空白卡",
	"buy_blank_card": "购买空白卡",
	"blank_purchase": "购买空白卡",
	"blank_card_purchase": "购买空白卡",
	"purchase_blank_card": "购买空白卡",
	"roll": "抽取词条",
	"roll_affix": "抽取词条",
	"affix_roll": "抽取词条",
	"reforge": "重铸词条",
	"reforge_slot": "重铸词条",
	"reforge_affix": "重铸词条",
	"reroll_affix": "重铸词条",
	"dangerous_reforge": "危险重铸",
	"affix_blind_date": "词条【相亲】开销",
	"vc_finance_upfront": "词条【风险投资】启动金",
	"magnet": "词条【吸铁石】消耗金币",
	"lock_affix": "锁定词条",
	"unlock_affix": "解锁词条",
	"finalize_card": "制成卡牌",
	"master_plate": "制作母版",
	"craft_master_plate": "铸造母版",
	"master_plate_craft": "铸造母版",
	"create_master_plate": "制作母版",
	"replica": "制作复刻卡",
	"produce_replica": "母版复刻",
	"master_plate_replica": "母版复刻",
	"replicate_card": "制作复刻卡",
	"shop_sale": "店铺售卡",
	"card_sale": "店铺售卡",
	"card_sold": "店铺售卡",
	"card_recycle": "熔炉回收卡牌",
	"customer_purchase": "顾客购买卡牌",
	"customer_buy": "顾客购买卡牌",
	"expedition_reward": "出征奖励",
	"expedition_settlement": "出征结算",
	"dungeon_reward": "地牢奖励",
	"dungeon_settlement": "地牢结算",
	"boss_reward": "首领奖励",
	"shrine_reward": "神龛奖励",
	"shrine_cost": "神龛消耗",
	"refund": "退还支出",
	"rollback": "交易回滚",
	"debug_grant": "调试台发放",
	"init": "初始资金",
	"starting_gold": "初始金币",
	"starting_materials": "初始材料",
}

var _revenue_value: Label
var _visitor_value: Label
var _sales_value: Label
var _traffic_value: Label
var _balance_value: Label
var _sales_rows: VBoxContainer
var _ledger_rows: VBoxContainer


func _ready() -> void:
	custom_minimum_size = Vector2(900, 540)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_theme_stylebox_override("panel", UiKit.box(UiKit.WOOD.darkened(0.22), UiKit.GOLD, 0))

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 16)
	add_child(margin)

	var body: VBoxContainer = VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	margin.add_child(body)

	_build_title(body)
	_build_kpis(body)

	var sections: HBoxContainer = HBoxContainer.new()
	sections.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sections.add_theme_constant_override("separation", 12)
	body.add_child(sections)
	_sales_rows = _add_section(sections, "近期顾客交易记录（最近 30 条，倒序）", 1.12)
	_ledger_rows = _add_section(sections, "近期经济流水（最近 12 条，倒序）", 1.0)

	refresh()
	if not (get_parent() is Container):
		set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)


func refresh() -> void:
	if _sales_rows == null or _ledger_rows == null:
		return

	var stats: Dictionary = ShopManager.stats
	var revenue: int = int(stats.get("total_revenue", 0))
	var visitors: int = int(stats.get("total_visitors", 0))
	var sales: int = int(stats.get("total_sales", 0))
	var conversion: float = 0.0
	if visitors > 0:
		conversion = 100.0 * float(sales) / float(visitors)

	_revenue_value.text = "%d 金币" % revenue
	_visitor_value.text = "%d 人" % visitors
	_sales_value.text = "%d 单 · %.1f%%" % [sales, conversion]
	_traffic_value.text = "%.2fx" % ShopManager.get_customer_spawn_rate_multiplier()
	_balance_value.text = "余额 · %d 金币 / %d 材料" % [
		EconomyManager.gold, EconomyManager.materials
	]

	_refresh_sales()
	_refresh_ledger()


func _build_title(body: VBoxContainer) -> void:
	var bar: HBoxContainer = HBoxContainer.new()
	bar.add_theme_constant_override("separation", 10)
	body.add_child(bar)

	var icon: TextureRect = TextureRect.new()
	icon.custom_minimum_size = Vector2(32, 32)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.texture = UiKit.icon("ledger")
	bar.add_child(icon)

	var title: Label = _label("店铺营业账本与经济流水", 25, UiKit.GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(title)

	var close_button: Button = Button.new()
	close_button.text = "关闭"
	close_button.custom_minimum_size = Vector2(68, 36)
	close_button.add_theme_font_size_override("font_size", 15)
	close_button.add_theme_color_override("font_color", UiKit.PAPER)
	close_button.add_theme_stylebox_override(
		"normal", UiKit.box(UiKit.WOOD.darkened(0.10), UiKit.GOLD.darkened(0.44), 6)
	)
	close_button.add_theme_stylebox_override(
		"hover", UiKit.box(UiKit.WOOD.lightened(0.08), UiKit.GOLD.darkened(0.12), 6)
	)
	close_button.add_theme_stylebox_override(
		"pressed", UiKit.box(Color("#694629"), UiKit.GOLD, 6)
	)
	close_button.pressed.connect(_on_close_pressed)
	bar.add_child(close_button)


func _build_kpis(body: VBoxContainer) -> void:
	var bar: HBoxContainer = HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	body.add_child(bar)

	_balance_value = _label("", 13, MUTED)
	_balance_value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_revenue_value = _add_kpi(bar, "累计营业额")
	_visitor_value = _add_kpi(bar, "总来客数")
	_sales_value = _add_kpi(bar, "成交单数 / 转化率")
	_traffic_value = _add_kpi(bar, "当前客流倍率", _balance_value)


func _add_kpi(parent: HBoxContainer, title: String, detail: Label = null) -> Label:
	var panel: PanelContainer = PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override(
		"panel", UiKit.box(UiKit.WOOD.lightened(0.04), UiKit.GOLD.darkened(0.36), 9)
	)
	parent.add_child(panel)

	var content: VBoxContainer = VBoxContainer.new()
	content.add_theme_constant_override("separation", 3)
	panel.add_child(content)

	content.add_child(_label(title, 14, MUTED))
	var value: Label = _label("", 22, UiKit.GOLD)
	value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(value)
	if detail != null:
		content.add_child(detail)
	return value


func _add_section(parent: HBoxContainer, heading: String, weight: float) -> VBoxContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = weight
	panel.add_theme_stylebox_override(
		"panel", UiKit.box(UiKit.WOOD.darkened(0.12), UiKit.GOLD.darkened(0.48), 10)
	)
	parent.add_child(panel)

	var content: VBoxContainer = VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	panel.add_child(content)
	var title: Label = _label(heading, 16, UiKit.GOLD)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(title)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(scroll)

	var rows: VBoxContainer = VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 6)
	scroll.add_child(rows)
	return rows


func _refresh_sales() -> void:
	_clear_rows(_sales_rows)
	var entries: Array[Dictionary] = ShopManager.sales_log
	if entries.is_empty():
		_sales_rows.add_child(_wrapped_label("还没有顾客交易记录。来客离店后，记录会显示在这里。", 15, MUTED))
		return

	var count: int = mini(entries.size(), SALES_LIMIT)
	for offset in range(count):
		var entry: Dictionary = entries[entries.size() - 1 - offset]
		var bought: bool = bool(entry.get("bought", false))
		var customer: String = str(entry.get("customer_name", "顾客"))
		var row: VBoxContainer = _add_record(_sales_rows, bought)
		if bought:
			var card_name: String = str(entry.get("card_name", "卡牌"))
			var price: int = int(entry.get("price", 0))
			_add_record_heading(row, customer, UiKit.GOLD, "+%d 金币" % price, UiKit.GOLD)
			row.add_child(_wrapped_label("买走「%s」" % card_name, 14, UiKit.PAPER))
		else:
			var reason: String = str(entry.get("reason", ""))
			row.add_child(_wrapped_label(customer, 16, MUTED))
			row.add_child(_wrapped_label(_reason_text(reason, VISIT_REASONS, "未购买离店"), 14, MUTED))


func _refresh_ledger() -> void:
	_clear_rows(_ledger_rows)
	var entries: Array[Dictionary] = EconomyManager.ledger
	if entries.is_empty():
		_ledger_rows.add_child(_wrapped_label("暂无经济流水。金币或材料变动后，会在这里记账。", 15, MUTED))
		return

	var count: int = mini(entries.size(), LEDGER_LIMIT)
	for offset in range(count):
		var entry: Dictionary = entries[entries.size() - 1 - offset]
		var currency: String = str(entry.get("currency", ""))
		var delta: int = int(entry.get("delta", 0))
		var gold_after: int = int(entry.get("balance_gold", 0))
		var materials_after: int = int(entry.get("balance_materials", 0))
		var reason: String = str(entry.get("reason", ""))

		var delta_text: String = str(delta)
		var delta_color: Color = MUTED
		if delta > 0:
			delta_text = "+%d" % delta
			delta_color = GREEN
		elif delta < 0:
			delta_color = RED

		var row: VBoxContainer = _add_record(_ledger_rows, false)
		_add_record_heading(row, _currency_text(currency), UiKit.PAPER, delta_text, delta_color)
		row.add_child(_wrapped_label(_reason_text(reason, ECONOMY_REASONS, "经济变动"), 14, UiKit.PAPER))
		row.add_child(_wrapped_label(
			"余额 · %d 金币 / %d 材料" % [gold_after, materials_after], 13, MUTED
		))


func _add_record(parent: VBoxContainer, highlighted: bool) -> VBoxContainer:
	var panel: PanelContainer = PanelContainer.new()
	var fill: Color = UiKit.WOOD.darkened(0.04)
	var border: Color = UiKit.GOLD.darkened(0.62)
	if highlighted:
		fill = Color("#493224")
		border = UiKit.GOLD.darkened(0.33)
	panel.add_theme_stylebox_override("panel", UiKit.box(fill, border, 7))
	parent.add_child(panel)

	var row: VBoxContainer = VBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	panel.add_child(row)
	return row


func _add_record_heading(
	row: VBoxContainer,
	title: String,
	title_color: Color,
	amount: String,
	amount_color: Color
) -> void:
	var heading: HBoxContainer = HBoxContainer.new()
	heading.add_theme_constant_override("separation", 8)
	row.add_child(heading)

	var title_label: Label = _wrapped_label(title, 16, title_color)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(title_label)
	heading.add_child(_label(amount, 16, amount_color))


func _clear_rows(rows: VBoxContainer) -> void:
	for child in rows.get_children():
		rows.remove_child(child)
		child.queue_free()


func _currency_text(currency: String) -> String:
	match currency.strip_edges().to_lower():
		"gold":
			return "金币"
		"material", "materials":
			return "材料"
		"":
			return "货币"
	return currency


func _reason_text(reason: String, translations: Dictionary, fallback: String) -> String:
	var text: String = reason.strip_edges()
	if text.is_empty():
		return fallback

	var code: String = text.to_lower().replace("-", "_").replace(" ", "_")
	var translation: String = str(translations.get(code, ""))
	if not translation.is_empty():
		return translation

	# Preserve Chinese reason text and keep unfamiliar reason codes visible.
	for index in range(text.length()):
		var character: int = text.unicode_at(index)
		if character >= 0x3400 and character <= 0x9FFF:
			return text
	return "%s（%s）" % [fallback, text]


func _on_close_pressed() -> void:
	UiKit.sound(self, "ui_click")
	closed.emit()


func _label(text: String, font_size: int, tint: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	return label


func _wrapped_label(text: String, font_size: int, tint: Color) -> Label:
	var label: Label = _label(text, font_size, tint)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label
