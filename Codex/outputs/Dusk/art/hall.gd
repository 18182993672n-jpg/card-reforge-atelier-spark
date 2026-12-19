extends RefCounted

const LAMPS = [
	Vector3(129.5, 25, 0.87), Vector3(204, 24.5, 0.95),
	Vector3(519.5, 28, 0.95), Vector3(539.5, 89, 1.05),
	Vector3(592, 89, 1.02), Vector3(592, 159.5, 0.96),
	Vector3(19.5, 69.5, 0.83), Vector3(74.5, 69.5, 0.83),
	Vector3(59, 237.5, 0.78)
]

func base(c: CanvasItem) -> void:
	_floor(c)
	_back_wall(c)
	_boundary(c)
	_portal(c)
	_east_entry(c)
	_lower_room(c)
	_lower_exit(c)
	for i in range(LAMPS.size()):
		var lamp: Vector3 = LAMPS[i]
		var p = Vector2(lamp.x, lamp.y)
		var spread = Vector2(29, 32) * lamp.z
		if i == 3 or i == 4 or i == 5:
			spread *= 1.4
		_glow(c, p, spread, Color("ffb44928"))
		_glow(c, p, Vector2(12, 16) * lamp.z, Color("ffc75c39"))
	for i in range(LAMPS.size()):
		var lamp: Vector3 = LAMPS[i]
		_lantern(c, Vector2(lamp.x, lamp.y), lamp.z, i)

func live(c: CanvasItem, t: float) -> void:
	_portal_light(c, t)
	for i in range(LAMPS.size()):
		var lamp: Vector3 = LAMPS[i]
		var p = Vector2(lamp.x, lamp.y)
		var gain = 0.76 + sin(t * 6.1 + i * 2.7) * 0.11 + sin(t * 11.3 - i) * 0.08
		_glow(c, p, Vector2(21, 22) * lamp.z, Color(1, 0.65, 0.24, 0.12 * gain))
		_glow(c, p, Vector2(8, 11) * lamp.z, Color(1, 0.82, 0.39, 0.29 * gain))
		var tip = snappedf(sin(t * 8.0 + i) * 0.82, 0.5)
		_lens(c, p, lamp.z, [-1.8, 2.3, -2.4, 0, tip, -3.0 - gain, 2.1, -0.3, 1.8, 2.3], "fff1a7")
		_lens(c, p, lamp.z, [-1, 2.1, -1.3, 0.5, tip * 0.5, -1.8, 1.1, 0.5, 0.9, 2.1], "fffbd9")
	_dust(c, t)

func _noise(n: int) -> float:
	var k = (n ^ (n >> 13)) & 0xffff
	k = (k * 25173 + 13849) & 0xffff
	k = (k ^ (k >> 7)) * 40503 & 0xffff
	return float(k) / 65535.0

func _rect(c: CanvasItem, x: float, y: float, w: float, h: float, ink: String) -> void:
	c.draw_rect(Rect2(x, y, w, h), Color(ink))

func _line(c: CanvasItem, x: float, y: float, u: float, v: float, ink: String, w: float = 1.0) -> void:
	c.draw_line(Vector2(x, y), Vector2(u, v), Color(ink), w)

func _shape(c: CanvasItem, xy: Array, ink: String) -> void:
	var p = PackedVector2Array()
	for i in range(0, xy.size(), 2):
		p.append(Vector2(xy[i], xy[i + 1]))
	if Geometry2D.triangulate_polygon(p).is_empty():
		p=Geometry2D.convex_hull(p)
		if p.size()<4:return
		p.resize(p.size()-1)
	c.draw_colored_polygon(p, Color(ink))

func _lens(c: CanvasItem, origin: Vector2, scale: float, xy: Array, ink: String) -> void:
	var p = PackedVector2Array()
	for i in range(0, xy.size(), 2):
		p.append(origin + Vector2(xy[i], xy[i + 1]) * scale)
	if Geometry2D.triangulate_polygon(p).is_empty():
		p=Geometry2D.convex_hull(p)
		if p.size()<4:return
		p.resize(p.size()-1)
	c.draw_colored_polygon(p, Color(ink))

func _shade(c: CanvasItem, box: Rect2, a: Color, b: Color, horizontal: bool = false) -> void:
	var p = box.position
	var q = box.end
	var colors = PackedColorArray([a, a, b, b])
	if horizontal:
		colors = PackedColorArray([a, b, b, a])
	c.draw_polygon(PackedVector2Array([p, Vector2(q.x, p.y), q, Vector2(p.x, q.y)]), colors)

func _glow(c: CanvasItem, p: Vector2, r: Vector2, ink: Color) -> void:
	var points = PackedVector2Array()
	var colors = PackedColorArray()
	for i in range(20):
		var a = TAU * float(i) / 20.0
		var d = Vector2(cos(a), sin(a)) * r
		var k = 1.0
		if d.x < -0.01:
			k = minf(k, -p.x / d.x)
		elif d.x > 0.01:
			k = minf(k, (600.0 - p.x) / d.x)
		if d.y < -0.01:
			k = minf(k, -p.y / d.y)
		elif d.y > 0.01:
			k = minf(k, (270.0 - p.y) / d.y)
		points.append(p + d * k)
		colors.append(Color(ink.r, ink.g, ink.b, ink.a * (1.0 - k)))
	for i in range(20):
		var j = (i + 1) % 20
		c.draw_polygon(PackedVector2Array([p, points[i], points[j]]), PackedColorArray([ink, colors[i], colors[j]]))

