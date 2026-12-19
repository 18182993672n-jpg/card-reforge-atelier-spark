extends RefCounted

const INK = Color("151222")
const SHADE = Color("202032")
const MOSS = Color("37584a")
const LEAF = Color("547650")
const JADE = Color("83a35f")
const DEW = Color("c5d892")
const BASALT = Color("39364f")
const SLATE = Color("56506d")
const QUARTZ = Color("8982a3")

func _r(c: CanvasItem, x: int, y: int, w: int, h: int, color: Color) -> void:
	if w > 0 and h > 0:
		c.draw_rect(Rect2(x, y, w, h), color)

func _poly(c: CanvasItem, x: int, y: int, coords: Array, color: Color) -> void:
	var points = PackedVector2Array()
	for i in range(0, coords.size(), 2):
		points.append(Vector2(x + int(coords[i]), y + int(coords[i + 1])))
	c.draw_colored_polygon(points, color)

func _oval(c: CanvasItem, x: int, y: int, rx: int, ry: int, color: Color) -> void:
	for dy in range(-ry, ry + 1):
		var q = float(dy) / float(ry + 1)
		var dx = roundi(rx * sqrt(1.0 - q * q))
		_r(c, x - dx, y + dy, 2 * dx + 1, 1, color)

func _ground(c: CanvasItem, mine: bool, rng: RandomNumberGenerator) -> void:
	var earth = Color("35334a") if mine else Color("303a3a")
	var dark = Color("302e43") if mine else Color("2b3535")
	var middle = Color("3a384e") if mine else Color("36413d")
	var dust = Color("423e54") if mine else Color("3c4942")
	var fleck = Color("524a60") if mine else Color("49564b")
	_r(c, 0, 0, 480, 270, earth)
	for y in range(0, 270, 5):
		for x in range(-16, 480, 16):
			var wave = sin(x * 0.034 + y * 0.031) + cos(x * 0.016 - y * 0.047)
			var shift = rng.randi_range(-5, 5)
			if wave + rng.randf_range(-0.8, 0.8) > 0.8:
				_r(c, x + shift, y, rng.randi_range(12, 23), 5, middle)
			elif wave < -0.45:
				_r(c, x + shift, y + 1, rng.randi_range(11, 24), 4, dark)
	for i in range(135):
		var x = rng.randi_range(5, 475)
		var y = rng.randi_range(31, 263)
		var w = rng.randi_range(4, 23)
		_r(c, x, y, w, 1, middle)
		_r(c, x + 2, y + 1, w - 2, 1, dust)
		_r(c, x + 4, y + 2, w >> 1, 1, dust)
		if i % 3 == 0:
			_r(c, x + 3, y + 4, 2, 1, fleck)
	for i in range(39):
		var y = rng.randi_range(62, 238)
		var drift = roundi(sin(y * 0.037) * 37.0)
		var x = 240 + drift + rng.randi_range(-89, 89)
		var w = rng.randi_range(7, 22)
		var h = rng.randi_range(3, 8)
		_poly(c, x, y, [0, 2, 4, 0, w - 3, 0, w, 2, w - 2, h, 1, h, -2, h - 2], dark)
		_r(c, x + 1, y + 1, w - 4, h - 2, middle)
		_r(c, x + 4, y + 1, w - 8, 1, dust)
		_r(c, x + w - 5, y + 2, 1, 2, earth)
	for i in range(390):
		var x = rng.randi_range(1, 477)
		var y = rng.randi_range(28, 268)
		var color = fleck if i % 6 == 0 else dark if i % 2 == 0 else dust
		_r(c, x, y, rng.randi_range(1, 3), 1, color)
		if i % 12 == 0:
			_r(c, x + 1, y + 1, 1, 1, middle)

func _fern(c: CanvasItem, x: int, y: int, bright: bool, flip: int) -> void:
	var stem = JADE if bright else LEAF
	var edge = DEW if bright else JADE
	_poly(c, x, y, [-7, -6, -3, -5, 0, -4, 1, -10, 4, -13, 6, -12, 5, -6, 9, -8, 10, -6, 5, -2, 3, 0, -1, 0, -4, -3, -7, -4], INK)
	for i in range(5):
		var px = x + (i >> 1) * flip
		_r(c, px, y - i * 2 - 1, 1, 2, stem)
		_r(c, px - 3, y - i * 2 - 1, 3, 1, MOSS)
		_r(c, px + 1, y - i * 2 - 2, 2 + i % 3, 1, stem)
	_r(c, x + 3 * flip, y - 11, 2, 1, edge)
	_r(c, x - 5, y - 5, 2, 1, stem)
	_r(c, x + 5, y - 5, 2, 1, edge)

