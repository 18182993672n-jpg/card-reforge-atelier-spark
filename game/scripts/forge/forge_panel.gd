extends PanelContainer
## 切片 02：制卡器 UI 面板（完全数据驱动，支持 3/5/8 槽、重铸、预览确认模式、破产保护、即时词条日志）

signal closed

const UiKit := preload("res://scripts/ui/ui_theme.gd")

var selected_slot_index: int = 0
var body_vbox: VBoxContainer
var content_host: Control
var log_label: RichTextLabel
var draft_id := ""
var draft_name := ""
var detail: PanelContainer


func _ready() -> void:
	theme = UiKit.make()
	_build_shell()
	EventBus.draft_changed.connect(func(_d): refresh())
	EventBus.economy_changed.connect(func(_g, _m, _r): refresh())
	refresh()


func _build_shell() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	custom_minimum_size = Vector2(1060, 590)
	position = Vector2(110, 82)

	var bg_style := StyleBoxFlat.new()
	bg_style.bg_color = Color(0.13, 0.09, 0.08, 0.97)
	bg_style.border_color = Color(0.76, 0.56, 0.30)
	bg_style.set_border_width_all(2)
	bg_style.set_corner_radius_all(8)
	bg_style.set_content_margin_all(16)
	add_theme_stylebox_override("panel", bg_style)

	body_vbox = VBoxContainer.new()
	body_vbox.add_theme_constant_override("separation", 10)
	add_child(body_vbox)

	# 顶部标题栏
	var header := HBoxContainer.new()
	var title := Label.new()
	title.text = "制卡台 — 卡牌词条锻造与重铸"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.98, 0.87, 0.62))
	header.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "返回店铺 [ESC]"
	close_btn.pressed.connect(func(): closed.emit())
	header.add_child(close_btn)
	body_vbox.add_child(header)

	content_host = VBoxContainer.new()
	content_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_vbox.add_child(content_host)

	log_label = RichTextLabel.new()
	log_label.custom_minimum_size = Vector2(0, 68)
	log_label.bbcode_enabled = true
	log_label.scroll_following = true
	var log_style := StyleBoxFlat.new()
	log_style.bg_color = Color(0.08, 0.06, 0.06, 0.92)
	log_style.border_color = Color(0.45, 0.33, 0.22)
	log_style.set_border_width_all(1)
	log_style.set_content_margin_all(8)
	log_label.add_theme_stylebox_override("normal", log_style)
	body_vbox.add_child(log_label)


func _append_log(text: String) -> void:
	log_label.append_text(text + "\n")


func refresh() -> void:
	if content_host == null:
		return
	for c in content_host.get_children():
		c.queue_free()

	if not CardForgeSystem.has_active_draft():
		_render_buy_blank_card_view()
	else:
		_render_active_draft_view()