func _floor(c: CanvasItem) -> void:
	_rect(c, 0, 0, 600, 270, "10141d")
	for row in range(28):
		var y = 40.0 + row * 8
		var x = 0.0
		for plank in range(20):
			var n = row * 211 + plank * 29
			var w = 29.0 + floorf(_noise(n + 37) * 62.0)
			if plank == 0:
				w = 13.0 + floorf(_noise(n + 74) * 68.0)
			w = minf(w, 600.0 - x)
			if w <= 0:
				break
			var tone = Color("855331").lerp(Color("a2683d"), _noise(n + 4) * 0.32)
			tone = tone.darkened(_noise(n + 61) * 0.10)
			c.draw_rect(Rect2(x, y, w, 8), tone)
			_shade(c, Rect2(x, y, w, 2.5), Color("f6bc7630"), Color("f6bc7600"))
			_shade(c, Rect2(x, y + 4, w, 4), Color("41251c00"), Color("42281929"))
			_line(c, x, y + 7.5, x + w, y + 7.5, "38231752", 0.65)
			_line(c, x + 0.5, y + 0.5, x + 0.5, y + 7.5, "33211a64", 0.7)
			_line(c, x + 1.5, y + 1, x + 1.5, y + 5.5, "e4a96a3a", 0.55)
			if w > 10.0:
				for grain in range(6):
					var key = n + grain * 733
					var gx = x + 2 + floorf(_noise(key + 18) * (w - 6))
					var gy = y + 1.5 + floorf(_noise(key + 39) * 10) * 0.5
					var length = minf(x + w - gx - 1, 2 + floorf(_noise(key + 99) * 31))
					var ink = "3c251a28" if grain % 3 else "e7a97229"
					_line(c, gx, gy, gx + length, gy, ink, 0.5)
					if grain == 2:
						_line(c, gx, gy, gx - 1.5, gy + 0.5, ink, 0.5)
				if _noise(n + 27) > 0.63:
					var k = x + 4 + floorf(_noise(n + 42) * (w - 9))
					_shape(c, [k - 3, y + 3.5, k, y + 2.5, k + 2, y + 3, k + 5, y + 3.5, k + 1, y + 4.5, k - 1, y + 4.5], "4d301e47")
					_line(c, k - 0.5, y + 3.5, k + 1.5, y + 3.5, "36231872", 0.55)
					_line(c, k - 1, y + 4.75, k + 2.5, y + 4.75, "c4875160", 0.5)
			x += w
	_shade(c, Rect2(0, 42, 600, 24), Color("16131d8b"), Color("20151900"))
	_shade(c, Rect2(0, 219, 600, 46), Color("21162000"), Color("18151e9e"))
	_shade(c, Rect2(0, 0, 104, 270), Color("17132083"), Color("23182200"), true)
	_shade(c, Rect2(492, 0, 108, 270), Color("23182200"), Color("1813207a"), true)
	_glow(c, Vector2(277, 131), Vector2(248, 104), Color("edaa5330"))
	_glow(c, Vector2(543, 124), Vector2(80, 83), Color("f3a65435"))
	_glow(c, Vector2(35, 108), Vector2(77, 72), Color("dc8a3439"))

func _back_wall(c: CanvasItem) -> void:
	_rect(c, 4, 1, 596, 43, "231c1b")
	var spans = [8, 119, 175, 213, 274, 326, 398, 455, 489, 516, 598]
	for i in range(spans.size() - 1):
		var x: float = spans[i]
		var w: float = spans[i + 1] - x
		_rect(c, x, 9, w, 31, "3c2924")
		_rect(c, x + 2, 11, w - 4, 24, "6c5447")
		_shade(c, Rect2(x + 3, 12, w - 6, 23), Color("776056"), Color("9d8062"))
		_shape(c, [x + 4, 14, x + w - 5, 14, x + w - 5, 32, x + w - 10, 33, x + 8, 33, x + 4, 30], "b69b7c2b")
		_rect(c, x + 3, 11, w - 6, 2, "33232b76")
		_rect(c, x + 3, 33, w - 6, 1, "cba27d80")
		_rect(c, x + 4, 35, w - 8, 1.5, "aa754785")
		_rect(c, x + 1, 36.5, w - 2, 6.5, "58402e")
		_rect(c, x + 1, 41.5, w - 2, 1, "211a1c9d")
		for j in range(int(w / 6)):
			var n = i * 211 + j * 17
			var k = x + 4 + j * 6
			var y = 15 + floorf(_noise(n + 3) * 16)
			_rect(c, k, y, 1 + floorf(_noise(n + 8) * 4), 0.5, "4d39453c")
			if j % 3 == 0:
				_line(c, k, 37.5, k, 41, "241819a0")
			if _noise(n + 1) > 0.64:
				_line(c, k, y, k + 1, y + 1.5, "cdae895c", 0.5)
	_shade(c, Rect2(4, 3, 596, 8.5), Color("241b20"), Color("66432b"))
	_rect(c, 5, 9, 595, 1.5, "95603975")
	_rect(c, 5, 11, 595, 1, "170f18b0")
	for i in range(47):
		var x = 7.0 + i * 12.75
		_line(c, x, 5.5 + floorf(_noise(i + 121) * 3), minf(x + 8, 600), 6.5, "c28b5338", 0.6)
	_rear_stairs(c)
	for x in [5, 116, 171.5, 210, 271.5, 323.5, 395.5, 452.5, 487, 513.5, 533.5, 590.5]:
		_post(c, x, 1, 8.5, 43)
	_glow(c, Vector2(130, 24), Vector2(38, 25), Color("e9a94f34"))
	_glow(c, Vector2(204, 24), Vector2(33, 25), Color("ffbb572e"))
	_map(c)