func _crown(c: CanvasItem, x: int, y: int, w: int, h: int, rng: RandomNumberGenerator) -> void:
	var dark = Color("192734")
	var base_color = Color("254337")
	var face = Color("335442")
	_poly(c, x, y, [-w, -2, -w + 2, -h + 4, -w + 7, -h + 3, -w + 9, -h, w - 8, -h, w - 6, -h + 3, w - 2, -h + 4, w, 0, w - 3, h - 3, w - 8, h - 2, w - 10, h, -w + 8, h, -w + 5, h - 3, -w + 2, h - 3], INK)
	_oval(c, x, y, w - 2, h - 2, dark)
	_oval(c, x - 1, y - 2, w - 4, h - 4, base_color)
	for i in range(18):
		var dx = rng.randi_range(5 - w, w - 6)
		var dy = rng.randi_range(4 - h, h - 5)
		if float(dx * dx) / float(w * w) + float(dy * dy) / float(h * h) > 0.72:
			continue
		var px = x + dx
		var py = y + dy
		var k = LEAF if dy < 0 and i % 3 == 0 else face if dy < 2 else base_color
		_r(c, px - 2, py, 5, 2, dark)
		_r(c, px - 3, py - 1, 6, 1, k)
		_r(c, px - 1, py - 2, 3, 1, k)
		if i % 4 == 0:
			_r(c, px - 1, py - 2, 2, 1, JADE if dy < 0 else LEAF)
			_r(c, px + 2, py - 1, 1, 1, MOSS)

func _tree(c: CanvasItem, x: int, y: int, w: int, h: int, rng: RandomNumberGenerator) -> void:
	_poly(c, x, y, [-w + 1, h - 1, -8, h - 6, -6, 1, -5, -4, 7, -3, 7, h - 5, w - 3, h - 1, 7, h - 1, 2, h + 2, -1, h + 1, -1, h, -7, h + 1], INK)
	_r(c, x - 4, y, 8, h, Color("3e343d"))
	_r(c, x - 3, y + 2, 2, h - 3, Color("645448"))
	_r(c, x + 2, y + h - 6, 1, 5, Color("78624f"))
	_r(c, x - 9, y + h - 1, 6, 1, Color("5b5147"))
	_r(c, x + 1, y + h, 5, 1, MOSS)
	_crown(c, x, y - 3, w, h - 2, rng)
	_crown(c, x - (w >> 2), y + 1, (w >> 1) + 2, h - 6, rng)
	_crown(c, x + (w >> 2), y - 7, (w >> 1) + 2, h - 7, rng)

func _grove(c: CanvasItem, rng: RandomNumberGenerator) -> void:
	_poly(c, 0, 0, [0, 0, 480, 0, 480, 270, 0, 270, 0, 235, 26, 241, 58, 235, 115, 240, 172, 234, 221, 239, 278, 235, 335, 239, 388, 234, 446, 240, 451, 203, 446, 160, 450, 111, 446, 64, 425, 57, 386, 56, 340, 60, 305, 53, 261, 55, 215, 59, 164, 53, 117, 60, 68, 54, 29, 63, 32, 101, 28, 142, 32, 193, 28, 237, 0, 239], INK)
	for x in range(4, 480, 28):
		_crown(c, x, 24 + rng.randi_range(-4, 5), 22, 15, rng)
	for y in range(61, 236, 19):
		_tree(c, 12 + rng.randi_range(-2, 3), y, 18, 16, rng)
		_tree(c, 466 + rng.randi_range(-2, 3), y + 7, 18, 16, rng)
	for x in range(9, 480, 23):
		if x < 204 or x > 277:
			_tree(c, x, 43 + rng.randi_range(-3, 2), rng.randi_range(15, 21), 16, rng)
		_tree(c, x + 5, 253 + rng.randi_range(-2, 4), rng.randi_range(16, 22), 17, rng)
	for x in range(27, 463, 17):
		_fern(c, x, 248 + rng.randi_range(-2, 5), x % 3 == 0, 1 - 2 * (x % 2))
		if x < 146 or x > 335:
			_fern(c, x, 61, x % 4 == 0, 1)
	for y in range(74, 228, 27):
		_fern(c, 24, y + 3, true, -1)
		_fern(c, 457, y + 11, y % 2 == 0, 1)
	for i in range(64):
		var x = rng.randi_range(5, 475)
		var y = rng.randi_range(33, 60) if i % 2 == 0 else rng.randi_range(238, 267)
		if x > 157 and x < 322 and y < 64:
			continue
		_r(c, x, y, 2, 2, Color("3d6651"))
		_r(c, x, y, 2, 1, JADE)
		if i % 3 == 0:
			_r(c, x + 1, y, 1, 1, DEW)

