extends Node2D
## 切片 01 + 03：店铺主场景（主角移动/交互 + 货架展示 + 顾客 NPC 寻路买单）

signal open_forge_requested
signal open_warehouse_requested
signal open_expedition_preview_requested

const UiKit := preload("res://scripts/ui/ui_theme.gd")
var hero_frames: Array[Texture2D] = []
var walk_time: float = 0.0


func _frames(prefix: String, fallback: String) -> Array[Texture2D]:
	var first := UiKit.texture("res://assets/sprites/%s_0.png" % prefix)
	if first == null:
		first = UiKit.texture("res://assets/characters/%s.png" % fallback)
	return [first, UiKit.texture("res://assets/sprites/%s_1.png" % prefix, first)]


const MOVE_SPEED := 260.0
const FLOOR_RECT := Rect2(205.0, 225.0, 985.0, 425.0)
const ENTRANCE_POS := Vector2(1185.0, 438.0)

var player: CharacterBody2D
var player_sprite: Sprite2D
var prompt_label: Label
var shelf_container: Node2D
var npc_container: Node2D

var interactables: Array[Dictionary] = [
	{"id": "forge", "label": "[E] 制卡台 — 锻造/重铸卡牌", "pos": Vector2(220.0, 390.0), "radius": 125.0},
	{"id": "warehouse", "label": "[E] 仓库与母版 — 上架/复刻/装备", "pos": Vector2(220.0, 595.0), "radius": 125.0},
	{"id": "portal", "label": "[E] 冒险传送门 — 选择地牢出征", "pos": Vector2(208.0, 215.0), "radius": 125.0}
]

var shelf_positions: Array[Vector2] = [
	Vector2(404.0, 266.0),
	Vector2(404.0, 365.0),
	Vector2(404.0, 463.0),
	Vector2(404.0, 562.0),
	Vector2(576.0, 365.0),
	Vector2(576.0, 463.0)
]

var active_customers: Array[Dictionary] = []
var _spawn_timer: float = 4.0
var _nearest_interactable: String = ""
var _modal_blocked: bool = false


func _ready() -> void:
	_build_shop_world()
	EventBus.card_listed.connect(func(_c, _s, _p): _refresh_shelves())
	EventBus.card_delisted.connect(func(_c, _s): _refresh_shelves())
	EventBus.card_sold.connect(func(_c, _cust, _p): _refresh_shelves())
	EventBus.customer_arrived.connect(_on_customer_arrived)
	_refresh_shelves()


func set_modal_blocked(blocked: bool) -> void:
	_modal_blocked = blocked


func _build_shop_world() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var bg := Sprite2D.new()
	bg.name = "ShopBackground"
	var tex: Texture2D = UiKit.texture("res://assets/ui/shop_interior_bg.png")
	if tex == null:
		tex = UiKit.texture("res://assets/ui/shop_bg.jpg")
	if tex != null:
		bg.texture = tex
		bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		bg.centered = false
		bg.position = Vector2(0, 62)
		var sz := tex.get_size()
		if sz.x > 0 and sz.y > 0:
			bg.scale = Vector2(1280.0 / sz.x, 658.0 / sz.y)
	add_child(bg)
	_glow(Vector2(208, 208), Color("#95afff"), 106)
	_glow(Vector2(480, 167), Color("#ffb249"), 68)
	_glow(Vector2(978, 167), Color("#ffb249"), 68)

	# 交互区域指示器
	for zone in interactables:
		var marker := Panel.new()
		marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marker.size = Vector2(124, 26)
		marker.position = zone["pos"] - Vector2(62, 52)
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.11, 0.08, 0.07, 0.82)
		style.border_color = Color(0.86, 0.68, 0.35, 0.85)
		style.set_border_width_all(1)
		style.set_corner_radius_all(4)
		marker.add_theme_stylebox_override("panel", style)
		var lbl := Label.new()
		lbl.text = str(zone["id"]).to_upper()
		if zone["id"] == "forge":
			lbl.text = "制卡台 [E]"
		elif zone["id"] == "warehouse":
			lbl.text = "仓库 [E]"
		elif zone["id"] == "portal":
			lbl.text = "传送门 [E]"
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", Color(0.98, 0.88, 0.65))
		marker.add_child(lbl)
		add_child(marker)

	shelf_container = Node2D.new()
	shelf_container.name = "Shelves"
	add_child(shelf_container)

	npc_container = Node2D.new()
	npc_container.name = "Customers"
	npc_container.y_sort_enabled = true
	add_child(npc_container)

	# 主角节点
	player = CharacterBody2D.new()
	player.name = "Hero"
	player.position = Vector2(640.0, 420.0)
	UiKit.shadow(player, 27)
	player_sprite = Sprite2D.new()
	hero_frames = _frames("hero", "hero_side")
	player_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var hero_tex := hero_frames[0]
	if hero_tex != null:
		player_sprite.texture = hero_tex
		var h_sz := hero_tex.get_size()
		var target_h := 88.0
		var s := target_h / maxf(1.0, h_sz.y)
		player_sprite.scale = Vector2(s, s)
		player_sprite.offset = Vector2(0, -h_sz.y * 0.42)
	player.add_child(player_sprite)

	prompt_label = Label.new()
	prompt_label.position = Vector2(-130, -108)
	prompt_label.size = Vector2(260, 26)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.add_theme_font_size_override("font_size", 14)
	prompt_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.55))
	prompt_label.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.04))
	prompt_label.add_theme_constant_override("outline_size", 4)
	prompt_label.visible = false
	player.add_child(prompt_label)

	npc_container.add_child(player)