func _post(c: CanvasItem, x: float, y: float, w: float, h: float) -> void:
	_shape(c, [x + w, y + 2, x + w + 2, y + 3, x + w + 2, y + h + 2, x + 1, y + h + 3, x, y + h], "1d171ca0")
	_rect(c, x, y, w, h, "261d20")
	_shade(c, Rect2(x + 1, y + 0.5, w - 2, h - 1), Color("765136"), Color("492e24"), true)
	_rect(c, x + 1.5, y + 1.5, 0.75, h - 3, "b4804b68")
	_rect(c, x + w - 2.25, y + 2, 1, h - 4, "20171fa8")
	_line(c, x + 2.75, y + 4, x + 3.25, y + h - 5, "301c1c7c", 0.6)
	_line(c, x + w - 3, y + 8, x + w - 3.5, y + h - 2, "c88a5240", 0.6)
	for d in [1.5, h - 4]:
		_rect(c, x + 0.5, y + d, w - 1, 2.5, "8f623944")
		_rect(c, x + 1.5, y + d + 2, w - 3, 0.5, "231720")
		_rect(c, x + 2, y + d + 0.5, 1, 1, "b4915c9c")
		_rect(c, x + w - 3, y + d + 0.5, 1, 1, "d2a76474")

func _rear_stairs(c: CanvasItem) -> void:
	_rect(c, 458.5, 0, 31, 44, "302624")
	for i in range(6):
		var y = i * 7.1
		var x = 460.5 - i * 0.18
		var w = 26.5 + i * 0.36
		_shade(c, Rect2(x, y, w, 7), Color("503b32"), Color("8b6b54"))
		_rect(c, x, y + 5.25, w, 1, "ab896957")
		_rect(c, x, y + 6.25, w, 1, "2d2529")
		_line(c, x + 3, y + 4, x + 13 + i, y + 4, "ad85694f", 0.6)
	_shade(c, Rect2(458.5, 0, 31, 20), Color("1a1721a5"), Color("21182200"))

func _map(c: CanvasItem) -> void:
	_shape(c, [285.5, 12, 324, 12, 325, 14, 325, 35.5, 321, 37, 286, 37], "20171bab")
	_rect(c, 287, 12.5, 36.5, 23, "342a29")
	_rect(c, 287.75, 13.25, 35, 21.5, "806756")
	_rect(c, 289, 14.75, 32.5, 19, "413635")
	_rect(c, 290, 15.5, 30.5, 17.5, "b2a196")
	_shape(c, [290.5, 18, 296, 18, 297, 16, 302, 16, 302, 17.5, 306, 17.5, 306, 19.5, 304, 20, 304, 21.5, 299, 21.5, 299, 23, 294, 23, 294, 21, 292, 21], "756864")
	_shape(c, [312, 18, 316, 18, 316, 16.5, 319.5, 16.5, 319.5, 20, 318, 20, 318, 22, 320, 22, 320, 28, 315, 28, 314, 25, 311, 24, 311, 22.5, 308, 22, 309, 20], "655957")
	_shape(c, [292, 26, 298, 26, 298, 24, 302.5, 24, 302.5, 25, 305, 25, 305, 27.5, 308.5, 27.5, 310, 30.5, 304, 31, 300, 29, 296.5, 29, 296.5, 31, 293, 31], "d8c1ab")
	_shape(c, [301, 22, 306, 22, 307, 23.5, 310, 23.5, 310, 26.5, 306, 26.5, 305, 24.5, 301, 24.5], "8e7c6e")
	_line(c, 290.5, 32, 310, 32, "e0ccb68a", 0.55)
	_line(c, 290.5, 14, 320.5, 14, "d4ab7c88", 0.65)
	_line(c, 288, 15, 288, 32, "b28d6c8c", 0.7)
	for p in [Vector2(289, 15), Vector2(321, 15), Vector2(289, 33), Vector2(321, 33)]:
		c.draw_rect(Rect2(p - Vector2(0.5, 0.5), Vector2(1.5, 1.5)), Color("d4bf9b"))

func _boundary(c: CanvasItem) -> void:
	_rect(c, 0, 0, 4, 270, "10141c")
	_rect(c, 4, 11, 5, 244, "29242a")
	_rect(c, 6, 15, 1.5, 238, "855d445b")
	_rect(c, 9, 16, 1.5, 239, "2519199c")
	for y in [12, 42, 112, 153, 204, 253]:
		_post(c, 3, y, 6.5, 7)
	_rect(c, 596.5, 16, 3.5, 254, "171820")
	_rect(c, 591, 151, 6, 70, "302426")
	_rect(c, 592, 151, 1.5, 70, "6e4930")
	for y in range(161, 213, 8):
		_rect(c, 593.5, y, 2.25, 6, "4e372b")
		_line(c, 594, y + 1, 595, y + 1, "94633f", 0.6)
	for span in [Vector2(69, 535), Vector2(575, 600)]:
		var x = span.x
		var w = span.y - x
		_rect(c, x, 252, w, 11, "1b181e6f")
		_rect(c, x, 255, w, 15, "0f131c")
		_rect(c, x, 254, w, 8, "281e21")
		_shade(c, Rect2(x, 255, w, 6), Color("70503a"), Color("382726"))
		_rect(c, x, 255, w, 1, "a5754a90")
		_rect(c, x, 259, w, 1, "1e171ad2")
		for j in range(int(w / 8)):
			var bx = x + j * 8
			_line(c, bx + 1.5, 256.5, bx + 4 + _noise(j + 12) * 3, 256.5, "ae805254", 0.55)
			_rect(c, bx + 7, 260, 0.75, 1.5, "151519")
	for x in [71, 116, 197, 267, 323, 396, 452.5, 526, 575, 594]:
		_post(c, x, 253, minf(8, 598 - x), 16)