func _ridge(c: CanvasItem, x: int, y: int, w: int, h: int, rng: RandomNumberGenerator) -> void:
	_poly(c, x, y, [0, 4, 6, 0, w - 7, 0, w, 5, w - 2, h - 4, w - 7, h, 5, h, 0, h - 5], INK)
	_poly(c, x, y, [2, 5, 7, 1, w - 8, 1, w - 2, 5, w - 6, 9, 6, 10], SLATE)
	_poly(c, x, y, [6, 10, w - 6, 9, w - 3, 6, w - 5, h - 4, w - 9, h - 2, 7, h - 1, 3, h - 6], BASALT)
	_r(c, x + 8, y + 2, w - 17, 1, QUARTZ)
	_r(c, x + 4, y + 5, 6, 1, QUARTZ)
	_r(c, x + 8, y + h - 4, w - 17, 2, SHADE)
	for i in range(7):
		var px = x + rng.randi_range(7, w - 8)
		var py = y + rng.randi_range(4, h - 4)
		_r(c, px, py, rng.randi_range(1, 4), 1, SLATE if py > y + 9 else BASALT)
		_r(c, px + 1, py + 1, 1, 2, SHADE)

func _shard(c: CanvasItem, x: int, y: int, w: int, h: int, tip: int, violet: bool) -> void:
	var side = Color("51378d") if violet else Color("294a87")
	var face = Color("8460ce") if violet else Color("4176bf")
	var lit = Color("bf93f4") if violet else Color("75cde9")
	var shine = Color("efccff") if violet else Color("c8fcff")
	var half = w >> 1
	_poly(c, x, y, [-half - 1, -2, tip - 3, -h + 5, tip, -h, tip + 5, -h + 4, half + 2, -3, 3, 0, -3, 0], INK)
	_poly(c, x, y, [-half, -3, tip - 2, -h + 5, tip, -h + 1, tip + 4, -h + 5, half, -3, 2, -1, -2, -1], side)
	_poly(c, x, y, [-half, -3, tip - 2, -h + 5, tip, -h + 1, tip + 1, -h + 7, 0, -2], face)
	_poly(c, x, y, [tip - 2, -h + 5, tip, -h + 1, tip + 4, -h + 5, tip + 1, -h + 8], lit)
	_r(c, x + tip, y - h + 2, 1, 4, shine)
	_r(c, x + tip - 1, y - h + 8, 1, 3, lit)
	_r(c, x - 1, y - 4, 2, 1, lit)

func _crystals(c: CanvasItem, x: int, y: int, violet: bool) -> void:
	_oval(c, x, y - 1, 12, 4, INK)
	_r(c, x - 9, y + 1, 17, 1, Color("494364"))
	_shard(c, x + 5, y - 1, 7, 14, 4, not violet)
	_shard(c, x - 1, y, 10, 24, -3, violet)
	_shard(c, x - 7, y + 1, 6, 11, -4, not violet)
	_r(c, x + 7, y + 1, 3, 1, QUARTZ)
	_r(c, x - 12, y, 2, 1, SLATE)