func _physics_process(delta: float) -> void:
	walk_time += delta
	_update_customers(delta)
	_update_auto_spawn(delta)

	if _modal_blocked:
		return

	var input_vec := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	)
	if input_vec.length() > 1.0:
		input_vec = input_vec.normalized()

	player_sprite.texture = hero_frames[int(walk_time * 7.0) % 2 if input_vec.length_squared() > 0.0 else 0]
	player.position += input_vec * MOVE_SPEED * delta
	player.position.x = clampf(player.position.x, FLOOR_RECT.position.x, FLOOR_RECT.end.x)
	player.position.y = clampf(player.position.y, FLOOR_RECT.position.y, FLOOR_RECT.end.y)

	if absf(input_vec.x) > 0.05:
		# 原图默认朝左
		player_sprite.flip_h = input_vec.x > 0.0

	_update_proximity_prompt()


func _unhandled_input(event: InputEvent) -> void:
	if _modal_blocked:
		return
	var action := ""
	if event.is_action_pressed("interact"):
		action = _nearest_interactable
	elif (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed) or (event is InputEventScreenTouch and event.pressed):
		var point: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		for zone in interactables:
			if Rect2(zone.pos - Vector2(108, 86), Vector2(216, 170)).has_point(point):
				action = str(zone.id)
		for pos in shelf_positions:
			if Rect2(pos - Vector2(74, 48), Vector2(148, 96)).has_point(point):
				action = "warehouse"
	if action != "":
		get_viewport().set_input_as_handled()
		match action:
			"forge": open_forge_requested.emit()
			"warehouse": open_warehouse_requested.emit()
			"portal": open_expedition_preview_requested.emit()


func _glow(pos: Vector2, tint: Color, radius: int) -> void:
	var gradient := GradientTexture2D.new()
	gradient.width = radius * 2
	gradient.height = radius * 2
	gradient.fill = GradientTexture2D.FILL_RADIAL
	gradient.fill_from = Vector2(0.5, 0.5)
	gradient.fill_to = Vector2(1, 0.5)
	gradient.gradient = Gradient.new()
	gradient.gradient.colors = PackedColorArray([tint, Color(tint, 0)])
	var glow := Sprite2D.new()
	glow.texture = gradient
	glow.position = pos
	glow.modulate.a = 0.12
	add_child(glow)
	var pulse := glow.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	pulse.tween_property(glow, "modulate:a", 0.34, 1.6)
	pulse.tween_property(glow, "modulate:a", 0.12, 1.6)