func _render_buy_blank_card_view() -> void:
	var intro := Label.new()
	intro.text = "请选择要购买的白卡胚子（当前金币：%d）" % EconomyManager.gold
	intro.add_theme_font_size_override("font_size", 17)
	intro.add_theme_color_override("font_color", Color(0.92, 0.84, 0.70))
	content_host.add_child(intro)

	var cards_hbox := HBoxContainer.new()
	cards_hbox.add_theme_constant_override("separation", 18)
	cards_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_host.add_child(cards_hbox)

	for cfg in GameData.get_all_blank_cards():
		var cid := str(cfg.get("id", ""))
		var cname := str(cfg.get("name", cid))
		var slot_cnt := int(cfg.get("slots", cfg.get("slot_count", 3)))
		var price := int(cfg.get("price", cfg.get("cost", 40)))
		var reforge_cost := int(cfg.get("reforge_cost", 12))

		var card_panel := PanelContainer.new()
		card_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.19, 0.14, 0.11)
		st.border_color = Color(0.72, 0.54, 0.28)
		st.set_border_width_all(2)
		st.set_corner_radius_all(6)
		st.set_content_margin_all(16)
		card_panel.add_theme_stylebox_override("panel", st)

		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 10)
		card_panel.add_child(vbox)

		var lbl_name := Label.new()
		lbl_name.text = "%s (%d 槽)" % [cname, slot_cnt]
		lbl_name.add_theme_font_size_override("font_size", 20)
		lbl_name.add_theme_color_override("font_color", Color(1.0, 0.89, 0.58))
		vbox.add_child(lbl_name)

		var lbl_desc := Label.new()
		lbl_desc.text = "基础每槽可重铸 %d 次\n单次重铸费用：%d 金币\n概率：正向 50% / 负面 20% / 混沌 30%" % [
			int(cfg.get("base_reforges_per_slot", 3)),
			reforge_cost
		]
		lbl_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl_desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vbox.add_child(lbl_desc)

		var buy_btn := Button.new()
		buy_btn.icon = UiKit.icon("card_%d" % slot_cnt)
		buy_btn.text = "购买白卡（%d 金币）" % price
		buy_btn.disabled = not EconomyManager.can_afford_gold(price)
		buy_btn.custom_minimum_size = Vector2(0, 44)
		buy_btn.pressed.connect(func():
			var res := CardForgeSystem.start_new_card(cid, false)
			if bool(res.get("ok", false)):
				UiKit.sound(self, "forge_roll")
				selected_slot_index = 0
				_append_log("[color=#ffd97d]购买【%s】成功，开始锻造！[/color]" % cname)
				for line in res.get("immediate_logs", []):
					_append_log("[color=#ff98e8]%s[/color]" % str(line))
			else:
				_append_log("[color=#ff6b6b]%s[/color]" % str(res.get("error", "购买失败")))
		)
		vbox.add_child(buy_btn)
		cards_hbox.add_child(card_panel)

	if InventoryManager.can_claim_bankruptcy_starter(false):
		var rescue_btn := Button.new()
		rescue_btn.text = "破产保底：免费领取 1 张基础 3 槽白卡"
		rescue_btn.custom_minimum_size = Vector2(0, 44)
		rescue_btn.pressed.connect(func():
			var res := CardForgeSystem.claim_bankruptcy_starter_card()
			if bool(res.get("ok", false)):
				selected_slot_index = 0
				_append_log("[color=#7dffb3]已触发破产保底，免费获得 3 槽起步白卡！[/color]")
		)
		content_host.add_child(rescue_btn)


