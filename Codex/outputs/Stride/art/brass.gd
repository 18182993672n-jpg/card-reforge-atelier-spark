extends RefCounted


func header(c):
	_wood(c, Rect2(0, 0, 1800, 84), 2, Color("39231d"), 12.0)
	c.draw_rect(Rect2(0, 0, 1800, 3), Color("120e0e"))
	c.draw_line(Vector2(0, 5), Vector2(1800, 5), Color("694433"), 2.0)
	c.draw_rect(Rect2(0, 76, 1800, 8), Color("150e0e"))
	c.draw_line(Vector2(0, 80), Vector2(1800, 80), Color("77513c"), 1.0)
	_iron(c, Rect2(2, 3, 33, 73))
	_jewel(c, Vector2(19, 38), 0.55, Color("9cbbd8"))
	_plate(c, Rect2(338, 4, 310, 72), 6, Color("241b20"), Color("6d4431"))
	_bolt(c, Vector2(355, 38), 3.0)
	_bolt(c, Vector2(631, 38), 3.0)
	for x in [338, 623]:
		_iron(c, Rect2(x, 3, 26, 22))
		_iron(c, Rect2(x, 54, 26, 22))
	_type(c, 364, 38, 258, "制卡器", 49, Color("ffe4a1"), 1, c.serif)

	_plate(c, Rect2(1054, 4, 665, 71), 5, Color("19161b"), Color("50362e"))
	for x in [1275, 1391, 1500]:
		c.draw_line(Vector2(x, 15), Vector2(x, 65), Color("100e10"), 2.0)
		c.draw_line(Vector2(x + 2, 16), Vector2(x + 2, 64), Color("332629"), 1.0)
	_coin(c, Vector2(1093, 40), 17.5)
	_type(c, 1119, 40, 149, _amount(int(c.db.s.gold)), 22, Color("ffe6ad"), 0)
	_paper(c, Vector2(1311, 38))
	_type(c, 1337, 40, 46, str(c.db.s.cards.size()), 22, Color("ffe6ad"), 0)
	_jewel(c, Vector2(1429, 39), 1.0, Color("db98ec"))
	_type(c, 1451, 40, 44, str(c.db.s.dust), 22, Color("ffe6ad"), 0)

	var bag = Rect2(1516, 14, 184, 53)
	_button(c, bag, bag.has_point(c.mouse))
	_satchel(c, Vector2(1557, 39))
	_type(c, 1592, 40, 86, "仓库", 24, Color("ffe2a5"), 1, c.serif)
	c.hit(1516, 14, 184, 53, "bag")

	var close = Rect2(1720, 3, 77, 74)
	_plate(c, close, 6, Color("432920") if close.has_point(c.mouse) else Color("251e21"), Color("78553d"))
	for p in [Vector2(1728, 11), Vector2(1789, 11), Vector2(1728, 69), Vector2(1789, 69)]:
		_bolt(c, p, 2.4)
	for arm in [Vector2(17, 17), Vector2(-17, 17)]:
		var p = Vector2(1759, 39)
		c.draw_line(p - arm + Vector2(1, 2), p + arm + Vector2(1, 2), Color("0d090a"), 8.0, true)
		c.draw_line(p - arm, p + arm, Color("ad722d"), 5.0, true)
		c.draw_line(p - arm - Vector2(0, 1), p + arm - Vector2(0, 1), Color("ffdfa0"), 2.0, true)
	c.hit(1720, 3, 77, 74, "close")