func _sale_text(index: int, price: int) -> void:
	var label := Label.new()
	label.text = "+%d 金币" % price
	label.position = shelf_positions[index] - Vector2(48, 50)
	label.add_theme_color_override("font_color", Color("#ffda48"))
	label.add_theme_constant_override("outline_size", 5)
	label.add_theme_font_size_override("font_size", 24)
	label.z_index = 20
	add_child(label)
	var tween := label.create_tween().set_parallel()
	tween.tween_property(label, "position:y", label.position.y - 65, 1.1)
	tween.tween_property(label, "modulate:a", 0.0, 0.55).set_delay(0.55)
	tween.chain().tween_callback(label.queue_free)


func _update_proximity_prompt() -> void:
	_nearest_interactable = ""
	var best_dist := 999999.0
	var best_label := ""
	for zone in interactables:
		var dist := player.position.distance_to(zone["pos"])
		if dist <= float(zone["radius"]) and dist < best_dist:
			best_dist = dist
			_nearest_interactable = str(zone["id"])
			best_label = str(zone["label"])

	prompt_label.visible = _nearest_interactable != ""
	prompt_label.text = best_label


func _refresh_shelves() -> void:
	for child in shelf_container.get_children():
		child.queue_free()

	for i in range(mini(ShopManager.shelves.size(), shelf_positions.size())):
		var cid: String = ShopManager.shelves[i]
		var pos := shelf_positions[i]
		var badge := Panel.new()
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.position = pos - Vector2(46, 20)
		badge.size = Vector2(92, 38)
		var st := StyleBoxFlat.new()
		if cid == "":
			st.bg_color = Color(0.10, 0.08, 0.08, 0.45)
			st.border_color = Color(0.55, 0.44, 0.30, 0.45)
		else:
			st.bg_color = Color(0.19, 0.12, 0.09, 0.90)
			st.border_color = Color(0.95, 0.78, 0.36, 0.95)
		st.set_border_width_all(1)
		st.set_corner_radius_all(4)
		badge.add_theme_stylebox_override("panel", st)

		var lbl := Label.new()
		lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 11)
		if cid == "":
			lbl.text = "货架 %d\n空位" % (i + 1)
			lbl.add_theme_color_override("font_color", Color(0.70, 0.63, 0.54))
		else:
			var card := InventoryManager.get_card(cid)
			if card != null:
				var icon := TextureRect.new()
				icon.texture = UiKit.icon("card_%d" % card.base_slot_count)
				icon.position = Vector2(2, 3)
				badge.add_child(icon)
				lbl.offset_left = 30
			var price := card.listed_price if card != null else 0
			lbl.text = "货架 %d\n%d 金币" % [i + 1, price]
			lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56))
		badge.add_child(lbl)
		shelf_container.add_child(badge)


func _update_auto_spawn(delta: float) -> void:
	var cfg := GameData.get_shop_config()
	var max_cust := int(cfg.get("max_concurrent_customers", 4))
	if active_customers.size() >= max_cust:
		return
	var rate_mult := ShopManager.get_customer_spawn_rate_multiplier()
	_spawn_timer -= delta * rate_mult
	if _spawn_timer <= 0.0:
		var interval: Array = cfg.get("arrival_interval_sec", [7.0, 12.0])
		_spawn_timer = randf_range(float(interval[0]), float(interval[1]))
		ShopManager.spawn_customer()