func _magma(c: CanvasItem, rng: RandomNumberGenerator) -> void:
	_r(c, 0, 0, 480, 49, INK)
	_r(c, 0, 39, 28, 203, INK)
	_r(c, 450, 39, 30, 203, INK)
	_r(c, 0, 242, 480, 28, INK)
	_poly(c, 0, 0, [7, 74, 19, 75, 24, 104, 19, 128, 23, 148, 19, 178, 24, 206, 16, 244, 7, 247, 11, 208, 6, 176, 10, 146, 6, 124, 10, 102], Color("612b42"))
	_poly(c, 0, 0, [11, 77, 17, 80, 21, 104, 16, 128, 20, 148, 16, 178, 21, 206, 14, 242, 10, 242, 14, 209, 9, 177, 13, 146, 9, 125, 13, 103], Color("bd4c53"))
	_poly(c, 0, 0, [0, 250, 50, 251, 82, 242, 132, 243, 170, 253, 223, 250, 265, 242, 307, 245, 337, 251, 375, 249, 406, 241, 446, 242, 480, 251, 480, 270, 0, 270], Color("683147"))
	_poly(c, 0, 0, [0, 255, 52, 255, 84, 246, 132, 247, 171, 257, 223, 254, 267, 246, 306, 249, 337, 255, 376, 253, 407, 245, 445, 246, 480, 255, 480, 270, 0, 270], Color("c54e4e"))
	_poly(c, 0, 0, [0, 261, 53, 260, 87, 251, 130, 252, 169, 262, 224, 259, 269, 251, 304, 254, 338, 260, 377, 258, 408, 250, 443, 251, 480, 260, 480, 270, 0, 270], Color("eb714e"))
	for i in range(106):
		var y = rng.randi_range(254, 269)
		var x = rng.randi_range(0, 478)
		_r(c, x, y, rng.randi_range(1, 7), 1, Color("ffb268") if i % 3 == 0 else Color("d7584c"))
	for x in range(-8, 480, 24):
		_ridge(c, x, 27 + rng.randi_range(-6, 1), 31, 24, rng)
		if x < 191 or x > 271:
			_ridge(c, x + 5, 41 + rng.randi_range(-1, 1), 28, 20, rng)
		_ridge(c, x + 4, 232 + rng.randi_range(-1, 3), 26, 18, rng)
	for y in range(63, 231, 19):
		_ridge(c, -5, y, 28, 18, rng)
		_ridge(c, 447, y - 1, 29, 22, rng)
	for x in [53, 100, 144, 327, 373, 424]:
		_crystals(c, x, 58, x % 2 == 0)
	for x in [48, 95, 151, 207, 279, 336, 389, 429]:
		_crystals(c, x, 258, x % 2 == 0)
	for y in [89, 141, 197, 225]:
		_crystals(c, 21, y, false)
		_crystals(c, 462, y + 6, true)
	for y in range(91, 230, 13):
		_r(c, 29 + y % 3, y, 2, 1, Color("9d6889"))
		_r(c, 448, y + 4, 2, 1, QUARTZ)

func _idol(c: CanvasItem, x: int, y: int, mine: bool) -> void:
	var body = SLATE if mine else Color("505955")
	var rim = QUARTZ if mine else Color("859081")
	var inset = Color("9ad9ec") if mine else Color("bada8d")
	_r(c, x - 13, y - 2, 26, 6, INK)
	_r(c, x - 11, y - 3, 22, 4, body)
	_r(c, x - 9, y - 3, 18, 1, rim)
	_poly(c, x, y, [-10, -3, -8, -18, -10, -24, -8, -30, -3, -27, 3, -27, 8, -30, 10, -24, 8, -18, 10, -3], INK)
	_poly(c, x, y, [-8, -4, -5, -15, -6, -20, -8, -24, -7, -27, -3, -24, 3, -24, 7, -27, 8, -24, 6, -20, 5, -15, 8, -4], body)
	_r(c, x - 5, y - 23, 10, 1, rim)
	_r(c, x - 5, y - 20, 4, 2, SHADE)
	_r(c, x + 1, y - 20, 4, 2, SHADE)
	_r(c, x - 4, y - 20, 2, 1, inset)
	_r(c, x + 2, y - 20, 2, 1, inset)
	_r(c, x - 1, y - 17, 2, 4, rim)
	_r(c, x - 4, y - 11, 8, 1, SHADE)
	_r(c, x - 5, y - 9, 1, 4, rim)
	_r(c, x + 3, y - 9, 2, 4, SHADE)

func _opening(c: CanvasItem, color: Color) -> void:
	_poly(c, 240, 46, [-17, 10, -17, -3, -14, -9, -8, -14, 8, -14, 14, -9, 17, -3, 17, 10], color)