func purchase(c):
	var gold = int(c.db.s.gold)
	var prices = [
		int(c.db.rules.blanks["3"]),
		int(c.db.rules.blanks["5"]),
		int(c.db.rules.blanks["8"])
	]
	_wood(c, Rect2(0, 84, 1800, 726), 7, Color("2a1918"), 97.0)
	_glow(c, Vector2(900, 450), Vector2(889, 353), Color("b36e3d"), 0.34)
	c.draw_rect(Rect2(0, 84, 1800, 4), Color("120d0e"))
	_desk(c)
	_type(c, 655, 139, 490, "选购卡胚", 41, Color("ffdda1"), 1, c.serif)
	_flourish(c, Vector2(760, 141), -1.0, Color("be8650"))
	_flourish(c, Vector2(1040, 141), 1.0, Color("be8650"))

	var slots = [3, 5, 8]
	var names = ["苍林之叶", "曜日之冕", "晶月之弦"]
	var tones = [Color("32735c"), Color("9e5526"), Color("704e98")]
	var lights = [Color("b1ec9f"), Color("ffe2a0"), Color("e1baff")]
	var over_short = false
	var short_count = 0
	for i in range(3):
		var x = 416.0 + 484.0 * i
		var bob = sin(float(c.t) * 1.8 + i * 1.35) * 2.8
		var card = Rect2(x - 137.0, 214.0 + bob, 274, 374)
		var button = Rect2(x - 115.0, 675, 230, 55)
		var over = card.grow(3).has_point(c.mouse) or button.has_point(c.mouse)
		var short_gold = gold < prices[i]
		if short_gold:
			short_count += 1
			over_short = over_short or over
		_card(c, card, i, tones[i], lights[i], over)
		_type(c, x - 138, 611, 276, names[i]+" · "+c.db.rules.dungeon.styles[str(slots[i])].name, 25, Color("f5d8a5"), 1, c.serif)
		_diamond(c, Vector2(x - 121, 648), Vector2(7, 9), Color("36221e"), Color("c58d52"))
		_type(c, x - 106, 648, 69, "%d 槽" % slots[i], 19, Color("e9c697"), 0)
		c.draw_line(Vector2(x - 40, 640), Vector2(x - 40, 657), Color("a26c46"), 1.0)
		_coin(c, Vector2(x - 18, 648), 10.0)
		var price_color = Color("ffa482") if short_gold else Color("ffdf9d")
		_type(c, x - 1, 648, 150, _amount(prices[i]), 20, price_color, 0)
		_button(c, button, over)
		_type(c, x - 89, 702, 178, ("还差 %d 金币"%(prices[i]-gold)) if short_gold else "购买", 23, Color("ffad96") if short_gold else Color("ffe2a5"), 1, c.serif)
		c.hit(card.position.x, card.position.y, card.size.x, card.size.y, "buy", slots[i])
		c.hit(button.position.x, button.position.y, button.size.x, button.size.y, "buy", slots[i])

	var note = "疾风减冷却 · 回响弹射 · 破阵叠伤"
	var note_color = Color("d5ad85")
	if over_short:
		note = "当前金币不足以购买这张卡胚"
		note_color = Color("ffb291")
	elif short_count == 3:
		note = "当前金币不足以购买卡胚"
		note_color = Color("ffb291")
	elif short_count > 0:
		note = "当前金币不足以购买部分卡胚"
		note_color = Color("edba97")
	_type(c, 560, 777, 680, note, 19, note_color, 1)
	c.draw_line(Vector2(492, 777), Vector2(703, 777), Color("72503a"), 1.0)
	c.draw_line(Vector2(1097, 777), Vector2(1308, 777), Color("72503a"), 1.0)
	for x in [706, 1094]:
		_diamond(c, Vector2(x, 777), Vector2(3, 3), Color("bd8856"), Color("bd8856"))


func _amount(value: int) -> String:
	var digits = str(value).trim_prefix("-")
	var result = ""
	for i in range(digits.length()):
		if i > 0 and (digits.length() - i) % 3 == 0:
			result += ","
		result += digits[i]
	return "-" + result if value < 0 else result


func _type(c, x, y, w, value, size, ink, align, font = null):
	c.label(x + 1, y + 2, w, value, size, Color("170d0d"), align, font)
	c.label(x, y, w, value, size, ink, align, font)


func _noise(i: float) -> float:
	return fposmod(sin(i * 127.1 + 35.7) * 43758.5453, 1.0)


func _alpha(ink: Color, opacity: float) -> Color:
	return Color(ink.r, ink.g, ink.b, opacity)


func _poly(c, points, ink: Color):
	c.draw_colored_polygon(PackedVector2Array(points), ink)


func _edge(c, points, ink: Color, width: float):
	var path = PackedVector2Array(points)
	path.append(path[0])
	c.draw_polyline(path, ink, width, true)


func _cut(r: Rect2, k: float) -> Array:
	var p = r.position
	var q = r.end
	return [
		p + Vector2(k, 0), Vector2(q.x - k, p.y), Vector2(q.x, p.y + k),
		q - Vector2(0, k), q - Vector2(k, 0), Vector2(p.x + k, q.y),
		Vector2(p.x, q.y - k), p + Vector2(0, k)
	]


func _plate(c, r: Rect2, cut: float, fill: Color, trim: Color):
	var outer = _cut(r, cut)
	var inner = _cut(r.grow(-3), maxf(2, cut - 2))
	_poly(c, outer, Color("140e0e"))
	_poly(c, _cut(r.grow(-1), cut), trim.darkened(0.42))
	c.draw_polygon(PackedVector2Array(inner), PackedColorArray([
		fill.lightened(0.12), fill.lightened(0.12), fill.lightened(0.06),
		fill.darkened(0.30), fill.darkened(0.34), fill.darkened(0.34),
		fill.darkened(0.19), fill.lightened(0.06)
	]))
	c.draw_polyline(PackedVector2Array([outer[7], outer[0], outer[1], outer[2]]), trim, 1.35, true)
	c.draw_polyline(PackedVector2Array([inner[3], inner[4], inner[5], inner[6]]), trim.darkened(0.2), 1.1, true)