func _on_customer_arrived(customer_data: Dictionary) -> void:
	var node := Node2D.new()
	node.position = ENTRANCE_POS
	UiKit.shadow(node, 23)

	var spr := Sprite2D.new()
	var frames := _frames(str(customer_data.get("sprite_prefix", "cust_rookie")), "customer_1")
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var c_tex := frames[0]
	if c_tex != null:
		spr.texture = c_tex
		var sz := c_tex.get_size()
		var s := 80.0 / maxf(1.0, sz.y)
		spr.scale = Vector2(s, s)
		spr.offset = Vector2(0, -sz.y * 0.42)
	node.add_child(spr)

	var bubble := Label.new()
	bubble.position = Vector2(-95, -108)
	bubble.size = Vector2(190, 28)
	bubble.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bubble.add_theme_font_size_override("font_size", 12)
	bubble.add_theme_color_override("font_color", Color(0.20, 0.13, 0.08))
	var b_style := StyleBoxFlat.new()
	b_style.bg_color = Color(0.95, 0.89, 0.76, 0.95)
	b_style.border_color = Color(0.45, 0.30, 0.18)
	b_style.set_border_width_all(1)
	b_style.set_corner_radius_all(4)
	bubble.add_theme_stylebox_override("normal", b_style)
	bubble.text = "%s 进店看看..." % str(customer_data.get("name", "顾客"))
	node.add_child(bubble)
	npc_container.add_child(node)

	var target_shelf := _pick_stocked_shelf()
	var target_pos := shelf_positions[target_shelf] + Vector2(56, 22) if target_shelf >= 0 else Vector2(680, 390)

	active_customers.append({
		"data": customer_data,
		"node": node,
		"sprite": spr,
		"frames": frames,
		"bubble": bubble,
		"state": "walk_to_shelf",
		"target_shelf": target_shelf,
		"target_pos": target_pos,
		"timer": 0.0
	})


func _pick_stocked_shelf() -> int:
	var stocked: Array[int] = []
	for i in range(mini(ShopManager.shelves.size(), shelf_positions.size())):
		if ShopManager.shelves[i] != "":
			stocked.append(i)
	if stocked.is_empty():
		return -1
	return stocked[randi() % stocked.size()]


func _update_customers(delta: float) -> void:
	var to_remove: Array[int] = []
	for i in range(active_customers.size()):
		var c: Dictionary = active_customers[i]
		var node: Node2D = c["node"]
		var spr: Sprite2D = c["sprite"]
		var bubble: Label = c["bubble"]
		var st := str(c["state"])
		spr.texture = c["frames"][0 if st == "browse" else int(walk_time * 7.0 + i) % 2]

		if st == "walk_to_shelf":
			var target: Vector2 = c["target_pos"]
			var diff := target - node.position
			if diff.length() <= 8.0:
				c["state"] = "browse"
				c["timer"] = 2.0
				if int(c["target_shelf"]) < 0:
					bubble.text = "货架空空的，先走了"
					c["state"] = "leave"
					c["target_pos"] = ENTRANCE_POS
					ShopManager.record_customer_no_buy(c["data"], "货架为空")
				else:
					bubble.text = "端详词条中..."
			else:
				var step := diff.normalized() * 145.0 * delta
				node.position += step
				spr.flip_h = step.x > 0.0

		elif st == "browse":
			c["timer"] = float(c["timer"]) - delta
			if float(c["timer"]) <= 0.0:
				var shelf_idx := int(c["target_shelf"])
				var eval := ShopManager.evaluate_purchase(c["data"], shelf_idx)
				if bool(eval.get("will_buy", false)):
					var sale := ShopManager.complete_purchase(
						c["data"],
						shelf_idx,
						str(eval.get("card_id", "")),
						int(eval.get("quoted_price", -1))
					)
					if bool(sale.get("ok", false)):
						_sale_text(shelf_idx, int(sale.get("price", 0)))
						UiKit.sound(self, "coin_sell")
						bubble.text = "成交！+%d 金币" % int(sale.get("price", 0))
						EventBus.emit_toast("%s 买走货架 %d 卡牌，收入 +%d 金币！" % [str(c["data"].get("name", "顾客")), shelf_idx + 1, int(sale.get("price", 0))], "success")
					else:
						bubble.text = "哎呀刚被买走了"
						ShopManager.record_customer_no_buy(c["data"], "被他人抢先买走")
				else:
					var reason := str(eval.get("reason", "不太合适"))
					bubble.text = reason
					ShopManager.record_customer_no_buy(c["data"], reason)
				c["state"] = "leave"
				c["target_pos"] = ENTRANCE_POS

		elif st == "leave":
			var target: Vector2 = c["target_pos"]
			var diff := target - node.position
			if diff.length() <= 12.0:
				node.queue_free()
				to_remove.append(i)
			else:
				var step := diff.normalized() * 165.0 * delta
				node.position += step
				spr.flip_h = step.x > 0.0

	to_remove.reverse()
	for idx in to_remove:
		active_customers.remove_at(idx)