func _gate(c: CanvasItem, mine: bool) -> void:
	var stone = SLATE if mine else Color("505e57")
	var light = QUARTZ if mine else Color("879486")
	var side = BASALT if mine else Color("373f42")
	_idol(c, 183, 58, mine)
	_idol(c, 297, 58, mine)
	_poly(c, 240, 46, [-38, 16, -36, 11, -30, 9, -30, -4, -27, -12, -21, -18, -12, -22, 12, -22, 21, -18, 27, -12, 30, -4, 30, 9, 36, 11, 38, 16, 33, 17, -33, 17], INK)
	_poly(c, 240, 46, [-28, 11, -28, -4, -25, -11, -20, -17, -11, -21, 11, -21, 20, -17, 25, -11, 28, -4, 28, 11], stone)
	_poly(c, 240, 46, [-26, -7, -23, -13, -18, -17, -11, -20, 11, -20, 18, -17, 23, -13, 26, -7, 21, -10, 15, -15, 9, -17, -9, -17, -15, -15, -21, -10], light)
	for s in [-1, 1]:
		_poly(c, 240, 46, [s * 11, -21, s * 13, -20, s * 9, -13, s * 7, -13], side)
		_poly(c, 240, 46, [s * 22, -16, s * 23, -15, s * 15, -7, s * 14, -8], side)
		var x = 240 + int(s) * 24
		_r(c, x - 5, 41, 10, 2, side)
		_r(c, x - 5, 43, 10, 1, light)
		_r(c, x - 4, 46, 2, 7, light)
		_r(c, x + 1, 47, 2, 6, side)
		_r(c, x - 6, 53, 12, 2, side)
		_r(c, x - 6, 55, 12, 1, light)
	_opening(c, INK)
	for x in range(226, 256, 4):
		_r(c, x, 39 if x < 232 or x > 248 else 35, 2, 16 if x < 232 or x > 248 else 20, SHADE)
		_r(c, x, 47, 1, 7, side)
	_r(c, 223, 47, 34, 2, SHADE)
	_r(c, 223, 54, 34, 1, side)
	_r(c, 206, 57, 68, 2, side)
	_r(c, 209, 57, 62, 1, light)
	_r(c, 204, 60, 72, 2, stone)
	_r(c, 213, 60, 16, 1, light)
	_r(c, 243, 60, 23, 1, light)
	_poly(c, 240, 29, [-5, -3, 5, -3, 5, 1, 2, 5, -2, 5, -5, 1], side)
	_poly(c, 240, 29, [0, -2, 3, 1, 0, 4, -3, 1], light)
	_r(c, 240, 29, 1, 2, Color("d7b9fb") if mine else DEW)

func _obstacle(c: CanvasItem, box: Rect2, mine: bool, rng: RandomNumberGenerator) -> void:
	var x = roundi(box.position.x)
	var y = roundi(box.position.y)
	var w = roundi(box.end.x) - x
	var h = roundi(box.end.y) - y
	if w < 7 or h < 7:
		_r(c, x, y, w, h, INK)
		_r(c, x + 1, y + 1, w - 2, h - 2, SLATE if mine else MOSS)
		return
	var wall = w * 5 > h * 8
	var crate = not wall and not mine and w >= 12 and h >= 12 and rng.randf() < 0.45
	var face = SLATE if mine else Color("505d56")
	var edge = QUARTZ if mine else Color("7c8e7a")
	var side = BASALT if mine else Color("373e42")
	if crate:
		face = Color("886749")
		edge = Color("bc9567")
		side = Color("594238")
	var lip = clampi(h >> 2, 3, 7)
	var bottom = h - lip
	_poly(c, x, y, [0, lip, lip, 0, w - lip - 1, 0, w - 1, lip, w - 1, h - 3, w - 4, h - 1, 3, h - 1, 0, h - 4], INK)
	_poly(c, x, y, [1, lip + 1, lip + 1, 1, w - lip - 2, 1, w - 2, lip + 1, w - 3, bottom - 1, w - 5, bottom, 3, bottom, 1, bottom - 2], face)
	_r(c, x + 3, y + bottom, w - 6, lip - 1, side)
	_r(c, x + lip + 1, y + 2, w - 2 * lip - 2, 1, edge)
	if crate:
		for dy in range(lip + 2, bottom, 4):
			_r(c, x + 2, y + dy, w - 4, 1, side)
			_r(c, x + 4, y + dy + 1, w - 8, 1, edge)
		for dx in [3, w - 5]:
			_r(c, x + dx, y + lip, 2, h - lip - 2, edge)
			_r(c, x + dx, y + lip + 1, 1, 1, INK)
			_r(c, x + dx, y + h - 3, 1, 1, INK)
	elif wall:
		for dx in range(11, w - 4, 12):
			_r(c, x + dx, y + 2, 1, bottom - 2, side)
			_r(c, x + dx + 1, y + 3, 1, bottom - 4, edge)
			_r(c, x + dx - 4, y + bottom, 1, lip - 1, INK)
	else:
		_poly(c, x, y, [lip, 3, w >> 1, 2, (w >> 1) + 1, lip + 1, w - 3, bottom - 1, w - 6, bottom, (w >> 1) - 1, lip + 2, 3, bottom - 1], side)
		_r(c, x + 2, y + lip, maxi(1, (w >> 1) - 3), 1, edge)
	if not crate:
		for i in range(w >> 2):
			var px = rng.randi_range(x + 3, x + w - 4)
			var py = rng.randi_range(y + 3, y + bottom - 1)
			_r(c, px, py, 2, 1, edge if i % 3 == 0 else side)