func _oval(p: Vector2, rx: float, ry: float, a: float) -> Vector2:
	return (p + Vector2(cos(a) * rx, sin(a) * ry) * 2.0 / 2.0).snapped(Vector2(0.5, 0.5))

func _disc(c: CanvasItem, p: Vector2, rx: float, ry: float, ink: String, sides: int = 32) -> void:
	var v = PackedVector2Array()
	for i in range(sides):
		v.append(_oval(p, rx, ry, TAU * float(i) / sides))
	c.draw_colored_polygon(v, Color(ink))

func _arc(c: CanvasItem, p: Vector2, rx: float, ry: float, a: float, b: float, ink: Color, width: float) -> void:
	var v = PackedVector2Array()
	var steps = maxi(3, ceili((b - a) * 11))
	for i in range(steps + 1):
		v.append(_oval(p, rx, ry, lerpf(a, b, float(i) / steps)))
	c.draw_polyline(v, ink, width)

func _portal(c: CanvasItem) -> void:
	var p = Vector2(47, 45)
	_shape(c, [11, 57, 17, 46, 75, 46, 82, 64, 82, 80, 73, 86, 19, 87, 11, 80], "18151e83")
	for x in [14, 69.5]:
		_shape(c, [x, 4, x + 5, 0.5, x + 10, 0.5, x + 10.5, 60, x + 6, 73, x, 69], "252635")
		for j in range(6):
			var y = j * 10.5 + 2
			var col = ["4a4959", "3c3f51", "505064", "383a48", "4b4757", "3b3c4c"][j]
			_shape(c, [x + 0.5, y + 2, x + 4, y, x + 9, y + 1, x + 9.5, y + 8.5, x + 5.5, y + 10, x + 0.5, y + 9], col)
			_line(c, x + 1.5, y + 3, x + 3.5, y + 1.5, "8d848376", 0.7)
			_line(c, x + 2, y + 7.5, x + 4.5, y + 6, "252637", 0.75)
	_rug(c, Rect2(30, 82, 34, 16), 0)
	_shape(c, [19, 69, 75, 69, 78, 76, 76, 81, 65, 84, 30, 84, 17, 80, 16, 76], "222332")
	_shape(c, [19, 73, 75, 73, 76, 77, 69, 81, 29, 81, 18, 78], "515162")
	_shape(c, [21, 74, 73, 74, 69, 77.5, 29, 78.5, 19, 77], "777387")
	_line(c, 28, 81, 68, 81, "a5999983", 0.75)
	_disc(c, p + Vector2(1, 1), 28.5, 39, "171a28")
	_disc(c, p, 26.5, 38.5, "2b2b3a")
	for i in range(18):
		var a = TAU * float(i) / 18.0
		var b = a + TAU / 18.0
		var ridge = _noise(82 + 19 * i)
		var o1 = _oval(p, 26.5 + ridge, 37.5 + ridge, a + 0.018)
		var o2 = _oval(p, 26.5 + ridge, 37.5 + ridge, b - 0.02)
		var peak = _oval(p, 27 + ridge, 38 + ridge, (a + b) * 0.5)
		var m1 = _oval(p, 22, 32.5, a + 0.025)
		var m2 = _oval(p, 22, 32.5, b - 0.025)
		var n1 = _oval(p, 18.5, 28, a + 0.015)
		var n2 = _oval(p, 18.5, 28, b - 0.015)
		var stone = Color("414355").lerp(Color("82727a"), ridge * 0.73)
		c.draw_colored_polygon(PackedVector2Array([o1, peak, o2, m2, m1]), stone)
		c.draw_colored_polygon(PackedVector2Array([m1, m2, n2, n1]), stone.darkened(0.31))
		c.draw_line(o1, peak, Color("aaa09c80"), 0.75)
		c.draw_line(m1, m2, Color("ae8c7383"), 0.65)
		if i % 3 != 1:
			var k = o1.lerp(o2, 0.56)
			c.draw_polyline(PackedVector2Array([k, k.lerp(m2, 0.43) + Vector2(0.75, 0), k.lerp(m2, 0.76)]), Color("252638aa"), 0.65)
	_disc(c, p, 18.9, 28.4, "242f63")
	_disc(c, p, 17.8, 27.5, "305b9e")
	_disc(c, p, 16.2, 25.7, "214787")
	_disc(c, p + Vector2(0, -1), 13.9, 22.3, "172f70")
	_disc(c, p + Vector2(-0.5, -2.5), 11.4, 18.4, "142761")
	_arc(c, p, 20.3, 30.5, 3.39, 5.05, Color("bb8b4c"), 0.85)
	_arc(c, p, 20.3, 30.5, 5.06, 6.21, Color("a97545"), 0.8)
	_arc(c, p, 20.8, 30.6, 0.14, 1.02, Color("655a63"), 0.9)
	_arc(c, p, 20.8, 30.6, 2.1, 2.99, Color("8b6651"), 0.9)
	_gem(c, Vector2(47, 14.5), 1.2)
	_gem(c, Vector2(24.5, 47.5), 0.86)
	_gem(c, Vector2(68.5, 47.5), 0.86)
	for x in [14, 69.5]:
		_shape(c, [x, 74, x + 8.5, 74, x + 9, 81, x + 7, 82, x, 82], "312527")
		_rect(c, x + 1, 76, 6.5, 1.5, "795133")
		_rect(c, x + 1.5, 78, 1.5, 3, "9c7047")
	_glow(c, p, Vector2(36, 49), Color("468bff28"))
	_glow(c, Vector2(47, 76), Vector2(25, 18), Color("4089ff39"))

