extends RefCounted

const BRASS = Color("9b673a")
const GOLD = Color("d5a263")
const PALE = Color("ffe3a1")
const SOOT = Color("100e19")

func _stone(theme: String) -> Array:
	if theme == "mine":
		return [Color("17182d"), Color("292943"), Color("404563"), Color("596280"), Color("8490a6"), Color("292843"), Color("61517c"), Color("a18ab6")]
	if theme == "boss":
		return [Color("201321"), Color("361e2e"), Color("503040"), Color("754954"), Color("ab7770"), Color("452039"), Color("794052"), Color("b47277")]
	return [Color("14232a"), Color("23343a"), Color("344b49"), Color("516862"), Color("7b9081"), Color("1b3430"), Color("3e6650"), Color("7b9b64")]

func _r(c, x: int, y: int, w: int, h: int, ink: Color) -> void:
	c.draw_rect(Rect2(x, y, w, h), ink)

func _alpha(ink: Color, a: float) -> Color:
	return Color(ink.r, ink.g, ink.b, a)

func _lamp(c, x: int, y: int, t: float, phase: float) -> void:
	var pulse = 0.5 + 0.5 * sin(t * 8.3 + phase)
	var flicker = floori(sin(t * 13.0 + phase) + 0.5)
	c.draw_circle(Vector2(x, y - 4), 13.0, Color(1.0, 0.49, 0.14, 0.035 + pulse * 0.025))
	c.draw_circle(Vector2(x, y - 4), 8.0, Color(1.0, 0.58, 0.20, 0.075 + pulse * 0.035))
	_r(c, x - 4, y - 6, 8, 12, SOOT)
	_r(c, x - 2, y + 2, 4, 5, BRASS)
	_r(c, x - 3, y - 6, 6, 7, Color("ad4d29"))
	_r(c, x - 2, y - 5, 4, 6, Color("f69843"))
	_r(c, x - 1, y - 7 - flicker, 2, 7 + flicker, Color("ffd574"))
	_r(c, x - 1 + flicker, y - 3, 2, 3, Color("fff2bf"))
	_r(c, x - 3, y - 7, 6, 1, GOLD)
	_r(c, x - 4, y, 8, 2, BRASS)
	_r(c, x - 4, y, 8, 1, GOLD)
	_r(c, x - 1, y + 4, 2, 1, PALE)

func _ivy(c, x: int, y: int, upright: bool, side: int, p: Array) -> void:
	for i in range(7):
		var drift = [0, 0, 1, 2, 2, 3, 4][i] * side
		var px = x + (drift if upright else i * 2)
		var py = y + (i * 2 if upright else drift)
		_r(c, px, py, 2, 2, p[5])
		if i % 2 == 0:
			var leaf = -2 if i % 4 == 0 else 1
			_r(c, px + leaf, py - 1, 3, 3, p[6])
			_r(c, px + leaf, py - 1, 2, 1, p[7])

func _pavers(c, x: int, y: int, w: int, h: int, p: Array) -> void:
	_r(c, x, y, w, h, p[1])
	for row in range(0, h, 8):
		var shift = 8 if row % 16 == 0 else 0
		for col in range(-shift, w, 16):
			var left = maxi(0, col)
			var right = mini(w, col + 15)
			var width = right - left
			var grain = posmod(col * 3 + row * 5, 11)
			var face = p[2] if grain < 7 else p[2].lerp(p[3], 0.36)
			_r(c, x + left, y + row, width, 7, face)
			_r(c, x + left, y + row, width, 1, p[3])
			if width > 8:
				_r(c, x + left + 3 + grain % 3, y + row + 4, 4, 1, p[1])
				_r(c, x + left + width - 3, y + row + 2, 2, 1, p[3])