func base(c: CanvasItem, mine: bool, seed_num: int, boxes: Array) -> void:
	var rng = RandomNumberGenerator.new()
	rng.seed = seed_num
	_ground(c, mine, rng)
	if mine:
		_magma(c, rng)
	else:
		_grove(c, rng)
	_gate(c, mine)
	for item in boxes:
		if item is Rect2:
			_obstacle(c, item, mine, rng)

func _spark(c: CanvasItem, x: int, y: int, color: Color, strength: float) -> void:
	_r(c, x - 1, y - 1, 3, 3, Color(color, strength * 0.14))
	_r(c, x - 2, y, 5, 1, Color(color, strength * 0.23))
	_r(c, x, y - 2, 1, 5, Color(color, strength * 0.23))
	_r(c, x, y, 1, 1, Color(color, strength))

func paint(c: CanvasItem, mine: bool, t: float, opened: bool) -> void:
	if opened:
		var glow = Color("9edaff") if mine else Color("dcfdaa")
		var deep = Color("474581") if mine else Color("315951")
		var pulse = 0.80 + 0.16 * sin(t * 2.4)
		_opening(c, deep)
		for y in range(33, 56):
			var inset = maxi(0, 42 - y)
			var strength = (float(y - 30) / 29.0) * pulse
			_r(c, 224 + inset, y, 32 - 2 * inset, 1, Color(glow, strength))
		for i in range(9):
			var y = 53 - posmod(floori(t * (5.0 + i % 3)) + i * 7, 18)
			var reach = mini(12, y - 27)
			var x = 240 + roundi(sin(i * 5.2 + t * 0.65) * reach)
			_r(c, x, y, 1 + i % 2, 1, Color(glow, pulse))
		_r(c, 224, 55, 32, 1, Color(glow, pulse))
		_r(c, 217, 58, 46, 1, Color(glow, pulse * 0.4))
		_r(c, 212, 61, 56, 1, Color(glow, pulse * 0.19))
	if mine:
		for x in [49, 96, 140, 323, 369, 420]:
			var strength = 0.52 + 0.43 * sin(t * 2.2 + int(x) * 0.12)
			_spark(c, x, 38, Color("d5e7ff"), strength)
		for i in range(24):
			var x = posmod(i * 73 + floori(t * (3 + i % 4)), 480)
			var y = 264 + i % 4
			var strength = 0.36 + 0.31 * sin(i * 9.4 + t * 3.1)
			_r(c, x, y, 2 + i % 5, 1, Color(Color("ffd289"), strength))
		for i in range(9):
			var phase = fposmod(t * (7 + i % 4) + i * 11.0, 21.0)
			var x = 11 + roundi(sin(t * 1.2 + i) * 3.0) if i < 4 else 32 + i * 45
			var y = (116 + i * 31 if i < 4 else 263) - floori(phase)
			_spark(c, x, y, Color("ffab73"), sin(phase * PI / 21.0) * 0.64)
	else:
		for i in range(25):
			var x = 29 + posmod(i * 97, 425) + roundi(sin(t * 0.63 + i * 3.1) * (4 + i % 7))
			var y = 50 + posmod(i * 61, 194) + roundi(cos(t * 0.82 + i * 1.7) * (3 + i % 5))
			var strength = pow(0.5 + 0.5 * sin(t * (1.6 + i % 4 * 0.26) + i * 3.6), 2)
			if strength > 0.15:
				_spark(c, x, y, Color("e7f5a2") if i % 3 == 0 else Color("b3e298"), strength)