func _wood(c, r: Rect2, rows: int, base: Color, seed: float):
	var h = r.size.y / rows
	for row in range(rows):
		var y = r.position.y + row * h
		var key = seed + row * 53.0
		var b = base.lightened(0.018 + _noise(key) * 0.038)
		var plank = [Vector2(r.position.x, y), Vector2(r.end.x, y),
			Vector2(r.end.x, y + h), Vector2(r.position.x, y + h)]
		c.draw_polygon(PackedVector2Array(plank), PackedColorArray([
			b.lightened(0.055), b.lightened(0.032), b.darkened(0.43), b.darkened(0.46)
		]))
		var knot = r.position.x + r.size.x * (0.16 + 0.7 * _noise(key + 2))
		for j in range(19):
			var salt = key + j * 7.8
			var y0 = y + 5 + _noise(salt) * (h - 10)
			var start = r.position.x + _noise(salt + 1) * r.size.x * 0.8
			var end = minf(start + (0.1 + _noise(salt + 2) * 0.6) * r.size.x, r.end.x)
			var trace = PackedVector2Array()
			for step in range(22):
				var x = lerpf(start, end, step / 21.0)
				var swell = exp(-pow((x - knot) / 105.0, 2.0))
				var wave = sin(x * 0.037 + salt) * 0.9 + swell * sin(j * 1.9) * 5.2
				trace.append(Vector2(x, clampf(y0 + wave, y + 4, y + h - 3)))
			var grain = Color(0.70, 0.36, 0.24, 0.10) if j % 3 == 0 else Color(0.04, 0.02, 0.028, 0.27)
			c.draw_polyline(trace, grain, 1.0 + _noise(salt + 3) * 1.1, true)
		for j in range(5):
			var p = Vector2(knot + j * 2, y + h * 0.55)
			var trace = PackedVector2Array()
			for step in range(23):
				var a = TAU * step / 22.0
				trace.append(p + Vector2(cos(a) * (17 + j * 12), sin(a) * (2.3 + j * 1.6)))
			c.draw_polyline(trace, Color(0.10, 0.048, 0.044, 0.45), 1.1, true)
		c.draw_rect(Rect2(r.position.x, y, r.size.x, 2), Color("160e0e"))
		c.draw_rect(Rect2(r.position.x, y + 2, r.size.x, 1), _alpha(b.lightened(0.14), 0.63))


func _bolt(c, p: Vector2, radius: float):
	c.draw_circle(p + Vector2(0.7, 1.1), radius + 1.3, Color("120c0d"))
	c.draw_circle(p, radius, Color("795238"))
	c.draw_circle(p - Vector2(0.4, 0.6), radius * 0.66, Color("b38554"))
	c.draw_circle(p - Vector2(radius * 0.28, radius * 0.39), maxf(radius * 0.24, 0.65), Color("ffcf95"))
	c.draw_line(p + Vector2(-0.8, 0.6), p + Vector2(1.0, -0.6), Color("51392e"), 0.85, true)


func _iron(c, r: Rect2):
	_plate(c, r, 5, Color("2c2d38"), Color("776456"))
	for shift in [6.0, r.size.y - 6.0]:
		_bolt(c, r.position + Vector2(6.5, shift), 1.9)
		_bolt(c, r.position + Vector2(r.size.x - 6, shift), 1.7)


func _diamond(c, p: Vector2, radius: Vector2, fill: Color, border: Color):
	var points = [p - Vector2(0, radius.y), p + Vector2(radius.x, 0),
		p + Vector2(0, radius.y), p - Vector2(radius.x, 0)]
	_poly(c, points, fill)
	_edge(c, points, border, 1.0)


func _star(c, p: Vector2, radius: float, ink: Color, squeeze: float = 1.0):
	var points = []
	for i in range(8):
		var a = i * TAU / 8.0
		var arm = radius if i % 2 == 0 else radius * 0.24
		points.append(p + Vector2(cos(a) * squeeze, sin(a)) * arm)
	_poly(c, points, ink)


func _coin(c, p: Vector2, radius: float):
	c.draw_circle(p + Vector2(1, 2), radius + 1, Color("130c0a"))
	c.draw_circle(p, radius, Color("975120"))
	c.draw_circle(p - Vector2(0.6, 0.7), radius * 0.89, Color("ffc15a"))
	c.draw_circle(p, radius * 0.72, Color("ac631e"))
	c.draw_circle(p + Vector2(0.3, 0.7), radius * 0.60, Color("de8b2c"))
	c.draw_arc(p, radius * 0.88, PI * 0.93, PI * 1.80, 16, Color("fff0ac"), maxf(1.0, radius * 0.10), true)
	for i in range(12):
		var v = Vector2.from_angle(i * TAU / 12.0)
		c.draw_line(p + v * radius * 0.77, p + v * radius * 0.87, Color("af6823"), 1.0, true)
	_diamond(c, p + Vector2(0.7, 1.0), Vector2(radius * 0.30, radius * 0.46), Color("bd7123"), Color("ffe090"))
	_star(c, p, radius * 0.32, Color("ffdb81"), 0.74)