func _gem(c: CanvasItem, p: Vector2, s: float) -> void:
	_lens(c, p, s, [-5, 0, 0, -5.5, 5, 0, 0, 6], "442c28")
	_lens(c, p, s, [-4, 0, 0, -4.5, 4, 0, 0, 4.8], "bd8a4d")
	_lens(c, p, s, [-2.65, 0, 0, -3, 2.7, 0, 0, 3.1], "42455f")
	_lens(c, p, s, [-1.55, 0, 0, -2.6, 1.7, 0, 0, 2], "6eb5ef")
	_lens(c, p, s, [-1.15, -0.15, 0, -1.9, 0.25, -0.1, 0, 1.3], "c5e9ff")

func _portal_light(c: CanvasItem, t: float) -> void:
	var p = Vector2(47, 45)
	var pulse = 0.5 + 0.5 * sin(t * 2.5)
	_glow(c, p, Vector2(30, 40), Color(0.24, 0.49, 1, 0.07 + pulse * 0.04))
	_glow(c, Vector2(47, 71), Vector2(19, 15), Color(0.30, 0.66, 1, 0.12 + pulse * 0.08))
	_arc(c, p, 17.9, 27.3, 0, TAU, Color(0.24, 0.49, 1, 0.66), 2.8)
	_arc(c, p, 16.25, 25.6, 0, TAU, Color(0.32, 0.75, 1, 0.9), 1.75)
	_arc(c, p, 15.5, 24.45, 0, TAU, Color(0.67, 0.94, 1, 0.63 + pulse * 0.22), 0.85)
	for i in range(5):
		var a = t * (0.48 + 0.03 * i) + i * TAU / 5
		_arc(c, p, 15.4, 24.4, a, a + 0.34 + _noise(i + 41) * 0.45, Color("e1fbffec"), 0.82)
		_arc(c, p, 19.4 + pulse * 0.6, 29.2 + pulse * 0.8, a - 0.18, a + 0.23, Color("83b9fa8f"), 0.6)
	for i in range(4):
		var trail = PackedVector2Array()
		for j in range(25):
			var f = float(j) / 24.0
			var a = i * TAU / 4 + t * 0.66 + f * 2.9
			var r = 0.92 - f * 0.56
			var point = _oval(p + Vector2(0, 1.2 * f), r * 14.5, r * 22.5, a)
			if trail.is_empty() or trail[trail.size() - 1] != point:
				trail.append(point)
		c.draw_polyline(trail, Color(0.27, 0.56, 1, 0.10 + 0.028 * sin(t * 2 + i)), 0.85)
	for i in range(25):
		var a = _noise(157 + i * 73) * TAU + t * (0.39 + _noise(i * 11) * 0.57)
		var r = 0.55 + 0.56 * _noise(853 + i * 33)
		var pos = _oval(p, 17.2 * r, 26 * r, a)
		var glow = pow(0.5 + 0.5 * sin(t * 2.2 + i * 3.4), 2)
		var d = 0.5 if i % 4 else 1.0
		c.draw_rect(Rect2(pos, Vector2(d, d)), Color(0.56, 0.83, 1, glow * 0.81))

func _rug(c: CanvasItem, box: Rect2, style: int) -> void:
	var x = box.position.x
	var y = box.position.y
	var u = box.end.x
	var v = box.end.y
	var palette = ["49324a", "693638", "50426a", "795c68", "cb9857"]
	if style == 1:
		palette = ["4b2827", "7b382b", "a75039", "c98147", "efbb67"]
	elif style == 2:
		palette = ["392328", "67312e", "78372f", "ac7046", "ce9254"]
	_rect(c, x - 0.5, y + 1, box.size.x + 1.5, box.size.y, "28171ca4")
	_rect(c, x, y, box.size.x, box.size.y, palette[0])
	_rect(c, x + 0.75, y + 0.75, box.size.x - 1.5, box.size.y - 1.5, palette[1])
	_rect(c, x + 1.5, y + 1.5, box.size.x - 3, box.size.y - 3, palette[3])
	_rect(c, x + 2, y + 2, box.size.x - 4, box.size.y - 4, palette[2])
	var d = minf(4.5, box.size.y * 0.19)
	var border = PackedVector2Array([Vector2(x + d, y + d - 0.5), Vector2(u - d, y + d - 0.5), Vector2(u - d, v - d + 0.5), Vector2(x + d, v - d + 0.5), Vector2(x + d, y + d - 0.5)])
	c.draw_polyline(border, Color(palette[4]).lerp(Color(palette[2]), 0.29), 0.65)
	_shade(c, box.grow(-2.25), Color("e7954e11"), Color("21112643"))
	for sx in [-1, 1]:
		for sy in [-1, 1]:
			var p = box.get_center() + Vector2(sx * (box.size.x * 0.5 - d - 0.7), sy * (box.size.y * 0.5 - d - 0.5))
			var a = Vector2(-sx, 0)
			var b = Vector2(0, -sy)
			c.draw_polyline(PackedVector2Array([p + b * 3, p + b * 1.25 + a, p + b + a, p + a * 2 + b, p + a * 4]), Color(palette[4]), 0.65)
			c.draw_line(p + a * 2.25 + b * 2, p + a * 3.5 + b * 3.25, Color(palette[4]), 0.55)
	for i in range(1, int(box.size.x / 3.0) - 1):
		var k = x + 1.5 + i * 3
		var j = floorf(_noise(i + style * 89) * 1.5)
		_rect(c, k, y + 2 + j * 0.5, 1, 0.55, palette[4])
		_rect(c, k, v - 2.5 - j * 0.5, 1, 0.55, palette[3])