func _arcade(c, p: Array) -> void:
	_r(c, 450, 167, 110, 20, _alpha(SOOT, 0.78))
	_r(c, 455, 187, 105, 5, _alpha(SOOT, 0.51))
	_r(c, 461, 192, 99, 3, _alpha(SOOT, 0.29))
	_r(c, 448, 165, 112, 17, p[0])
	_r(c, 448, 166, 112, 5, p[1])
	_r(c, 448, 170, 112, 1, p[3])
	for x in range(448, 560, 28):
		_r(c, x, 172, 28, 5, p[2])
		_r(c, x + 2, 175, 24, 5, p[2])
		_r(c, x + 1, 174, 6, 17, p[1])
		_r(c, x + 1, 175, 2, 13, p[3])
		_r(c, x + 20, 176, 6, 12, p[1])
		_r(c, x + 11, 176, 6, 2, SOOT)
		_r(c, x + 8, 178, 12, 2, SOOT)
		_r(c, x + 6, 180, 15, 5, SOOT)
		_r(c, x + 11, 172, 5, 4, p[3])
		_r(c, x + 12, 173, 3, 1, BRASS)
		_r(c, x + 2, 185, 5, 2, p[2])

func _side_arches(c, p: Array) -> void:
	_r(c, 184, 256, 83, 96, _alpha(SOOT, 0.43))
	_r(c, 188, 256, 75, 96, _alpha(SOOT, 0.71))
	_r(c, 252, 256, 9, 96, p[0])
	for y in range(256, 352, 24):
		_r(c, 254, y, 11, 5, p[1])
		_r(c, 255, y + 1, 8, 1, p[3])
		_r(c, 255, y + 5, 6, 3, p[2])
		_r(c, 255, y + 8, 4, 2, p[2])
		_r(c, 255, y + 17, 5, 3, p[1])
		_r(c, 258, y + 20, 4, 4, p[1])

func _inlay(c, x: int, y: int, upright: bool, p: Array) -> void:
	if upright:
		_r(c, x - 22, y - 2, 44, 5, p[1])
		_r(c, x - 22, y - 1, 44, 2, p[3])
		_r(c, x - 16, y, 32, 1, BRASS)
		_r(c, x - 16, y - 1, 4, 2, GOLD)
		_r(c, x + 12, y - 1, 4, 2, GOLD)
	else:
		_r(c, x - 2, y - 22, 5, 44, p[1])
		_r(c, x - 1, y - 22, 2, 44, p[3])
		_r(c, x, y - 16, 1, 32, BRASS)
		_r(c, x - 1, y - 16, 2, 4, GOLD)
		_r(c, x - 1, y + 12, 2, 4, GOLD)
	_r(c, x - 3, y - 1, 7, 3, BRASS)
	_r(c, x - 1, y - 3, 3, 7, BRASS)
	_r(c, x - 2, y, 5, 1, GOLD)
	_r(c, x, y - 2, 1, 5, GOLD)
	_r(c, x, y, 1, 1, PALE)

func _rail(c, x: int, y: int, length: int, upright: bool, p: Array) -> void:
	var w = 11 if upright else length
	var h = length if upright else 11
	_r(c, x, y, w, h, p[0])
	_r(c, x, y, 3 if upright else w, h if upright else 3, p[3])
	_r(c, x, y, 1 if upright else w, h if upright else 1, p[4])
	if upright:
		_r(c, x + 8, y, 2, h, p[2])
	else:
		_r(c, x, y + 7, w, 3, p[2])
	for offset in range(1, length - 3, 7):
		var px = x + (3 if upright else offset)
		var py = y + (offset if upright else 3)
		_r(c, px, py, 6 if upright else 3, 3 if upright else 6, p[2])
		_r(c, px, py, 5 if upright else 1, 1 if upright else 4, p[3])
	for offset in range(0, length, 24):
		var px = x + (0 if upright else offset)
		var py = y + (offset if upright else 0)
		var span = mini(6, length - offset)
		_r(c, px, py, 11 if upright else span, span if upright else 11, p[1])
		_r(c, px, py, 9 if upright else span, span if upright else 7, p[3])
		_r(c, px, py, 9 if upright else span, 1, p[4])
		_r(c, px + 1, py + 2, 2, 2, BRASS)