func _paper(c, p: Vector2):
	_plate(c, Rect2(p - Vector2(15, 21), Vector2(30, 46)), 3, Color("ac8e75"), Color("392822"))
	var r = Rect2(p - Vector2(14, 21), Vector2(27, 42))
	_poly(c, _cut(r, 3), Color("e7d2ba"))
	_edge(c, _cut(r.grow(-2), 2), Color("ffecd2"), 1.1)
	_edge(c, _cut(r.grow(-4), 1), Color("c8ad91"), 0.8)
	_diamond(c, p - Vector2(0, 7), Vector2(6, 7), Color("dfc7aa"), Color("ceb093"))
	_star(c, p - Vector2(0, 7), 3.6, Color("f7e5ca"))


func _jewel(c, p: Vector2, s: float, light: Color):
	var top = p + Vector2(-2, -16) * s
	var left = p + Vector2(-11, -3) * s
	var right = p + Vector2(11, -4) * s
	var bottom = p + Vector2(2, 15) * s
	var mid = p + Vector2(-2, -1) * s
	var points = [top, right, bottom, left]
	_edge(c, points, Color("130d15"), 4.0 * s)
	_poly(c, [top, mid, left], light)
	_poly(c, [top, right, mid], light.darkened(0.33))
	_poly(c, [mid, right, bottom], light.darkened(0.69))
	_poly(c, [left, mid, bottom], light.darkened(0.20))
	_edge(c, points, light.darkened(0.44), 1.0)
	_star(c, mid, 7.7 * s, light.lightened(0.62), 0.67)


func _satchel(c, p: Vector2):
	var skin = [p + Vector2(-8, -11), p + Vector2(7, -11), p + Vector2(14, -3),
		p + Vector2(17, 10), p + Vector2(13, 15), p + Vector2(-12, 15),
		p + Vector2(-17, 10), p + Vector2(-15, 0)]
	_poly(c, skin, Color("ac592a"))
	_edge(c, skin, Color("1a0e0c"), 3.1)
	_poly(c, [p + Vector2(-8, -9), p + Vector2(-2, -8), p + Vector2(-4, 1),
		p + Vector2(-11, 11), p + Vector2(-14, 7), p + Vector2(-11, -2)], Color("dd9145"))
	var neck = [p + Vector2(-8, -10), p + Vector2(-10, -16), p + Vector2(-5, -19),
		p + Vector2(0, -16), p + Vector2(5, -18), p + Vector2(10, -15), p + Vector2(7, -10)]
	_poly(c, neck, Color("a64c37"))
	_edge(c, neck, Color("2b1714"), 1.7)
	c.draw_line(p + Vector2(-8, -9), p + Vector2(7, -9), Color("ffcc78"), 2.5, true)
	c.draw_polyline(PackedVector2Array([p + Vector2(0, -9), p + Vector2(5, -3), p + Vector2(6, 5)]), Color("f2ba64"), 1.6, true)
	for i in range(5):
		c.draw_line(p + Vector2(-9 + i * 4, 11), p + Vector2(-8 + i * 4, 13), Color("efab59"), 1.0, true)


func _button(c, r: Rect2, over: bool):
	_poly(c, _cut(Rect2(r.position + Vector2(0, 4), r.size), 6), Color("110c0d"))
	var brass = Color("e9b86a") if over else Color("bf884e")
	_plate(c, r, 8, Color("542c21") if over else Color("3c2522"), brass)
	_edge(c, _cut(r.grow(-5), 4), Color("986439") if over else Color("71482e"), 1.0)
	for i in range(5):
		var y = r.position.y + 8 + i * (r.size.y - 16) / 5.0
		var x = r.position.x + 12 + _noise(i + 40.0) * 15
		c.draw_polyline(PackedVector2Array([Vector2(x, y), Vector2(x + r.size.x * 0.24, y + 1),
			Vector2(r.end.x - 34, y - 1), Vector2(r.end.x - 12, y + 1)]),
			Color(0.88, 0.44, 0.26, 0.09), 1.1, true)
	for x in [r.position.x + 8, r.end.x - 8]:
		for y in [r.position.y + 8, r.end.y - 8]:
			_bolt(c, Vector2(x, y), 2.0)


func _ellipse(c, p: Vector2, radius: Vector2, ink: Color):
	var contour = PackedVector2Array()
	for i in range(48):
		contour.append(p + Vector2.from_angle(i * TAU / 48.0) * radius)
	c.draw_colored_polygon(contour, ink)