func _east_entry(c: CanvasItem) -> void:
	_shape(c, [533, 15, 596, 13, 598, 154, 535, 158, 533, 150], "20192384")
	_rect(c, 535, 13, 63.5, 143, "292433")
	_tiles(c, Rect2(538, 43, 57.5, 115), false)
	_shade(c, Rect2(538, 43, 57.5, 50), Color("543446ac"), Color("41305500"))
	_shade(c, Rect2(538, 89, 57.5, 65), Color("654b9e3d"), Color("f1af6c34"))
	for i in range(3):
		var y = 74.5 + i * 5.1
		_shade(c, Rect2(540, y, 54.5, 5.1), Color("4b3434"), Color("8e6057"))
		_rect(c, 540, y + 0.5, 54.5, 0.75, "b5806c8c")
		_rect(c, 540, y + 4.5, 54.5, 0.75, "3b2b35")
		for x in [552 + i * 3, 570 - i * 2, 582 + i * 2]:
			_line(c, x, y + 1.25, x + 0.5, y + 4.5, "47303ba8", 0.65)
	_tiles(c, Rect2(535, 118, 63.5, 40), false)
	_glow(c, Vector2(568, 99), Vector2(28, 37), Color("aa82d562"))
	_rug(c, Rect2(539.25, 120, 54.5, 32), 1)
	_shade(c, Rect2(542, 120, 49, 9), Color("4631485b"), Color("79474a00"))
	_post(c, 514, 29, 7, 69)
	_post(c, 521, 31, 7, 56)
	_post(c, 534.5, 13, 8.5, 103)
	_post(c, 588.5, 13, 8.5, 102)
	_rect(c, 533, 3, 67, 9, "32242a")
	_shade(c, Rect2(533.5, 7, 66.5, 9), Color("785138"), Color("3c2b29"))
	_rect(c, 534, 8, 66, 1, "c18a525c")
	_rect(c, 540, 14, 55, 2, "221b25")
	_line(c, 537, 11, 583, 11, "aa764748", 0.65)
	_line(c, 545, 16.5, 588.5, 16.5, "9b7255", 1.5)
	_banner(c)
	_niche(c, Vector2(524, 103))
	_leafwork(c, Vector2(530, 71), 1.07)
	_leafwork(c, Vector2(585, 106), 0.57)
	_glow(c, Vector2(548, 56), Vector2(12, 24), Color("ffbf7240"))
	_glow(c, Vector2(536, 115), Vector2(19, 30), Color("ffc77e45"))

func _tiles(c: CanvasItem, b: Rect2, warm: bool) -> void:
	_rect(c, b.position.x, b.position.y, b.size.x, b.size.y, "48383b")
	for row in range(ceili(b.size.y / 5.5)):
		var y = b.position.y + row * 5.5
		var h = minf(5.5, b.end.y - y)
		var x = b.position.x
		for col in range(12):
			var n = row * 109 + col * 53
			var w = 8 + floorf(_noise(n + 88) * 7)
			if col == 0 and row % 2 == 1:
				w = 5
			w = minf(w, b.end.x - x)
			if w <= 0.5:
				break
			var stone = Color("a1888c").lerp(Color("d8b7a3"), _noise(n + 1) * 0.78)
			if warm:
				stone = Color("7b5940").lerp(Color("b88c55"), _noise(n + 1) * 0.8)
			c.draw_rect(Rect2(x + 0.35, y, w - 0.5, h - 0.45), stone)
			_line(c, x + 1, y + 0.5, x + w - 1, y + 0.5, "e9c4a964", 0.55)
			if w > 5 and h > 3 and _noise(n + 5) > 0.62:
				_line(c, x + w - 3, y + 1.5, x + w - 1, y + 3, "634d585e", 0.6)
			x += w

func _banner(c: CanvasItem) -> void:
	_shape(c, [544, 17, 589, 17, 589, 53.5, 585, 50.5, 568, 58, 549, 50, 545, 55], "231d2aa1")
	_shape(c, [548, 17, 585, 17, 585, 48, 567.5, 56, 548, 47.5], "644e6e")
	_shape(c, [549.5, 18, 583.5, 18, 583.5, 47.5, 567.5, 54, 549.5, 46.5], "37305d")
	_shape(c, [553, 18, 561, 19, 560, 49.5, 552, 46], "24264c77")
	_shape(c, [570, 19, 578, 18, 579.5, 48.5, 572.5, 51], "63527a5e")
	_line(c, 549, 48, 567.5, 55.5, "e3b269", 0.9)
	_line(c, 567.5, 55.5, 584.5, 48, "ba8848", 0.9)
	for x in [548.5, 584]:
		_line(c, x, 17, x, 46.5, "ad7d49", 1.1)
		_rect(c, x - 0.5, 45, 1.5, 6.5, "b3844e")
	_shape(c, [557, 29.5, 567, 26, 571, 37.5, 561.5, 41], "b49a7e")
	_shape(c, [558.8, 30.4, 566, 28, 569, 36.5, 562.3, 39.2], "4a3d66")
	_shape(c, [567, 27.4, 576, 30, 573.2, 40.4, 564.3, 38], "bfa78e")
	_shape(c, [571.5, 31.2, 573, 33.9, 570, 35.5, 569.3, 33], "574469")