func _render_active_draft_view() -> void:
	var card: CardInstance = CardForgeSystem.active_draft
	selected_slot_index = clampi(selected_slot_index, 0, maxi(0, card.get_slot_count() - 1))

	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 18)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_host.add_child(split)

	# 左侧：卡牌总览 + 槽位列表
	var left_vbox := VBoxContainer.new()
	left_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_vbox.add_theme_constant_override("separation", 8)
	split.add_child(left_vbox)

	if draft_id != card.card_id:
		draft_id = card.card_id
		draft_name = ""
	var score := 0
	for entry: Dictionary in card.slots:
		var key := str(entry.get("affix_id", ""))
		if key != "":
			score += int(GameData.get_affix(key).get("value_score", 0))
	var rank := UiKit.card_rank(roundi(float(score) / maxi(1, card.slots.size())))
	var heading := HBoxContainer.new()
	left_vbox.add_child(heading)
	heading.add_child(UiKit.make_pill("品质 " + str(rank.grade), UiKit.WOOD, rank.color))
	var field := LineEdit.new()
	field.placeholder_text = "为卡牌命名（选填）"
	field.max_length = 20
	field.text = draft_name
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.text_changed.connect(func(value: String) -> void: draft_name = value)
	heading.add_child(field)

	var summary := Label.new()
	summary.text = "%d 槽   ·   估值 %d 金   ·   投入 %d 金   ·   重铸 %d 金" % [
		card.get_slot_count(),
		InventoryManager.calculate_card_value(card),
		card.accumulated_cost,
		CardForgeSystem.get_reforge_cost(card)
	]
	summary.add_theme_font_size_override("font_size", 15)
	summary.add_theme_color_override("font_color", Color(1.0, 0.88, 0.58))
	left_vbox.add_child(summary)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_vbox.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)

	for i in range(card.slots.size()):
		var slot: Dictionary = card.slots[i]
		var aid := str(slot.get("affix_id", ""))
		var affix := GameData.get_affix(aid) if aid != "" else {}
		var rem := int(slot.get("remaining_reforges", 0))
		var extra_tag := " [附加]" if bool(slot.get("is_extra", false)) else ""

		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 68)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var tags := HBoxContainer.new()
		tags.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tags.position = Vector2(9, 35)
		btn.add_child(tags)
		btn.text = "%d%s · %s\n " % [i + 1, extra_tag, str(affix.get("name", "空槽 · 点击抽取"))]
		btn.clip_text = true
		btn.add_theme_font_size_override("font_size", 15)
		if aid != "":
			_add_tags(tags, affix)
		var spent := int(slot.get("dangerous_used", 0))
		var cap := int(GameData.get_blank_card_config(card.card_type).get("dangerous_reforges_per_slot", 3))
		var count := "-%d/%d" % [spent, cap] if spent > 0 else "剩 %d/%d" % [rem, card.base_reforges_per_slot]
		tags.add_child(UiKit.make_pill(count, UiKit.WOOD, Color("#ff8062") if rem <= 0 else UiKit.PAPER))

		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.14, 0.14, 0.18)
		st.border_color = Color(1.0, 0.78, 0.25) if i == selected_slot_index else _polarity_color(str(affix.get("polarity", "")))
		st.set_border_width_all(2 if i == selected_slot_index else 1)
		st.set_corner_radius_all(4)
		st.set_content_margin_all(8)
		btn.add_theme_stylebox_override("normal", st)
		for state: String in ["hover", "pressed"]:
			var variant_style := st.duplicate() as StyleBoxFlat
			variant_style.bg_color = st.bg_color.lightened(0.12) if state == "hover" else st.bg_color.darkened(0.25)
			btn.add_theme_stylebox_override(state, variant_style)

		var idx := i
		btn.pressed.connect(func():
			selected_slot_index = idx
			refresh()
		)
		grid.add_child(btn)

	# 右侧：选中槽位详情 + 操作按钮
	var right_panel := PanelContainer.new()
	detail = right_panel
	right_panel.custom_minimum_size = Vector2(430, 0)
	var r_style := StyleBoxFlat.new()
	r_style.bg_color = UiKit.PAPER
	r_style.border_color = Color(0.42, 0.29, 0.18)
	r_style.set_border_width_all(2)
	r_style.set_corner_radius_all(6)
	r_style.set_content_margin_all(16)
	right_panel.add_theme_stylebox_override("panel", r_style)
	split.add_child(right_panel)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 12)
	right_panel.add_child(rv)

	var cur_slot: Dictionary = card.slots[selected_slot_index]
	var cur_aid := str(cur_slot.get("affix_id", ""))
	var cur_affix := GameData.get_affix(cur_aid) if cur_aid != "" else {}

	var slot_title := Label.new()
	slot_title.text = "词条槽 %d：%s" % [selected_slot_index + 1, str(cur_affix.get("name", "（空槽）"))]
	slot_title.add_theme_font_size_override("font_size", 20)
	slot_title.add_theme_color_override("font_color", Color(0.20, 0.12, 0.08))
	rv.add_child(slot_title)

	var desc_lbl := Label.new()
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.add_theme_font_size_override("font_size", 15)
	desc_lbl.add_theme_color_override("font_color", Color(0.24, 0.16, 0.10))
	if cur_aid == "":
		desc_lbl.text = "当前槽位为空，可免费抽取 1 条初始词条。"
	else:
		var flavor := str(cur_affix.get("flavor_text", ""))
		var badges := HBoxContainer.new()
		rv.add_child(badges)
		_add_tags(badges, cur_affix)
		desc_lbl.text = "%s\n\n基础估值分：%d%s" % [
			str(cur_affix.get("description", "")),
			int(cur_affix.get("value_score", 0)),
			("\n“%s”" % flavor) if flavor != "" else ""
		]
	desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_child(desc_lbl)

	# 预览确认区（若配置开启 preview_confirm 且存在待确认词条）
	if not card.pending_preview.is_empty():
		var p_aid := str(card.pending_preview.get("affix_id", ""))
		var p_affix := GameData.get_affix(p_aid)
		var prev_box := PanelContainer.new()
		var pst := StyleBoxFlat.new()
		pst.bg_color = Color(0.22, 0.10, 0.30)
		pst.border_color = Color(0.86, 0.45, 1.0)
		pst.set_border_width_all(2)
		pst.set_content_margin_all(10)
		prev_box.add_theme_stylebox_override("panel", pst)
		var pv := VBoxContainer.new()
		prev_box.add_child(pv)
		var p_lbl := Label.new()
		p_lbl.text = "新词条预览：%s\n%s" % [str(p_affix.get("name", p_aid)), str(p_affix.get("description", ""))]
		p_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		p_lbl.add_theme_color_override("font_color", Color(0.98, 0.88, 1.0))
		pv.add_child(p_lbl)
		var btn_row := HBoxContainer.new()
		var ok_btn := Button.new()
		ok_btn.text = "确认替换"
		ok_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ok_btn.pressed.connect(func():
			var r := CardForgeSystem.confirm_preview()
			for line in r.get("immediate_logs", []):
				_append_log("[color=#ff98e8]%s[/color]" % str(line))
		)
		var keep_btn := Button.new()
		keep_btn.text = "放弃（保留旧词条）"
		keep_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		keep_btn.pressed.connect(func(): CardForgeSystem.cancel_preview())
		btn_row.add_child(ok_btn)
		btn_row.add_child(keep_btn)
		pv.add_child(btn_row)
		rv.add_child(prev_box)

	# 主操作按钮
	if cur_aid == "":
		var open_btn := Button.new()
		open_btn.text = "抽取此空槽（免费）"
		open_btn.custom_minimum_size = Vector2(0, 44)
		open_btn.pressed.connect(func():
			var res := CardForgeSystem.roll_empty_slot(selected_slot_index)
			if bool(res.get("ok", false)):
				var a: Dictionary = res.get("affix", {})
				_roll_feedback(a)
				_append_log("[color=#9de5ff]空槽 %d 抽到：%s[/color]" % [selected_slot_index + 1, str(a.get("name", ""))])
				for line in res.get("immediate_logs", []):
					_append_log("[color=#ff98e8]%s[/color]" % str(line))
			else:
				_append_log("[color=#ff6b6b]%s[/color]" % str(res.get("error", "")))
		)
		rv.add_child(open_btn)
	else:
		var cost := CardForgeSystem.get_reforge_cost(card)
		var rem := int(cur_slot.get("remaining_reforges", 0))
		var reforge_btn := Button.new()
		reforge_btn.text = "重铸槽位 %d（%d 金币 | 剩 %d 次）" % [selected_slot_index + 1, cost, rem]
		reforge_btn.custom_minimum_size = Vector2(0, 44)
		var cfg := GameData.get_blank_card_config(card.card_type)
		var chances: Array = cfg.get("dangerous_break_chances", [])
		var used := int(cur_slot.get("dangerous_used", 0))
		var limit := mini(chances.size(), int(cfg.get("dangerous_reforges_per_slot", 3)))
		var danger := rem == 0 and used >= 0 and used < limit and bool(GameData.get_forge_rules().get("enable_dangerous_reforge", false))
		if danger:
			reforge_btn.theme_type_variation = "DangerButton"
			reforge_btn.text = "危险重铸 (-%d/%d | %d%%碎卡) · %d 金币" % [used + 1, limit, roundi(float(chances[used]) * 100.0), cost]
		reforge_btn.disabled = (rem <= 0 and not danger) or (not EconomyManager.can_afford_gold(cost)) or (not card.pending_preview.is_empty())
		reforge_btn.pressed.connect(func():
			var res := CardForgeSystem.reforge_slot(selected_slot_index)
			if bool(res.get("ok", false)):
				if bool(res.get("destroyed", false)):
					UiKit.sound(self, "forge_break")
					_append_log("[color=#ff6050][b]危险重铸失败，整张卡牌已碎裂！[/b][/color]")
					EventBus.emit_toast("危险重铸失败，整张卡牌已碎裂！", "error")
					return
				_roll_feedback(res.get("preview_affix", res.get("new_affix", {})))
				if str(res.get("mode", "")) == "preview_confirm":
					var pa: Dictionary = res.get("preview_affix", {})
					_append_log("[color=#e5a3ff]预览新词条：%s（请选择替换或放弃）[/color]" % str(pa.get("name", "")))
				else:
					var na: Dictionary = res.get("new_affix", {})
					_append_log("[color=#ffd97d]重铸槽位 %d -> %s[/color]" % [selected_slot_index + 1, str(na.get("name", ""))])
					for line in res.get("immediate_logs", []):
						_append_log("[color=#ff98e8]%s[/color]" % str(line))
			else:
				_append_log("[color=#ff6b6b]%s[/color]" % str(res.get("error", "")))
		)
		rv.add_child(reforge_btn)

	var finish_btn := Button.new()
	finish_btn.text = "完成制卡并存入仓库"
	finish_btn.custom_minimum_size = Vector2(0, 46)
	finish_btn.disabled = not card.pending_preview.is_empty()
	finish_btn.pressed.connect(func():
		var res := CardForgeSystem.finalize_card(draft_name.strip_edges())
		if bool(res.get("ok", false)):
			UiKit.sound(self, "forge_jackpot")
			var done_card: CardInstance = res["card"]
			_append_log("[color=#7dffb3]成卡【%s】已存入仓库！估值 %d 金币[/color]" % [done_card.display_name, done_card.estimated_value])
			EventBus.emit_toast("成卡入库成功！估值 %d 金币" % done_card.estimated_value, "success")
		else:
			_append_log("[color=#ff6b6b]%s[/color]" % str(res.get("error", "")))
	)
	rv.add_child(finish_btn)