func _glow(c, p: Vector2, radius: Vector2, ink: Color, strength: float):
	for i in range(18):
		var u = i / 18.0
		_ellipse(c, p, radius * (1.0 - u * 0.93), _alpha(ink, strength * (0.029 + u * 0.079)))


func _desk(c):
	var r = Rect2(111, 180, 1578, 566)
	for i in range(8):
		_poly(c, _cut(Rect2(r.position + Vector2(0, 9), r.size).grow(14 - i * 1.6), 58),
			Color(0.03, 0.017, 0.025, 0.075))
	_poly(c, _cut(Rect2(r.position + Vector2(0, 8), r.size), 53), Color("1e1214"))
	_poly(c, _cut(r, 52), Color("624033"))
	_edge(c, _cut(r, 52), Color("25191b"), 2.3)
	_edge(c, _cut(r.grow(-4), 49), Color("987053"), 1.2)
	var inner = r.grow(-10)
	c.draw_polygon(PackedVector2Array(_cut(inner, 46)), PackedColorArray([
		Color("59392e"), Color("634134"), Color("462d29"), Color("382524"),
		Color("342222"), Color("422b26"), Color("3b2726"), Color("472e2a")
	]))
	_glow(c, Vector2(900, 461), Vector2(742, 272), Color("de9e60"), 0.39)
	_glow(c, Vector2(888, 418), Vector2(478, 219), Color("f7b574"), 0.15)
	for i in range(710):
		var x = lerpf(r.position.x + 30, r.end.x - 30, _noise(i * 2.03))
		var y = lerpf(r.position.y + 27, r.end.y - 25, _noise(i * 2.03 + 1))
		var p = Vector2(x, y)
		var shade = Color(0.91, 0.61, 0.43, 0.08) if i % 3 == 0 else Color(0.12, 0.063, 0.06, 0.15)
		c.draw_line(p, p + Vector2(1.0 + 3.2 * _noise(i + 4), -0.9), shade, 1.0, true)
	var seam = _cut(r.grow(-16), 43)
	_edge(c, seam, Color("2d1d1e"), 2.2)
	for j in range(seam.size()):
		var a = seam[j]
		var b = seam[(j + 1) % seam.size()]
		var count = maxi(1, roundi(a.distance_to(b) / 11.0))
		var dir = a.direction_to(b)
		for i in range(count):
			var p = a.lerp(b, (i + 0.5) / count)
			var thread = dir.rotated(0.23) * 2.5
			c.draw_line(p - thread + Vector2(0, 1), p + thread + Vector2(0, 1), Color("221619"), 2.0, true)
			c.draw_line(p - thread, p + thread, Color("a37250"), 1.15, true)
	for x in [153, 1647]:
		for y in [222, 704]:
			_bolt(c, Vector2(x, y), 4.5)


func _flourish(c, p: Vector2, sign_x: float, ink: Color):
	var trace = PackedVector2Array()
	for i in range(38):
		var t = i / 37.0
		trace.append(p + Vector2(sign_x * 125.0 * t, sin(t * TAU) * 8.0 * (1.0 - t)))
	c.draw_polyline(trace, Color("2a1817"), 3.4, true)
	c.draw_polyline(trace, ink, 1.2, true)
	_diamond(c, p, Vector2(4, 6), ink, ink.lightened(0.24))
	_scroll(c, p + Vector2(sign_x * 47, -2), Vector2(sign_x * 19, 6), ink.darkened(0.14))


func _scroll(c, p: Vector2, scale: Vector2, ink: Color):
	var trace = PackedVector2Array()
	for i in range(38):
		var t = i / 37.0
		var a = t * TAU * 1.14
		trace.append(p + Vector2(cos(a), sin(a)) * scale * (1.0 - t * 0.94))
	c.draw_polyline(trace, Color("21151b"), 3.0, true)
	c.draw_polyline(trace, ink, 1.1, true)
	c.draw_circle(trace[trace.size() - 1], 1.25, ink.lightened(0.3))