func _niche(c: CanvasItem, p: Vector2) -> void:
	_lens(c, p, 1, [-7, -8, 7.5, -8, 8.5, 14, 5.5, 14, 4, 8, -4.5, 8, -5.5, 14, -8, 14], "302222")
	_lens(c, p, 1, [-7, -7, 6.5, -7, 7, 6.5, -7, 6.5], "a27143")
	_lens(c, p, 1, [-5.5, -5.5, 5.5, -5.5, 5.5, 5, -5.5, 5], "dbbc8d")
	_lens(c, p, 1, [-4.5, -4.5, 4.5, -4.5, 4.5, 4, -4.5, 4], "97817a")
	_lens(c, p, 1, [-4, 2, -2, 1, -1, -2, 1, -2, 1.5, 1, 3.5, 1.5, 3.5, 3, -4, 3], "d4bba0")
	_line(c, p.x - 6, p.y + 8, p.x + 6, p.y + 8, "9b6b43")

func _leafwork(c: CanvasItem, p: Vector2, s: float) -> void:
	_disc(c, p + Vector2(1, 0) * s, 6.5 * s, 3.6 * s, "2c202270", 16)
	_lens(c, p, s, [-5.5, -8, 5.5, -8, 4, 0, 2, 2, -3, 1.7, -4.5, 0], "3b302c")
	_lens(c, p, s, [-5, -7, 5, -7, 4, -3.5, 0, -2.5, -4, -4], "987250")
	_lens(c, p, s, [-3.2, -4, 3.5, -3, 2, 0, -2.5, 0.2], "695444")
	for i in range(11):
		var side = -1.0 if i % 2 == 0 else 1.0
		var y = -8.0 - i * 1.68
		var reach = 4 + 6 * _noise(i * 73 + 98) - i * 0.24
		var origin = p + Vector2(0.7 * sin(i), y) * s
		_lens(c, origin, s, [-1, 1, reach * side * 0.6, -5.6, reach * side, -5, reach * side * 0.82, -1.7, 0, 2], "282e29")
		var leaf = "747b42" if i % 3 == 0 else "43583d"
		_lens(c, origin, s, [0, 0.5, reach * side * 0.64, -4.7, reach * side * 0.88, -4.5, reach * side * 0.71, -2, 0, 1.2], leaf)
		c.draw_line(origin, origin + Vector2(reach * side * 0.58, -3) * s, Color("a58a466e"), 0.55)

func _lower_room(c: CanvasItem) -> void:
	_shape(c, [5, 222, 15, 205, 65, 204, 74, 216, 74, 270, 4, 270], "21191e")
	_tiles(c, Rect2(13, 225, 54, 38), true)
	_shade(c, Rect2(13, 225, 54, 16), Color("35242d97"), Color("2b1c2300"))
	_rug(c, Rect2(18, 250, 42, 13), 2)
	_post(c, 5, 217, 9, 51)
	_post(c, 62.5, 216, 8.5, 50)
	_shape(c, [6, 225, 7, 217, 17, 204, 62, 204, 72, 215, 72, 226, 61, 218, 17, 218], "32313d")
	_shape(c, [8, 219, 18, 206, 61, 206, 70, 215, 70, 222, 60, 214, 18, 214, 8, 224], "57515b")
	_shape(c, [12, 221, 19, 212, 61, 212, 69, 221, 66, 223, 59, 217, 20, 217, 11, 226], "885d3a")
	_line(c, 18, 205.5, 62, 205.5, "9b8584", 0.7)
	_line(c, 8.5, 218.5, 18, 207, "90828b", 0.9)
	_line(c, 61, 206.5, 69.5, 215.5, "a18c93", 0.7)
	for x in [18, 23, 57, 62]:
		_line(c, x, 207, x, 214, "332d36", 0.65)
	_shape(c, [28, 212, 34, 209, 38, 205, 42, 204.5, 46, 209, 50, 210, 50, 226, 29, 227], "322020")
	_shape(c, [29.5, 212, 35, 209.5, 39, 206, 43, 206.5, 47, 210, 49, 211, 48.5, 225.5, 30, 225.5], "906038")
	_shape(c, [31.5, 213, 40, 209, 46.5, 212.5, 46.5, 224, 32, 224], "c29862")
	_shape(c, [33.5, 218.5, 39.5, 213.5, 45, 218, 43, 218, 43, 223, 40.5, 223, 40.5, 220.5, 38, 220.5, 38, 223, 35.5, 223, 35.5, 218.5], "795037")
	_crate(c, Vector2(21, 235), 16, 15)
	_rect(c, 17, 263, 48, 4, "3b2725")
	_rect(c, 17, 263, 48, 1, "ac744684")
	_crate(c, Vector2(80, 229), 18, 15)
	_crate(c, Vector2(83, 242), 14, 9)
	_glow(c, Vector2(49, 246), Vector2(26, 20), Color("ee9b3f52"))