func corridor(c, theme: String, dir: String) -> void:
	var p = _stone(theme)
	if dir == "E":
		_arcade(c, p)
		_pavers(c, 448, 104, 112, 64, p)
		for x in [456, 476, 504, 532, 552]:
			_inlay(c, x, 136, false, p)
		_r(c, 448, 115, 112, 3, _alpha(SOOT, 0.36))
		_r(c, 448, 153, 112, 4, _alpha(SOOT, 0.36))
		_rail(c, 448, 104, 112, false, p)
		_rail(c, 448, 157, 112, false, p)
		_ivy(c, 453, 157, false, 1, p)
		_ivy(c, 487, 162, false, 1, p)
		_ivy(c, 532, 105, false, 1, p)
		_ivy(c, 527, 169, true, -1, p)
		for x in [461, 493, 525, 550]:
			_lamp(c, x, 110, 0.0, float(x))
	elif dir == "S":
		_side_arches(c, p)
		_pavers(c, 192, 256, 64, 96, p)
		for y in [262, 280, 304, 328, 346]:
			_inlay(c, 224, y, true, p)
		_r(c, 202, 256, 4, 96, _alpha(SOOT, 0.37))
		_r(c, 242, 256, 4, 96, _alpha(SOOT, 0.37))
		_rail(c, 192, 256, 96, true, p)
		_rail(c, 245, 256, 96, true, p)
		_ivy(c, 197, 264, true, -1, p)
		_ivy(c, 248, 282, true, 1, p)
		_ivy(c, 197, 315, true, -1, p)
		_ivy(c, 251, 329, true, 1, p)
		_lamp(c, 197, 277, 0.0, 1.0)
		_lamp(c, 250, 299, 0.0, 2.0)
		_lamp(c, 197, 324, 0.0, 3.0)
		_lamp(c, 250, 343, 0.0, 4.0)

func _band(c, at: Vector2i, side: bool, u: int, v: int, w: int, h: int, ink: Color) -> void:
	if side:
		_r(c, at.x + v, at.y + u, h, w, ink)
	else:
		_r(c, at.x + u, at.y + v, w, h, ink)

func _threshold(c, at: Vector2i, side: bool, depth: int, p: Array) -> void:
	_band(c, at, side, -32, -depth, 64, depth * 2, p[1])
	for u in range(-24, 24, 8):
		_band(c, at, side, u, -depth + 1, 7, depth * 2 - 2, p[2])
		_band(c, at, side, u, -depth + 1, 7, 1, p[3])
		_band(c, at, side, u + 2, depth - 3, 3, 1, p[1])
	_band(c, at, side, -24, -2, 48, 4, p[0])
	_band(c, at, side, -23, -2, 46, 1, p[3])
	for u in [-30, 23]:
		_band(c, at, side, u - 2, -depth, 11, depth * 2, p[0])
		_band(c, at, side, u - 1, -depth, 9, depth + 5, p[2])
		_band(c, at, side, u, -depth, 7, 2, p[4])
		_band(c, at, side, u, -4, 7, 5, p[3])
		_band(c, at, side, u, 1, 7, 1, p[4])
		_band(c, at, side, u + 1, -2, 5, 1, BRASS)
		_band(c, at, side, u + 3, -3, 1, 2, GOLD)

func _grille(c, at: Vector2i, side: bool, p: Array, t: float) -> void:
	var steel = p[4].lerp(Color("586076"), 0.52)
	_band(c, at, side, -24, -4, 48, 10, _alpha(SOOT, 0.52))
	for u in range(-21, 22, 6):
		var crown = -7 if absi(u) < 14 else -5
		_band(c, at, side, u, crown, 4, 6 - crown, SOOT)
		_band(c, at, side, u, crown, 2, 5 - crown, steel)
		_band(c, at, side, u + 1, 4, 1, 3, BRASS)
	_band(c, at, side, -24, -5, 48, 3, p[0])
	_band(c, at, side, -23, -5, 46, 1, BRASS)
	_band(c, at, side, -14, -7, 28, 1, GOLD)
	_band(c, at, side, -23, 1, 46, 3, p[0])
	_band(c, at, side, -22, 1, 44, 1, GOLD)
	for u in [-21, -15, -9, 9, 15, 21]:
		_band(c, at, side, u, -4, 1, 1, PALE)
	var x = at.x
	var y = at.y
	_r(c, x - 5, y - 5, 10, 11, SOOT)
	_r(c, x - 4, y - 6, 8, 11, BRASS)
	_r(c, x - 3, y - 5, 6, 1, GOLD)
	_r(c, x - 3, y - 2, 6, 4, Color("8d2443"))
	_r(c, x - 2, y - 3, 4, 6, Color("ba324e"))
	_r(c, x - 2, y - 2, 3, 2, Color("ea5662").lerp(Color("ffad88"), 0.5 + 0.5 * sin(t * 4.0)))
	_r(c, x + 1, y + 1, 2, 1, Color("661b36"))
	_r(c, x - 1, y + 4, 2, 1, GOLD)