func _card(c, r: Rect2, kind: int, tone: Color, light: Color, over: bool):
	var p = r.get_center() - Vector2(0, 8)
	_glow(c, p + Vector2(0, 10), Vector2(183, 206), tone.lightened(0.16), 0.39 if over else 0.23)
	for i in range(6):
		var shadow = Rect2(r.position + Vector2(8, 14), r.size).grow(11.0 - i * 1.9)
		_poly(c, _cut(shadow, 20), Color(0.037, 0.019, 0.027, 0.11))
	var copper = Color("cf9860").lerp(light, 0.16)
	var bright = copper.lightened(0.40 if over else 0.25)
	_plate(c, Rect2(r.position + Vector2(4, 8), r.size), 19, Color("41251e"), copper.darkened(0.23))
	_plate(c, r, 19, Color("704026"), bright)
	for i in range(4):
		var inset = 4.0 + i * 2.8
		_edge(c, _cut(r.grow(-inset), 16 - i * 2), [copper, Color("311a1c"), bright, Color("422426")][i], 1.2)
	var field = r.grow(-15)
	_poly(c, _cut(field, 10), tone.darkened(0.80))
	_edge(c, _cut(field, 10), copper.darkened(0.26), 1.5)
	_glow(c, p, Vector2(119, 153), tone.lightened(0.08), 0.58)
	for i in range(160):
		var key = kind * 213.0 + i * 5.07
		var q = field.position + Vector2(11 + _noise(key) * (field.size.x - 22),
			10 + _noise(key + 1) * (field.size.y - 20))
		var size = 0.5 + _noise(key + 2) * 1.25
		c.draw_circle(q, size, _alpha(light, 0.06 + _noise(key + 3) * 0.22))
	for i in [-1.0, 1.0]:
		for j in [-1.0, 1.0]:
			var corner = r.get_center() + Vector2(i * 113, j * 163)
			_filigree(c, corner, Vector2(-i, -j), copper, light)
		var q = p + Vector2(0, i * 128)
		_diamond(c, q, Vector2(15, 20), tone.darkened(0.51), copper)
		_diamond(c, q, Vector2(11, 15), tone.darkened(0.29), bright)
		_star(c, q, 9.5, light, 0.7)
		for j in [-1.0, 1.0]:
			_scroll(c, q + Vector2(j * 42, i * 8), Vector2(-j * 25, i * 8), copper)
	for x in [r.position.x + 13, r.end.x - 13]:
		for y in [r.position.y + 15, r.end.y - 15]:
			_bolt(c, Vector2(x, y), 2.05)

	_sigil(c, p, kind, tone, light, copper)
	match kind:
		0:
			_forest(c, p, tone, light)
		1:
			_sun(c, p, tone, light)
		2:
			_moon(c, p, tone, light)


func _filigree(c, p: Vector2, mirror: Vector2, metal: Color, light: Color):
	var trace = PackedVector2Array()
	for i in range(27):
		var a = i * PI / 52.0
		trace.append(p + Vector2((1.0 - cos(a)) * 66.0, (1.0 - sin(a)) * 68.0) * mirror)
	c.draw_polyline(trace, Color("27171d"), 4.6, true)
	c.draw_polyline(trace, metal, 2.0, true)
	for i in range(1, 7):
		var a = i * PI / 16.0
		var q = p + Vector2((1.0 - cos(a)) * 66.0, (1.0 - sin(a)) * 68.0) * mirror
		var v = (Vector2(cos(a), sin(a)) * mirror).normalized()
		_leaf(c, q, v, 9 + i % 3 * 2, 2.6, metal.darkened(0.46), metal, light.darkened(0.28))
	_scroll(c, p + Vector2(22, 13) * mirror, Vector2(18, 8) * mirror, metal)
	_scroll(c, p + Vector2(11, 31) * mirror, Vector2(9, 20) * mirror, metal)
	_diamond(c, p + Vector2(5, 5) * mirror, Vector2(4, 5), light.darkened(0.22), metal)


func _sigil(c, p: Vector2, kind: int, tone: Color, light: Color, metal: Color):
	_glow(c, p, Vector2(101, 104), tone, 0.49)
	for r in [103.0, 99.0, 91.5, 82.0, 77.0]:
		var ink = metal if r == 99.0 or r == 82.0 else _alpha(light, 0.34)
		c.draw_arc(p, r, 0.0, TAU, 96, ink, 1.1, true)
	var sides = [8, 12, 6][kind]
	for j in range(2):
		var trace = PackedVector2Array()
		for i in range(sides + 1):
			var a = i * TAU / sides + j * PI / sides - PI * 0.5
			trace.append(p + Vector2.from_angle(a) * (76.0 - j * 4.5))
		c.draw_polyline(trace, _alpha(light, 0.27), 1.0, true)
	if kind == 2:
		for sign_x in [-1, 1]:
			c.draw_arc(p + Vector2(sign_x * 15, 0), 59, 0, TAU, 64, _alpha(light, 0.28), 1.0, true)
	for i in range(48):
		var a = i * TAU / 48.0
		var u = Vector2.from_angle(a)
		var q = p + u * 95.3
		if i % 6 == 0:
			_diamond(c, q, Vector2(3, 4), tone.darkened(0.28), light)
		elif i % 2 == 0:
			var tangent = u.orthogonal()
			c.draw_polyline(PackedVector2Array([q - u * 1.7 - tangent * 2.0,
				q + u * 2.5, q - u * 1.7 + tangent * 2.0]), _alpha(light, 0.63), 1.0, true)
		else:
			c.draw_circle(q, 0.9, metal)
	for i in range(sides):
		var a = i * TAU / sides - PI * 0.5
		var u = Vector2.from_angle(a)
		_star(c, p + u * 85, 3.3 if i % 2 else 5.5, _alpha(light, 0.69), 0.71)


