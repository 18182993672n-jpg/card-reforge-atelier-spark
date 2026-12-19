class_name UITheme
extends RefCounted

const WOOD := Color("#1d1412")
const GOLD := Color("#c99642")
const PAPER := Color("#d5bfa0")


static func box(fill: Color = WOOD, edge: Color = GOLD, padding: int = 10) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(2)
	style.set_corner_radius_all(5)
	style.set_content_margin_all(padding)
	style.shadow_color = Color(0, 0, 0, 0.45)
	style.shadow_size = 5
	style.shadow_offset = Vector2(0, 3)
	return style


static func make() -> Theme:
	var skin := Theme.new()
	skin.default_font_size = 18
	skin.set_stylebox("panel", "PanelContainer", box())
	skin.set_color("font_color", "Label", Color("#f7e6ca"))
	skin.set_type_variation("DangerButton", "Button")
	for kind in ["Button", "DangerButton"]:
		var danger: bool = kind == "DangerButton"
		var edge := Color("#ff8062") if danger else GOLD
		skin.set_stylebox("normal", kind, box(Color("#701f20") if danger else Color("#482c20"), edge))
		skin.set_stylebox("hover", kind, box(Color("#9b3027") if danger else Color("#704225"), edge.lightened(0.3)))
		skin.set_stylebox("pressed", kind, box(Color("#471416") if danger else WOOD, edge))
		skin.set_stylebox("disabled", kind, box(Color("#302926"), Color("#55453d")))
		skin.set_color("font_color", kind, Color("#fff0cd"))
		skin.set_color("font_disabled_color", kind, Color("#ab998b"))
	return skin


static func texture(path: String, fallback: Texture2D = null) -> Texture2D:
	return load(path) as Texture2D if ResourceLoader.exists(path) else fallback


static func icon(key: String) -> Texture2D:
	return texture("res://assets/ui/icons/icon_%s.png" % key)


static func audio(owner_node: Node) -> Node:
	if not owner_node.is_inside_tree():
		return null
	return owner_node.get_tree().root.get_node_or_null("AudioManager")


static func sound(owner_node: Node, key: String, music: bool = false) -> void:
	var manager := audio(owner_node)
	if manager != null:
		manager.call("play_bgm" if music else "play_sfx", key)


static func mute_button(owner_node: Node) -> Button:
	var button := Button.new()
	var manager := audio(owner_node)
	button.disabled = manager == null
	button.text = "音效：关" if manager == null or bool(manager.call("is_muted")) else "音效：开"
	button.pressed.connect(func() -> void:
		var muted := not bool(manager.call("is_muted"))
		manager.call("set_muted", muted)
		button.text = "音效：关" if muted else "音效：开"
	)
	return button


static func card_rank(value_score_or_value: int) -> Dictionary:
	for tier: Array in [[60, "S", "#ffcf53"], [45, "A", "#dd98ff"], [30, "B", "#77caff"], [15, "C", "#85deb5"], [-2147483648, "D", "#dac8bc"]]:
		if value_score_or_value >= int(tier[0]):
			return {"grade": str(tier[1]), "color": Color(str(tier[2]))}
	return {"grade": "D", "color": PAPER}


static func polarity_cn(pol: String) -> String:
	return str({"positive": "正向", "negative": "负面"}.get(pol, "混沌"))


static func category_cn(cat: String) -> String:
	return str({"stat": "数值", "effect": "效果", "mechanic": "机制", "meta": "场外"}.get(cat, "趣味"))


static func make_pill(text: String, bg: Color, fg: Color) -> PanelContainer:
	var pill := PanelContainer.new()
	var style := box(bg, fg.darkened(0.3), 3)
	style.set_corner_radius_all(12)
	style.set_border_width_all(1)
	style.shadow_size = 0
	style.content_margin_left = 8
	style.content_margin_right = 8
	pill.add_theme_stylebox_override("panel", style)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", fg)
	pill.add_child(label)
	return pill


static func shadow(actor: Node2D, radius: float, y: float = 6.0) -> void:
	var oval := Polygon2D.new()
	var points := PackedVector2Array()
	for i in range(32):
		points.append(Vector2.from_angle(TAU * i / 32.0) * Vector2(radius, radius * 0.32))
	oval.polygon = points
	oval.color = Color(0.06, 0.025, 0.02, 0.42)
	oval.position.y = y
	oval.show_behind_parent = true
	actor.add_child(oval)