func _chevrons(c, at: Vector2i, out: Vector2i, t: float, accent: Color) -> void:
	var across = Vector2i(-out.y, out.x)
	var first = 26 if out.y == -1 else 14
	for i in range(3):
		var center = at - out * (first + i * 11)
		var wave = 0.5 + 0.5 * sin(t * 5.0 + i * 1.25)
		var core = _alpha(accent.lerp(Color("fff5d7"), 0.16 + wave * 0.38), 0.62 + wave * 0.38)
		var glow = _alpha(accent, 0.13 + wave * 0.10)
		for u in range(-5, 6):
			var point = center + across * u + out * (4 - absi(u))
			_r(c, point.x - 1, point.y - 1, 3, 3, glow)
		for u in range(-5, 6):
			var point = center + across * u + out * (4 - absi(u))
			_r(c, point.x - absi(out.x), point.y - absi(out.y), 1 + absi(out.x), 1 + absi(out.y), core)

func gate(c, theme: String, dir: String, locked: bool, t: float, accent: Color) -> void:
	var at = Vector2i(224, 16)
	var out = Vector2i(0, -1)
	var depth = 16
	if dir == "S":
		at = Vector2i(224, 248)
		out = Vector2i(0, 1)
		depth = 8
	elif dir == "E":
		at = Vector2i(440, 136)
		out = Vector2i(1, 0)
		depth = 8
	elif dir == "W":
		at = Vector2i(8, 136)
		out = Vector2i(-1, 0)
		depth = 8
	var p = _stone(theme)
	var side = out.x != 0
	_threshold(c, at, side, depth, p)
	if locked:
		_grille(c, at, side, p, t)
	else:
		_chevrons(c, at, out, t, accent)
	if side:
		var x = at.x - out.x * 2
		_lamp(c, x, at.y - 39, t, 0.2)
		_lamp(c, x, at.y + 43, t, 2.4)
	else:
		var y = at.y + (8 if dir == "N" else -1)
		_lamp(c, at.x - 41, y, t, 0.2)
		_lamp(c, at.x + 41, y, t, 2.4)

func _relic_shadow(c, x: int, y: int) -> void:
	_r(c, x - 17, y + 5, 34, 6, _alpha(SOOT, 0.35))
	_r(c, x - 15, y + 3, 30, 10, _alpha(SOOT, 0.41))
	_r(c, x - 12, y + 6, 24, 5, _alpha(SOOT, 0.56))

func _chest(c, x: int, y: int, t: float) -> void:
	_r(c, x - 14, y - 4, 28, 15, SOOT)
	_r(c, x - 12, y - 9, 24, 7, SOOT)
	_r(c, x - 10, y - 11, 20, 4, Color("62342d"))
	_r(c, x - 11, y - 10, 22, 4, Color("92543c"))
	_r(c, x - 13, y - 6, 26, 5, Color("763c30"))
	_r(c, x - 12, y + 1, 24, 8, Color("4d2930"))
	_r(c, x - 11, y + 2, 22, 3, Color("7b4634"))
	_r(c, x - 11, y + 7, 22, 1, Color("8d5038"))
	_r(c, x - 13, y - 2, 26, 2, BRASS)
	_r(c, x - 13, y - 2, 26, 1, GOLD)
	for dx in [-10, 8]:
		_r(c, x + dx, y - 9, 3, 18, BRASS)
		_r(c, x + dx, y - 9, 2, 8, GOLD)
		_r(c, x + dx, y - 9, 2, 1, PALE)
		_r(c, x + dx, y + 7, 3, 2, GOLD)
	_r(c, x - 4, y - 3, 8, 8, SOOT)
	_r(c, x - 3, y - 3, 6, 7, BRASS)
	_r(c, x - 3, y - 3, 6, 2, GOLD)
	_r(c, x - 1, y, 2, 2, SOOT)
	_r(c, x, y + 2, 1, 1, SOOT)
	var glint = pow(maxf(0.0, sin(t * 2.2)), 10.0)
	_r(c, x + 9, y - 12, 1, 7, _alpha(PALE, glint))
	_r(c, x + 7, y - 9, 5, 1, _alpha(PALE, glint))