func _polarity_color(polarity: String) -> Color:
	match polarity:
		"positive":
			return Color(0.95, 0.72, 0.28)
		"negative":
			return Color(0.85, 0.30, 0.28)
		"chaos":
			return Color(0.72, 0.42, 0.96)
		_:
			return Color(0.48, 0.44, 0.42)


func _add_tags(row: HBoxContainer, affix: Dictionary) -> void:
	var pol := str(affix.get("polarity", ""))
	row.add_child(UiKit.make_pill(UiKit.polarity_cn(pol), UiKit.WOOD, _polarity_color(pol).lightened(0.2)))
	row.add_child(UiKit.make_pill(UiKit.category_cn(str(affix.get("category", ""))), Color("#34293e"), UiKit.PAPER))


func _roll_feedback(affix: Dictionary) -> void:
	var rare := int(affix.get("value_score", 0)) >= 60
	UiKit.sound(self, "forge_jackpot" if rare else "forge_roll")
	_flash.call_deferred(rare)


func _flash(rare: bool) -> void:
	if not is_instance_valid(detail) or not detail.is_visible_in_tree():
		return
	detail.pivot_offset = detail.size * 0.5
	detail.scale = Vector2.ONE * 0.94
	detail.modulate = Color(1.5, 1.05, 1.8) if rare else Color(1.55, 1.3, 0.9)
	var tween := detail.create_tween().set_parallel()
	tween.tween_property(detail, "scale", Vector2.ONE, 0.42).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(detail, "modulate", Color.WHITE, 0.32)