func _lower_exit(c: CanvasItem) -> void:
	_rect(c, 534.5, 219.5, 42.5, 43, "2b2329")
	_tiles(c, Rect2(536.5, 221, 39, 42), true)
	_rug(c, Rect2(538.5, 220, 36, 39.5), 2)
	_shade(c, Rect2(538.5, 245, 36, 15), Color("24172900"), Color("241729a0"))
	_rect(c, 535, 259.5, 42, 3, "452d2b")
	_rect(c, 536, 260, 39.5, 1, "8f6244")
	_rect(c, 536, 263, 40, 3, "24202a")
	_post(c, 533.5, 219.5, 5, 42)
	_post(c, 574.5, 219.5, 5, 42)
	_crate(c, Vector2(517.5, 239), 15.5, 12.5)
	_crate(c, Vector2(580, 221), 10, 11)
	_leafwork(c, Vector2(588, 257), 0.88)

func _crate(c: CanvasItem, p: Vector2, w: float, h: float) -> void:
	var x = p.x
	var y = p.y
	_rect(c, x - 1, y + 1, w + 3, h + 3.5, "1d18207a")
	_rect(c, x, y, w, h, "302625")
	_shade(c, Rect2(x + 1, y + 1, w - 2, h - 2), Color("896d56"), Color("503b32"))
	_rect(c, x + 2, y + 2, w - 4, h - 4, "61483a")
	_line(c, x + 2.5, y + h - 2.5, x + w - 2.5, y + 2.5, "312725", 1.6)
	_line(c, x + 2.5, y + h - 3, x + w - 3, y + 2.5, "9b7b5f", 0.85)
	_line(c, x + 2.5, y + 2.75, x + w - 2.5, y + h - 2, "382c2a", 1.75)
	_line(c, x + 2.5, y + 2.5, x + w - 3, y + h - 2.5, "9e7b5a", 0.8)
	_line(c, x + 1.5, y + 1.5, x + w - 1.5, y + 1.5, "be9772", 0.65)
	for d in [1.5, w - 2.5]:
		_rect(c, x + d, y + h - 2.5, 0.8, 0.8, "2b2226")

func _lantern(c: CanvasItem, p: Vector2, s: float, i: int) -> void:
	if i < 6 or i == 8:
		var length = 11.0
		if i == 2:
			length = 18.0
		_line(c, p.x - 0.4, p.y - 6 * s, p.x - 0.4, p.y - length * s, "302125", 1.35)
		for j in range(2, int(length - 4), 2):
			_rect(c, p.x - 0.5, p.y - (j + 5) * s, 0.9, 0.6, "b48b5c")
	else:
		_lens(c, p, s, [-3, 5, 3, 5, 3.7, 9, -3.5, 9], "68462d")
	_lens(c, p + Vector2(1, 1) * s, s, [-6, -3, -2, -7, 3, -7, 6, -4, 6, 5, 3, 8, -4, 8, -6, 4], "2b20276f")
	_lens(c, p, s, [-3.5, -6, -1, -6.8, -0.5, -8.7, 0.9, -8.7, 1.6, -6.8, 3.8, -6, 4.9, -4.3, 4.6, 4.7, 3.4, 6, 1.3, 6.6, 0.7, 8, -0.75, 8, -1.4, 6.4, -4.3, 5.2, -4.95, -4], "38241f")
	_lens(c, p, s, [-3.6, -3.8, -2.3, -5, 2.3, -5, 3.75, -3.8, 3.6, 4, 2, 5.35, -2.3, 5.35, -3.65, 4], "ad6630")
	_lens(c, p, s, [-2.85, -3.4, -1.65, -4.1, 1.85, -4.1, 2.95, -3, 2.9, 3.4, 1.85, 4.6, -1.9, 4.6, -2.95, 3.55], "ffbf57")
	_lens(c, p, s, [-1.9, -2.9, -0.9, -3.6, 1.2, -3.5, 2, -2.5, 1.9, 3, 0.8, 4, -1.1, 3.9, -2, 2.8], "ffe194")
	_lens(c, p, s, [-4.35, -4.35, -3.45, -5.7, -1, -6.5, 1.55, -6.35, 4.05, -5, 2.65, -4.65, -2.55, -4.55], "b98444")
	_lens(c, p, s, [-4, 4.7, -1.95, 5.15, 1.9, 5.15, 4.05, 4.55, 3.3, 5.85, -0.1, 6.85, -3.5, 5.9], "b5824c")
	_line(c, p.x - 3.35 * s, p.y - 3.8 * s, p.x - 3.35 * s, p.y + 3.8 * s, "e8ac5a", 0.85)
	_line(c, p.x + 3.6 * s, p.y - 3.75 * s, p.x + 3.6 * s, p.y + 3.9 * s, "754427", 0.9)
	_line(c, p.x - 2.4 * s, p.y - 5.5 * s, p.x + 1.7 * s, p.y - 5.5 * s, "e6b46e", 0.65)

func _dust(c: CanvasItem, t: float) -> void:
	for i in range(38):
		var n = i * 97
		var p = Vector2(17 + 565 * _noise(n + 22), 21 + 227 * _noise(n + 71))
		var a = _noise(n + 2) * TAU
		p.x += sin(t * 0.32 + a) * (2.0 + 4.0 * _noise(n + 19))
		p.y += cos(t * 0.42 + a) * 3.0
		var strength = 0.0
		for lamp in LAMPS:
			var distance = p.distance_to(Vector2(lamp.x, lamp.y))
			strength = maxf(strength, 1.0 - distance / 55.0)
		var alpha = pow(0.5 + 0.5 * sin(t * 0.87 + a), 2.0) * (0.15 + strength * 0.57)
		var size = 1.0 if i % 7 == 0 else 0.5
		c.draw_rect(Rect2(p.snapped(Vector2(0.5, 0.5)), Vector2(size, size)), Color(1, 0.76, 0.45, alpha))