func _leaf(c, p: Vector2, dir: Vector2, length: float, width: float, shade: Color, face: Color, vein: Color):
	var side = dir.orthogonal()
	var top = []
	var bottom = []
	var spine = PackedVector2Array()
	for i in range(13):
		var t = i / 12.0
		var q = p + dir * length * t + side * sin(t * PI) * width * 0.35
		var s = pow(maxf(0.0, sin(PI * t)), 0.88) * width
		var tooth = 1.0 if i % 2 == 0 else 0.88
		spine.append(q)
		top.append(q - side * s * tooth)
		bottom.append(q + side * s * 0.81 * tooth)
	var silhouette = top.duplicate()
	for i in range(11, 0, -1):
		silhouette.append(bottom[i])
	_poly(c, silhouette, shade)
	var half = top.duplicate()
	for i in range(11, 0, -1):
		half.append(spine[i])
	_poly(c, half, face)
	_edge(c, silhouette, shade.lerp(vein, 0.39), 0.85)
	c.draw_polyline(spine, vein, 0.85, true)
	if width > 4:
		for i in [2, 4, 6, 8]:
			c.draw_line(spine[i], top[i + 2], _alpha(vein, 0.59), 0.75, true)
			c.draw_line(spine[i], bottom[i + 2], _alpha(vein, 0.46), 0.75, true)


func _forest(c, p: Vector2, tone: Color, light: Color):
	var bark = Color("bd9a59")
	var stem = PackedVector2Array()
	for i in range(25):
		var t = i / 24.0
		stem.append(p + Vector2(-17 + 33 * t + sin(t * TAU) * 7, 68 - t * 127))
	c.draw_polyline(stem, Color("171e18"), 6.8, true)
	c.draw_polyline(stem, Color("77603c"), 3.9, true)
	c.draw_polyline(stem, bark, 1.35, true)
	for side in [-1.0, 1.0]:
		var root = PackedVector2Array([p + Vector2(-17, 67), p + Vector2(16 * side - 17, 58),
			p + Vector2(34 * side - 9, 48), p + Vector2(40 * side, 49)])
		c.draw_polyline(root, bark.darkened(0.18), 1.55, true)
		for j in range(5):
			var start = stem[3 + j * 4]
			var y = -16.0 - j * 3.0
			var extent = sin((j + 1) * PI / 6.5) * 37 + 7
			var bud = start + Vector2(side * extent, y)
			var twig = PackedVector2Array([start, start.lerp(bud, 0.52) + Vector2(0, 5), bud])
			c.draw_polyline(twig, Color("26251a"), 3.2, true)
			c.draw_polyline(twig, bark, 1.4, true)
			var direction = Vector2(side * (0.79 - j * 0.105), -0.70).normalized()
			var face = tone.lerp(light, 0.31 + (j % 3) * 0.14)
			_leaf(c, bud - direction * 10, direction, 17 + (4 - j) * 3.1, 6 + (4 - j) * 1.1,
				tone.darkened(0.19), face, light.lerp(bark, 0.27))
			var tip = start.lerp(bud, 0.60)
			_leaf(c, tip, Vector2(side * 0.16, -1).normalized(), 14.0, 3.8,
				tone.darkened(0.12), face.darkened(0.10), bark)
	_leaf(c, stem[23], Vector2(0.15, -1).normalized(), 15, 6, tone, light.darkened(0.23), light)
	for q in [Vector2(-62, 32), Vector2(57, 31), Vector2(-49, -49), Vector2(48, -41), Vector2(18, 62)]:
		_star(c, p + q, 5.3, light, 0.74)
		c.draw_circle(p + q + Vector2(4, -5), 1.4, bark)


func _sun(c, p: Vector2, tone: Color, light: Color):
	var burn = Color("be6d32")
	_glow(c, p, Vector2(79, 80), Color("fba052"), 0.69)
	for i in range(16):
		var a = i * TAU / 16.0 - PI * 0.5
		var u = Vector2.from_angle(a)
		var v = u.orthogonal()
		var large = i % 2 == 0
		var tip = p + u * (76.0 if large else 64.0) + v * (2.0 if large else 5.0)
		var root = p + u * 41
		var left = root - v * 6
		var right = root + v * 6
		var bend = p + u * 56 - v * 3
		_poly(c, [left, bend, tip, p + u * 57 + v * 5, right], tone.darkened(0.27))
		_poly(c, [left, bend, tip, root + v * 0.5], light.darkened(0.14 if large else 0.31))
		c.draw_polyline(PackedVector2Array([left, bend, tip]), light, 1.0, true)
		c.draw_line(tip, right, burn, 0.9, true)
	c.draw_circle(p, 46, Color("392221"))
	c.draw_circle(p, 43.5, burn)
	c.draw_arc(p, 43.4, 0, TAU, 64, light, 1.4, true)
	c.draw_circle(p, 38.2, Color("6b371f"))
	c.draw_circle(p, 32.5, Color("ca792e"))
	_glow(c, p - Vector2(3, 5), Vector2(31, 30), Color("fff3ad"), 0.95)
	for i in range(24):
		var u = Vector2.from_angle(i * TAU / 24.0)
		c.draw_line(p + u * 40, p + u * 42, light, 1.05, true)
	for a in [0.0, PI / 3.0]:
		var lines = []
		for i in range(3):
			lines.append(p + Vector2.from_angle(a + i * TAU / 3.0 - PI / 2) * 30)
		_edge(c, lines, Color("f2b55c"), 1.13)
	_star(c, p + Vector2(1, 1), 26.5, Color("87451e"))
	_star(c, p, 24, light, 0.92)
	_diamond(c, p, Vector2(6, 8), Color("fff2cb"), Color("efb257"))
	c.draw_arc(p, 34, PI * 0.88, PI * 1.58, 23, Color("fff0b0"), 1.65, true)


