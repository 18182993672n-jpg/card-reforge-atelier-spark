extends RefCounted

const HUB = Vector2(1650, 426)
const BRASS = Color("#d58a36")
const GOLD = Color("#ffda89")
const DARK = Color("#291522")

func draw(c, charge: float, t: float):
	var amount = clampf(charge, 0.0, 1.0)
	var ready = amount >= 1.0
	c.draw_circle(HUB, 71, DARK)
	c.draw_circle(HUB, 68, Color("#82502c"))
	c.draw_circle(HUB, 65, BRASS)
	c.draw_circle(HUB, 61, Color("#59332b"))
	c.draw_circle(HUB, 56, Color("#311b25"))
	c.draw_circle(HUB + Vector2(0, -2), 51, Color("#442528"))
	c.draw_circle(HUB + Vector2(0, -6), 42, Color("#522c28"))
	c.draw_arc(HUB, 64, PI, TAU, 48, GOLD, 2, true)
	c.draw_arc(HUB, 57, 0.12, PI - 0.12, 40, BRASS, 1, true)
	c.draw_arc(HUB, 50, 0, TAU, 80, Color("#78442d"), 1, true)
	for i in range(32):
		var axis = Vector2.from_angle(i * TAU / 32.0)
		var major = i % 4 == 0
		var inner = HUB + axis * (53 if major else 58)
		c.draw_line(inner, HUB + axis * 60, GOLD if major else BRASS, 2)
		if major:
			c.draw_rect(Rect2(inner.round() - Vector2.ONE, Vector2(3, 3)), BRASS)
	var start = -PI * 0.5
	c.draw_arc(HUB, 68, 0, TAU, 96, Color("#422933"), 3, true)
	if amount > 0.0:
		var end = start + TAU * amount
		c.draw_arc(HUB, 68, start, end, 96, BRASS, 5, true)
		c.draw_arc(HUB, 69, start, end, 96, GOLD, 2, true)
		var tip = HUB + Vector2.from_angle(end) * 68
		c.draw_rect(Rect2(tip.round() - Vector2(2, 2), Vector2(4, 4)), Color("#fff4cf"))
	var lift = roundf(sin(t * 4.0) * 2.0) if ready else 0.0
	for i in [-1, 1, 0]:
		var middle = i == 0
		var center = HUB + Vector2(i * 16, lift + (0 if middle else 5))
		var tilt = start + i * 0.49
		var scale_card = Vector2(1.85, 1.62) if middle else Vector2(1.65, 1.48)
		c.draw_set_transform(center + Vector2(2, 3), tilt, scale_card)
		c.draw_rect(Rect2(-12, -8, 24, 16), Color(DARK, 0.65))
		c.draw_set_transform(center, tilt, scale_card)
		_card(c, GOLD if middle else BRASS)
	c.draw_set_transform(Vector2.ZERO)
	for i in range(12):
		var phase = fposmod(t * (0.55 + (i % 3) * 0.17) + i * 0.37, 1.0)
		var axis = Vector2.from_angle(i * 2.39996 + phase * 0.35)
		var spot = (HUB + axis * (39 + 35 * phase)).round()
		var flare = sin(phase * PI) * (0.95 if ready else 0.4)
		c.draw_rect(Rect2(spot, Vector2(2, 2)), Color(GOLD, flare))
		if i % 3 == 0:
			c.draw_line(spot + Vector2(-2, 1), spot + Vector2(4, 1), Color(BRASS, flare))
			c.draw_line(spot + Vector2(1, -2), spot + Vector2(1, 4), Color(BRASS, flare))
	var caption = "Q 飞牌" if ready else "%d%%" % floori(amount * 100.0)
	c.label(1579, 517, 142, caption, 20, GOLD if ready else Color("#dfac79"), 1)

func bolt(c, p: Vector2, angle: float, t: float, strong: bool, echo=false, meteor=false):
	var light = Color("#ffcf66") if strong else Color("#53f8db")
	if echo: light=Color("c8a2ff")
	if meteor: light=Color("fff6b0")
	var stretch = Vector2(38.0 / 24.0, 1.5) if strong else Vector2.ONE
	c.draw_set_transform(p, angle, stretch)
	if meteor:
		for j in 3:
			var dx=fposmod(t*75+j*21,61)
			var tip=Vector2(-11-dx,(j-1)*9)
			c.star(tip,5.0-dx*0.05,Color(light,1.0-dx/61))
			c.draw_line(tip,tip-Vector2(17,0),Color(light,0.5-dx/125),1.3)
	for i in range(7):
		var phase = fposmod(t * (7.0 + i * 0.4) + i * 0.29, 1.0)
		var y = (i - 3) * 2.5
		var head = Vector2(-8.0 - phase * 25.0, y)
		var tail = head - Vector2(13.0 + phase * 21.0, y * 0.22)
		var opacity = (1.0 - phase) * 0.72
		c.draw_line(tail, head, Color(light, opacity * 0.23), 3)
		c.draw_line(tail.lerp(head, 0.38), head, Color(light, opacity), 1)
		c.draw_rect(Rect2(tail.round(), Vector2.ONE), Color(light, opacity * 0.7))
	for i in range(3):
		var spread = float(3 - i)
		var halo = PackedVector2Array([
			Vector2(-27 - spread * 3, 0), Vector2(-10, -8 - spread),
			Vector2(9, -8 - spread), Vector2(14 + spread, 0),
			Vector2(9, 8 + spread), Vector2(-10, 8 + spread)
		])
		c.draw_colored_polygon(halo, Color(light, 0.12))
	_card(c, light)
	c.draw_line(Vector2(11, -3), Vector2(11, 3), light.lightened(0.75), 2)
	c.draw_set_transform(Vector2.ZERO)

func _card(c, light: Color):
	var edge = PackedVector2Array([
		Vector2(-12, -5), Vector2(-9, -8), Vector2(9, -8), Vector2(12, -5),
		Vector2(12, 5), Vector2(9, 8), Vector2(-9, 8), Vector2(-12, 5)
	])
	c.draw_colored_polygon(edge, light.darkened(0.27))
	c.draw_colored_polygon(PackedVector2Array([
		Vector2(-10, -4), Vector2(-8, -6), Vector2(8, -6), Vector2(10, -4),
		Vector2(10, 4), Vector2(8, 6), Vector2(-8, 6), Vector2(-10, 4)
	]), light.darkened(0.76))
	c.draw_line(Vector2(-9, -7), Vector2(9, -7), light.lightened(0.52), 1)
	c.draw_line(Vector2(-9, 7), Vector2(9, 7), light.darkened(0.17), 1)
	var rune = PackedVector2Array([
		Vector2(-6, 0), Vector2(0, -4), Vector2(6, 0), Vector2(0, 4), Vector2(-6, 0)
	])
	c.draw_polyline(rune, light, 1)
	c.draw_rect(Rect2(-1, -1, 2, 2), light.lightened(0.65))
	for x in [-9, 8]:
		c.draw_rect(Rect2(x, -3, 1, 1), light)
		c.draw_rect(Rect2(x, 2, 1, 1), light)
		c.draw_line(Vector2(x, -1), Vector2(x, 1), light.darkened(0.24), 1)