func _fountain(c, x: int, y: int, t: float) -> void:
	_r(c, x - 15, y - 3, 30, 12, Color("27343b"))
	_r(c, x - 12, y - 6, 24, 17, Color("435354"))
	_r(c, x - 15, y - 3, 30, 9, Color("73837c"))
	_r(c, x - 12, y - 5, 24, 13, Color("8c9990"))
	_r(c, x - 13, y - 2, 26, 7, Color("274752"))
	_r(c, x - 10, y - 3, 20, 9, Color("35626a"))
	_r(c, x - 12, y + 3, 24, 2, Color("46818a"))
	_r(c, x - 10, y + 7, 20, 1, Color("b1b8a1"))
	for dx in [-10, -5, 4, 9]:
		_r(c, x + dx, y + 9, 2, 1, Color("687c75"))
	_r(c, x - 4, y - 3, 8, 5, Color("233844"))
	_r(c, x - 3, y - 10, 6, 10, Color("6f8781"))
	_r(c, x - 3, y - 10, 2, 9, Color("a7b5a2"))
	_r(c, x - 5, y - 11, 10, 2, Color("b0bfa9"))
	_r(c, x - 4, y - 9, 8, 2, Color("455c60"))
	_r(c, x - 2, y - 14, 4, 3, Color("80b8b9"))
	_r(c, x - 1, y - 15, 2, 2, Color("d0eee0"))
	for sign_x in [-1, 1]:
		for i in range(4):
			var drop = fposmod(t * 1.7 + i * 0.25, 1.0)
			var dx = sign_x * (4 + floori(drop * 5.0))
			var dy = -10 + floori(drop * drop * 13.0)
			_r(c, x + dx, y + dy, 1, 2, Color("90d7d3"))
		var ripple = floori(fposmod(t * 7.0, 4.0))
		_r(c, x + sign_x * 8 - ripple, y + 3, 2 + ripple * 2, 1, _alpha(Color("a8e5dc"), 0.75 - ripple * 0.15))

func _waypoint(c, x: int, y: int, t: float) -> void:
	var light = Color("92f5dd")
	var pulse = 0.5 + 0.5 * sin(t * 3.4)
	c.draw_circle(Vector2(x, y - 4), 16.0, _alpha(light, 0.065 + pulse * 0.05))
	_r(c, x - 13, y + 5, 26, 5, SOOT)
	_r(c, x - 11, y + 3, 22, 7, Color("33444d"))
	_r(c, x - 9, y + 1, 18, 5, Color("677c77"))
	_r(c, x - 12, y + 5, 24, 2, Color("52665f"))
	_r(c, x - 9, y + 7, 18, 1, BRASS)
	_r(c, x - 6, y + 7, 12, 1, GOLD)
	_r(c, x - 3, y + 3, 6, 2, Color("23494e"))
	var widths = [2, 4, 6, 8, 10, 12, 12, 11, 9, 7, 5, 3]
	for i in range(widths.size()):
		var w = widths[i]
		var left = x - (w >> 1)
		var py = y - 20 + i * 2
		_r(c, left, py, w, 2, Color("28616f"))
		_r(c, left, py, maxi(1, w - 2), 2, Color("4fb5b3"))
		var face = mini(w, 2 + i % 3)
		_r(c, left, py, face, 2, light)
		if w >= 7:
			_r(c, left + 3, py, 2, 2, _alpha(Color("c2ffee"), 0.34 + pulse * 0.31))
	_r(c, x - 1, y - 20, 2, 2, Color("e2fff2"))
	_r(c, x - 5, y - 9, 2, 3, Color("defcef"))
	for i in range(3):
		var py = y - 4 - floori(fposmod(t * 8.0 + i * 5.0, 15.0))
		var px = x + [-10, 10, 7][i]
		_r(c, px, py, 1, 1, _alpha(light, 0.38 + pulse * 0.55))

func relic(c, kind: String, t: float) -> void:
	var x = 224
	var y = 136
	if kind == "cache":
		_relic_shadow(c, x, y)
		_chest(c, x, y, t)
	elif kind == "shrine":
		_relic_shadow(c, x, y)
		_fountain(c, x, y, t)
	elif kind == "start":
		_relic_shadow(c, x, y)
		_waypoint(c, x, y, t)