func _moon(c, p: Vector2, tone: Color, light: Color):
	_glow(c, p, Vector2(80, 80), Color("ad72e2"), 0.68)
	var center = p + Vector2(-7, 1)
	var tilt = -0.49
	var outer = []
	var inner = []
	for i in range(37):
		var a = -PI * 0.5 + PI * i / 36.0
		var y = sin(a) * 65
		outer.append(center + Vector2(-cos(a) * 66, y).rotated(tilt))
		inner.append(center + Vector2(-cos(a) * 19, y).rotated(tilt))
	for i in range(36):
		var q0 = outer[i]
		var q1 = outer[i + 1]
		var m0 = q0.lerp(inner[i], 0.53)
		var m1 = q1.lerp(inner[i + 1], 0.53)
		var tint = light.lerp(Color("fff0eb"), 0.28 + 0.14 * sin(i * 0.25))
		_poly(c, [q0, q1, m1, m0], tint)
		_poly(c, [m0, m1, inner[i + 1], inner[i]], tone.lerp(light, 0.48 + 0.13 * sin(i * 0.55)))
	c.draw_polyline(PackedVector2Array(outer), Color("fae2ff"), 1.7, true)
	c.draw_polyline(PackedVector2Array(inner), tone.lightened(0.21), 1.05, true)
	for i in range(19):
		var j = 4 + i * 28 / 19
		var q = outer[j].lerp(inner[j], 0.25 + _noise(i + 36) * 0.49)
		c.draw_circle(q, 0.9 + _noise(i + 16) * 2.25, _alpha(tone.darkened(0.24), 0.40))
		c.draw_arc(q - Vector2(0.5, 0.6), 1.7, PI, TAU - 0.6, 8, _alpha(light.lightened(0.4), 0.56), 0.8, true)
	_crystal(c, p + Vector2(19, 9), 1.0, 0.30, tone, light)
	_crystal(c, p + Vector2(49, 26), 0.51, 0.63, tone.darkened(0.10), light)
	_crystal(c, p + Vector2(3, 36), 0.46, -0.38, tone, light)
	for q in [Vector2(22, -57), Vector2(53, -36), Vector2(60, -6), Vector2(-31, 53), Vector2(-64, -19)]:
		_star(c, p + q, 6.2, light, 0.66)
		c.draw_circle(p + q + Vector2(6, -3), 1.25, light)


func _crystal(c, p: Vector2, s: float, tilt: float, tone: Color, light: Color):
	var points = []
	for q in [Vector2(-4, -49), Vector2(17, -25), Vector2(15, 26), Vector2(1, 43),
		Vector2(-15, 24), Vector2(-17, -27), Vector2(2, -19), Vector2(0, 30)]:
		points.append(p + (q * s).rotated(tilt))
	var shell = points.slice(0, 6)
	_poly(c, shell, tone.darkened(0.65))
	_edge(c, shell, Color("29192f"), 3.0 * s)
	_poly(c, [points[0], points[5], points[6]], light.lightened(0.35))
	_poly(c, [points[0], points[6], points[1]], tone.lerp(light, 0.47))
	_poly(c, [points[5], points[6], points[7], points[4]], tone.lerp(light, 0.31))
	_poly(c, [points[1], points[6], points[7], points[3], points[2]], tone.darkened(0.24))
	_poly(c, [points[4], points[7], points[3]], tone.lerp(light, 0.57))
	_edge(c, shell, tone.lerp(light, 0.68), 1.0)
	c.draw_line(points[6], points[7], light, 1.3 * s, true)
	c.draw_line(points[5].lerp(points[4], 0.18), points[7].lerp(points[4], 0.48), _alpha(light, 0.5), 1.0, true)
	_star(c, points[6].lerp(points[5], 0.31), 6.5 * s, light.lightened(0.68), 0.73)