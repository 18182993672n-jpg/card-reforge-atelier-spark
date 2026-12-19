extends RefCounted

const INK = Color("#160f20")
const SHADOW = Color("#251827")
const BRASS = Color("#916044")
const GOLD = Color("#dea460")
const IVORY = Color("#ffe2a0")
const TEAL = Color("#83f4d7")
const LILAC = Color("#cb99f2")

func base(c: CanvasItem) -> void:
	_room(c)
	_carpet(c)
	_window(c, 111, 30)
	_window(c, 333, 30)
	_books(c, 14, 31, 49)
	_books(c, 418, 30, 49)
	_orrery(c)
	_bench(c)
	_cabinet(c)
	_gate(c)
	_plant(c, 16, 141, false)
	_plant(c, 459, 144, true)
	_candle(c, 151, 75, 7)
	_candle(c, 371, 74, 6)
	_candle(c, 119, 119, 6)


func paint(c: CanvasItem, t: float, stock: Array) -> void:
	_flame(c, 151, 68, t)
	_flame(c, 371, 68, t + 0.7)
	_flame(c, 119, 113, t + 1.4)
	for i in range(3):
		if i >= stock.size() or typeof(stock[i]) != TYPE_COLOR:
			continue
		var hue: Color = stock[i]
		_card(c, 205 + i * 34, 86, hue, i)
		var wink = 0.44 + sin(t * 2.6 + i * 1.9) * 0.27
		_star(c, 212 + i * 34, 76, 2, Color(hue.lightened(0.7), wink))

	var bob = roundi(sin(t * 2.4) * 2.0)
	_arc(c, 79, 118, 25, 8, t * 0.65, 1.6, Color(TEAL, 0.9), 14)
	_arc(c, 79, 118, 25, 8, t * 0.65 + PI, 1.6, Color(TEAL, 0.52), 14)
	_poly(c, [62, 121, 71, 100 + bob, 86, 99 + bob, 96, 121], Color(TEAL, 0.09))
	_card(c, 79, 105 + bob, Color("#36cdb9"), 1)
	for i in range(9):
		var a = t * 0.85 + i * TAU / 9.0
		var px = 79 + roundi(cos(a) * (18 + i % 3 * 3))
		var py = 115 + roundi(sin(a) * 5) - roundi(fposmod(t * (6.0 + i % 3) + i * 3.7, 23.0))
		_box(c, px, py, 1, 1, Color(TEAL, 0.35 + 0.5 * (0.5 + 0.5 * sin(a * 2.0))))
	_star(c, 67, 98 + bob, 2, Color("#c0ffe4"))
	_star(c, 92, 108 - bob, 2, Color(TEAL, 0.72))

	for i in range(4):
		var height = fposmod(t * (5.0 + i) + i * 12.0, 48.0)
		var py = 134 - roundi(height)
		var px = 400 + roundi(sin(height * 0.16 + i * 1.8) * (13.0 - height * 0.15))
		_arc(c, px, py, 7 + i, 6, -2.8, 2.4, Color(LILAC, sin(height * PI / 48.0) * 0.46), 12)
	for i in range(14):
		var height = fposmod(t * (5.0 + i % 4) + i * 8.7, 51.0)
		var px = 400 + roundi(sin(i * 2.41 + t * 0.7) * (18.0 - height * 0.14))
		var py = 134 - roundi(height)
		var alpha = sin(height * PI / 51.0) * 0.86
		if i % 4 == 0:
			_star(c, px, py, 2, Color(LILAC, alpha))
		else:
			_box(c, px, py, 1, 1, Color(Color("#f4dfff"), alpha))
	_box(c, 381, 139, 38, 1, Color(LILAC, 0.45 + sin(t * 2.1) * 0.2))


func _room(c: CanvasItem) -> void:
	_box(c, 0, 0, 480, 270, INK)
	_box(c, 7, 0, 466, 79, Color("#34303c"))
	for y in range(28, 78, 8):
		_box(c, 8, y, 464, 7, Color("#38303e"))
		_box(c, 8, y + 7, 464, 1, Color("#282332"))
		for x in range(18 + y % 3 * 17, 470, 49):
			_box(c, x, y + 1, 1, 6, Color("#2c2634"))
			_box(c, x + 3, y + 2, 19, 1, Color("#403541"))
	for x in [4, 72, 153, 304, 379, 470]:
		_box(c, x - 3, 25, 9, 55, INK)
		_box(c, x - 1, 25, 5, 55, Color("#513535"))
		_box(c, x, 26, 1, 51, Color("#765040"))
	_box(c, 0, 75, 480, 11, SHADOW)
	_box(c, 0, 75, 480, 2, Color("#795039"))
	_box(c, 0, 79, 480, 3, Color("#4c3030"))
	_box(c, 0, 85, 480, 185, Color("#281a24"))

	var planks = [Color("#58382f"), Color("#624033"), Color("#684233"), Color("#553334")]
	for row in range(16):
		var y = 86 + row * 12
		var start = -posmod(row * 43, 71)
		for i in range(8):
			var x = start + i * 71
			var grain = _hash(row * 29 + i * 11)
			var warm = maxf(0.0, 1.0 - absf(x + 35.0 - 213.0) / 235.0 - (y - 86.0) / 305.0)
			var wood: Color = planks[grain % 4]
			wood = wood.lerp(Color("#a46b46"), warm * 0.5)
			_box(c, x, y, 70, 11, wood)
			_box(c, x, y, 70, 1, wood.lightened(0.12))
			_box(c, x, y + 10, 70, 1, wood.darkened(0.21))
			for j in range(4):
				var s = _hash(grain + j * 17)
				var bx = x + 3 + s % 39
				var by = y + 2 + (s / 7 as int) % 7
				_box(c, bx, by, 7 + s % 19, 1, wood.lerp(INK, 0.16))
				if j % 2 == 0:
					_box(c, bx + 4, by + 1, 9 + s % 9, 1, wood.lightened(0.08))
			_box(c, x + 2, y + 3, 1, 1, SHADOW)
			_box(c, x + 66, y + 8, 1, 1, SHADOW)
			if grain % 3 == 0:
				_arc(c, x + 50, y + 5, 7, 2, 0.0, TAU, wood.darkened(0.17), 12)
				_box(c, x + 48, y + 5, 4, 1, wood.darkened(0.23))

	for x in [7, 466]:
		_box(c, x, 86, 7, 184, Color("#3a2631"))
		_box(c, x + 1, 88, 1, 181, Color("#835341"))
		_box(c, x + 5, 88, 1, 181, INK)
	_box(c, 204, 231, 72, 39, Color("#513337"))
	_box(c, 207, 231, 66, 39, Color("#875638"))
	_box(c, 210, 232, 60, 38, Color("#684235"))
	for y in range(235, 270, 8):
		_box(c, 210, y, 60, 1, Color("#442c2c"))
		_box(c, 211, y + 1, 58, 1, Color("#925f43"))
	_box(c, 202, 231, 4, 39, SHADOW)
	_box(c, 274, 231, 4, 39, SHADOW)
	_box(c, 205, 234, 1, 36, GOLD)
	_box(c, 274, 234, 1, 36, BRASS)


func _carpet(c: CanvasItem) -> void:
	_poly(c, [116, 165, 144, 151, 335, 151, 363, 165, 377, 214, 351, 236, 129, 236, 103, 216], INK)
	_poly(c, [118, 164, 146, 151, 333, 151, 361, 164, 374, 213, 349, 233, 131, 233, 106, 213], Color("#a36349"))
	_poly(c, [120, 166, 147, 154, 332, 154, 359, 166, 371, 212, 348, 230, 132, 230, 109, 212], Color("#592a40"))
	_poly(c, [127, 171, 150, 158, 329, 158, 352, 171, 362, 209, 344, 225, 135, 225, 117, 209], GOLD)
	_poly(c, [129, 172, 151, 160, 328, 160, 350, 172, 360, 209, 343, 224, 136, 224, 119, 209], Color("#75364a"))
	for y in range(163, 223, 2):
		var pad = maxi(0, 175 - y) * 2 + maxi(0, y - 206)
		for x in range(135 + pad + y % 5, 345 - pad, 5):
			if _hash(x * 17 + y * 3) % 6 < 4:
				_box(c, x, y, 2, 1, Color("#9b515a") if (x + y) % 7 < 3 else Color("#673045"))
	for x in range(151, 333, 7):
		_box(c, x, 155, 3, 1, Color("#b0755a"))
		_box(c, x, 227, 3, 1, Color("#d3956b"))
	for x in range(136, 347, 4):
		_box(c, x, 232, 1, 2 + x % 3, BRASS)
	_arc(c, 239, 192, 67, 29, 0, TAU, Color("#b87758"), 64)
	_arc(c, 239, 192, 60, 26, 0, TAU, GOLD, 60)
	_arc(c, 239, 192, 43, 19, 0, TAU, Color("#c38765"), 48)
	for i in range(24):
		var a = i * TAU / 24.0
		var x = 239 + roundi(cos(a) * 64)
		var y = 192 + roundi(sin(a) * 28)
		_box(c, x, y, 1, 1, IVORY if i % 3 == 0 else GOLD)
		if i % 3 == 0:
			_line(c, x, y, 239 + roundi(cos(a) * 47), 192 + roundi(sin(a) * 21), BRASS)
	_poly(c, [239, 167, 246, 184, 273, 177, 258, 189, 298, 192, 258, 196, 273, 207, 246, 201, 239, 217, 232, 201, 205, 207, 220, 196, 180, 192, 220, 189, 205, 177, 232, 184], GOLD)
	_poly(c, [239, 168, 240, 191, 272, 177, 251, 192, 298, 192, 241, 194, 272, 207, 239, 196, 239, 217, 237, 194, 205, 207, 228, 193, 180, 192, 237, 190, 205, 177, 238, 188], Color("#ae6751"))
	_disc(c, 239, 192, 8, 6, Color("#502739"))
	_disc(c, 239, 192, 5, 4, GOLD)
	_star(c, 238, 191, 3, IVORY)
	for side in [-1, 1]:
		for i in range(3):
			var x = 239 + side * (85 + i * 9)
			var y = 187 + (i - 1) * (i - 1) * 10
			_star(c, x, y, 3 - i % 2, GOLD)
			_arc(c, x, y, 7, 4, 0, TAU, Color("#b5735d"), 14)
			_line(c, x, y + 5, 239 + side * 80, 211, BRASS)
		_star(c, 239 + side * 75, 175, 3, IVORY)
		_star(c, 239 + side * 75, 210, 3, GOLD)


func _window(c: CanvasItem, x: int, y: int) -> void:
	_arch(c, x, y - 2, 29, 44, INK)
	_arch(c, x, y, 26, 42, Color("#93634d"))
	_arch(c, x, y + 2, 23, 39, Color("#513836"))
	_arch(c, x, y + 4, 20, 36, Color("#162b42"))
	_poly(c, [x-19, y+24, x-10, y+18, x+3, y+24, x+11, y+20, x+19, y+23, x+19, y+40, x-19, y+40], Color("#214659"))
	_poly(c, [x-19, y+36, x-13, y+27, x-8, y+35, x-1, y+30, x+5, y+35, x+11, y+26, x+19, y+35, x+19, y+40, x-19, y+40], Color("#255864"))
	_poly(c, [x-19, y+37, x-10, y+36, x-3, y+39, x+6, y+35, x+14, y+38, x+19, y+36, x+19, y+40, x-19, y+40], Color("#172e38"))
	_star(c, x + 10, y + 15, 3, Color("#a6e0d6"))
	_star(c, x - 10, y + 20, 2, Color("#82b4ba"))
	_box(c, x - 7, y + 12, 1, 1, IVORY)
	_box(c, x + 14, y + 25, 1, 1, TEAL)
	_box(c, x - 1, y + 6, 3, 35, Color("#413239"))
	_box(c, x - 1, y + 7, 1, 34, BRASS)
	_box(c, x - 20, y + 28, 40, 2, SHADOW)
	_box(c, x - 20, y + 28, 40, 1, BRASS)
	_box(c, x - 29, y + 41, 58, 5, INK)
	_box(c, x - 29, y + 41, 58, 2, Color("#a46947"))
	_box(c, x - 25, y + 43, 50, 1, Color("#674137"))


func _books(c: CanvasItem, x: int, y: int, w: int) -> void:
	_box(c, x - 2, y, w + 4, 52, INK)
	_box(c, x, y, w, 50, Color("#694331"))
	_box(c, x + 4, y + 4, w - 8, 43, Color("#271b26"))
	var dyes = [Color("#815148"), Color("#466e65"), Color("#55476c"), Color("#957044"), Color("#3b5262")]
	for row in range(2):
		var rail = y + 23 + row * 21
		for i in range(8):
			var v = _hash(x + row * 13 + i)
			var h = 7 + v % 10
			var bx = x + 5 + i * 5
			var dye: Color = dyes[v % 5]
			_box(c, bx, rail - h, 4, h, dye)
			_box(c, bx, rail - h, 1, h, dye.lightened(0.28))
			_box(c, bx + 1, rail - h + 2, 2, 1, GOLD if v % 3 == 0 else dye.lightened(0.35))
			if h > 12:
				_box(c, bx + 1, rail - 4, 2, 1, dye.lightened(0.28))
		_box(c, x + 3, rail, w - 6, 3, BRASS)
		_box(c, x + 3, rail + 2, w - 6, 1, INK)
	_box(c, x - 2, y, w + 4, 2, GOLD)
	_box(c, x + 1, y + 4, 1, 45, BRASS)
	_box(c, x + w - 3, y + 4, 1, 45, BRASS)


func _orrery(c: CanvasItem) -> void:
	_poly(c, [179, 28, 201, 20, 278, 20, 300, 28, 300, 62, 278, 73, 201, 73, 179, 62], INK)
	_poly(c, [182, 29, 202, 23, 277, 23, 297, 29, 297, 60, 277, 70, 202, 70, 182, 60], Color("#674436"))
	_poly(c, [185, 31, 205, 26, 274, 26, 294, 31, 294, 59, 274, 67, 205, 67, 185, 59], Color("#292735"))
	for x in [193, 285]:
		_star(c, x, 45, 5, GOLD)
		_star(c, x + 4, 55, 2, BRASS)
	_arc(c, 239, 47, 38, 24, 0, TAU, BRASS, 54)
	_arc(c, 239, 47, 35, 22, 0, TAU, GOLD, 54)
	_arc(c, 239, 47, 28, 20, 0, TAU, Color("#694d53"), 44)
	for i in range(20):
		var a = i * TAU / 20
		_box(c, 239 + roundi(cos(a) * 33), 47 + roundi(sin(a) * 20), 1, 1, GOLD)
	_disc(c, 239, 46, 16, 16, Color("#9b6950"))
	_disc(c, 238, 45, 14, 14, Color("#e1bc80"))
	_disc(c, 237, 43, 12, 11, Color("#f4d79b"))
	_disc(c, 232, 43, 4, 3, Color("#d9b180"))
	_disc(c, 231, 42, 3, 2, Color("#e7c58d"))
	_disc(c, 243, 39, 4, 3, Color("#e3bb85"))
	_disc(c, 241, 50, 5, 3, Color("#cda277"))
	_box(c, 239, 49, 5, 1, Color("#e8c68f"))
	_poly(c, [207, 51, 224, 55, 249, 53, 270, 42, 260, 52, 246, 57, 223, 59], BRASS)
	_line(c, 210, 52, 225, 56, GOLD)
	_line(c, 225, 56, 247, 54, IVORY)
	_line(c, 247, 54, 268, 44, GOLD)
	_disc(c, 265, 45, 3, 3, GOLD)
	_box(c, 264, 43, 2, 1, IVORY)
	_disc(c, 215, 54, 2, 2, Color("#8acec3"))


func _cabinet(c: CanvasItem) -> void:
	_poly(c, [181, 100, 190, 96, 289, 96, 299, 102, 291, 108, 185, 108], Color("#2d1b26"))
	_box(c, 185, 70, 109, 35, INK)
	_box(c, 189, 68, 101, 33, Color("#785044"))
	_box(c, 187, 71, 105, 29, Color("#976343"))
	for i in range(3):
		var x = 205 + 34 * i
		_box(c, x - 15, 74, 30, 23, SHADOW)
		_box(c, x - 13, 75, 26, 20, Color("#3d2c3b"))
		_poly(c, [x-13, 92, x, 81, x+13, 92, x+13, 95, x-13, 95], Color("#4f3545"))
		_box(c, x - 6, 92, 12, 2, BRASS)
		_box(c, x - 4, 92, 8, 1, GOLD)
		_box(c, x - 14, 75, 1, 20, Color("#c48b57"))
	_box(c, 185, 69, 109, 2, GOLD)
	_box(c, 183, 98, 113, 2, Color("#dea56c"))
	_box(c, 187, 102, 105, 2, BRASS)
	for x in [191, 222, 256, 287]:
		_star(c, x, 100, 2, IVORY)


func _bench(c: CanvasItem) -> void:
	_poly(c, [32, 132, 116, 132, 133, 145, 118, 153, 40, 152, 27, 145], Color("#37232c"))
	_box(c, 37, 126, 10, 22, INK)
	_box(c, 111, 126, 10, 21, INK)
	for x in [39, 113]:
		_box(c, x, 128, 5, 18, Color("#684033"))
		_box(c, x, 135, 2, 9, BRASS)
		_box(c, x, 144, 6, 2, GOLD)
	_box(c, 44, 140, 69, 4, SHADOW)
	_poly(c, [31, 117, 39, 102, 119, 102, 128, 117, 128, 132, 122, 136, 36, 136, 31, 132], INK)
	_poly(c, [33, 117, 41, 104, 117, 104, 126, 117, 121, 124, 38, 124], Color("#a86b48"))
	_poly(c, [39, 118, 44, 106, 114, 106, 121, 117, 116, 122, 43, 122], Color("#725248"))
	_poly(c, [34, 121, 39, 125, 120, 125, 125, 121, 125, 130, 120, 133, 39, 133, 34, 130], Color("#653a31"))
	_box(c, 39, 125, 81, 1, GOLD)
	_box(c, 46, 128, 66, 3, Color("#4a2c2f"))
	for x in [43, 62, 96, 115]:
		_star(c, x, 129, 2, BRASS)
	_star(c, 79, 129, 3, GOLD)
	_disc(c, 79, 117, 27, 7, Color("#3d655c"))
	_arc(c, 79, 117, 27, 7, 0, TAU, Color("#92d5b9"), 44)
	_arc(c, 79, 117, 20, 5, 0, TAU, Color("#509f91"), 32)
	_line(c, 60, 119, 88, 112, Color("#68ac97"))
	_line(c, 70, 112, 98, 119, Color("#68ac97"))
	_line(c, 60, 119, 98, 119, Color("#68ac97"))
	_bottle(c, 45, 111, Color("#488c84"))
	_bottle(c, 52, 113, Color("#8e648f"))
	_poly(c, [99, 113, 109, 109, 116, 113, 109, 117, 99, 117], SHADOW)
	_poly(c, [99, 112, 107, 110, 112, 110, 115, 113, 108, 115, 103, 114, 99, 115], Color("#e1b878"))
	_line(c, 107, 111, 108, 114, BRASS)
	_box(c, 101, 113, 3, 1, BRASS)


func _gate(c: CanvasItem) -> void:
	_disc(c, 400, 143, 38, 8, Color("#38243a"))
	_arch(c, 400, 60, 34, 82, INK)
	_arch(c, 400, 62, 31, 79, Color("#885c53"))
	_arch(c, 400, 65, 28, 76, Color("#56405b"))
	_arch(c, 400, 69, 24, 72, Color("#b17a72"))
	_arch(c, 400, 72, 22, 68, Color("#2a1c38"))
	_arch(c, 400, 77, 19, 61, Color("#402653"))
	_arch(c, 400, 85, 15, 53, Color("#54366e"))
	_arch(c, 400, 98, 11, 40, Color("#684682"))
	for d in [-1, 1]:
		var x = 400 + d * 27
		_box(c, x - 4, 89, 8, 47, Color("#684b62"))
		_box(c, x - 4, 90, 2, 45, Color("#a77d77"))
		_box(c, x + 2, 90, 2, 45, Color("#46324e"))
		for y in [91, 103, 115, 127]:
			_box(c, x - 5, y, 10, 2, SHADOW)
			_box(c, x - 4, y + 1, 7, 1, Color("#bd8c7b"))
			_star(c, x, y + 6, 2, LILAC if y == 103 else BRASS)
		_line(c, x, 87, 400 + d * 19, 71, GOLD)
		_line(c, 400 + d * 18, 70, 400 + d * 7, 64, BRASS)
		_box(c, x - 6, 134, 12, 5, INK)
		_box(c, x - 5, 135, 10, 2, GOLD)
	_poly(c, [400, 58, 407, 64, 404, 72, 400, 75, 396, 72, 393, 64], INK)
	_poly(c, [400, 60, 405, 65, 400, 72, 395, 65], GOLD)
	_star(c, 400, 65, 3, Color("#ffe0ef"))
	_poly(c, [373, 137, 427, 137, 435, 144, 431, 148, 369, 148, 365, 145], INK)
	_poly(c, [374, 138, 426, 138, 432, 144, 368, 144], Color("#77566e"))
	_box(c, 370, 145, 60, 2, Color("#9c727c"))
	_arc(c, 400, 141, 22, 2, 0, TAU, LILAC, 28)


func _card(c: CanvasItem, x: int, y: int, hue: Color, kind: int) -> void:
	var light = hue.lightened(0.57)
	_disc(c, x, y + 1, 13, 12, Color(hue, 0.12))
	_poly(c, [x-8, y-9, x-6, y-11, x+6, y-11, x+8, y-9, x+8, y+9, x+6, y+11, x-6, y+11, x-8, y+9], INK)
	_box(c, x - 7, y - 9, 14, 18, hue.darkened(0.43))
	_box(c, x - 6, y - 10, 12, 1, light)
	_box(c, x - 6, y + 9, 12, 1, hue)
	_box(c, x - 6, y - 8, 1, 16, light)
	_box(c, x + 5, y - 8, 1, 16, hue.lightened(0.22))
	_box(c, x - 4, y - 7, 8, 14, hue.darkened(0.69))
	match kind:
		0:
			_disc(c, x, y - 1, 4, 4, hue)
			_disc(c, x + 2, y - 3, 3, 3, hue.darkened(0.69))
			_box(c, x - 3, y, 1, 1, light)
		1:
			_poly(c, [x, y-6, x+4, y-1, x, y+5, x-4, y-1], hue)
			_poly(c, [x, y-6, x+1, y-1, x, y+5, x-4, y-1], light)
			_box(c, x, y - 3, 1, 4, Color("#efffd7"))
		2:
			_star(c, x, y - 1, 4, hue)
			_star(c, x, y - 1, 2, light)
			_box(c, x + 2, y + 4, 1, 1, hue)
	_box(c, x - 1, y + 7, 3, 1, light)


func _plant(c: CanvasItem, x: int, y: int, tall: bool) -> void:
	_disc(c, x + 1, y + 2, 12, 4, SHADOW)
	_poly(c, [x-8, y-10, x+8, y-10, x+6, y, x+3, y+2, x-4, y+2, x-7, y-1], INK)
	_poly(c, [x-6, y-9, x+6, y-9, x+5, y-1, x+2, y+1, x-4, y], Color("#a06048"))
	_box(c, x - 5, y - 7, 2, 5, Color("#d28b59"))
	_box(c, x - 7, y - 11, 14, 2, BRASS)
	for i in range(7):
		var dx = -12 + i * 4
		var dy = -17 - _hash(i + x) % 9
		if tall:
			dy -= 5
		_line(c, x, y - 10, x + dx, y + dy, Color("#729262"))
		var direction = -1 if i % 2 == 0 else 1
		var tip = x + dx + direction * (4 + i % 3)
		_poly(c, [x+dx, y+dy+3, tip, y+dy, tip, y+dy-4, x+dx-direction*3, y+dy-2], Color("#243b38"))
		_line(c, x + dx, y + dy + 1, tip, y + dy - 3, Color("#718e60"))
		_box(c, tip, y + dy - 3, 1, 1, Color("#a7a965"))


func _bottle(c: CanvasItem, x: int, y: int, glass: Color) -> void:
	_poly(c, [x-4, y, x-4, y-6, x-2, y-8, x-2, y-11, x+2, y-11, x+2, y-8, x+4, y-6, x+4, y], INK)
	_box(c, x - 2, y - 11, 4, 2, BRASS)
	_box(c, x - 1, y - 9, 2, 4, glass)
	_box(c, x - 3, y - 6, 6, 5, glass)
	_box(c, x - 3, y - 5, 1, 3, glass.lightened(0.6))
	_box(c, x - 1, y - 2, 4, 1, glass.lightened(0.25))


func _candle(c: CanvasItem, x: int, y: int, h: int) -> void:
	_disc(c, x, y + 1, 7, 2, INK)
	_box(c, x - 5, y, 10, 1, GOLD)
	_box(c, x - 3, y - h, 6, h, SHADOW)
	_box(c, x - 2, y - h, 4, h, Color("#cc9266"))
	_box(c, x - 2, y - h, 2, h - 1, IVORY)
	_box(c, x + 1, y - h + 1, 1, 3, Color("#f1b178"))


func _flame(c: CanvasItem, x: int, y: int, t: float) -> void:
	var strength = 0.075 + 0.018 * sin(t * 13.0)
	var gold = Color("#ffc172")
	_disc(c, x, y - 2, 15, 13, Color(gold, strength))
	_disc(c, x, y - 2, 9, 8, Color(gold, strength * 1.5))
	var lean = roundi(sin(t * 9.0))
	_poly(c, [x-2, y-2, x+lean, y-7, x+2, y-3, x+1, y, x-1, y], gold)
	_box(c, x, y - 3, 1, 3, Color("#fff1be"))


func _hash(v: int) -> int:
	var n = posmod(v, 997)
	return (n * n * 41 + n * 173 + 31) % 997


func _box(c: CanvasItem, x: int, y: int, w: int, h: int, col: Color) -> void:
	c.draw_rect(Rect2(x, y, w, h), col)


func _line(c: CanvasItem, x1: int, y1: int, x2: int, y2: int, col: Color) -> void:
	c.draw_line(Vector2(x1, y1), Vector2(x2, y2), col)


func _poly(c: CanvasItem, xy: Array, col: Color) -> void:
	var points = PackedVector2Array()
	for i in range(0, xy.size(), 2):
		points.append(Vector2(xy[i], xy[i + 1]))
	c.draw_colored_polygon(points, col)


func _arch(c: CanvasItem, x: int, y: int, w: int, h: int, col: Color) -> void:
	var a = roundi(w * 0.28)
	var b = roundi(w * 0.61)
	var d = roundi(w * 0.86)
	_poly(c, [x-a, y, x+a, y, x+b, y+3, x+d, y+8, x+w, y+15, x+w, y+h, x-w, y+h, x-w, y+15, x-d, y+8, x-b, y+3], col)


func _arc(c: CanvasItem, x: int, y: int, rx: int, ry: int, start: float, sweep: float, col: Color, steps: int) -> void:
	var points = PackedVector2Array()
	for i in range(steps + 1):
		var a = start + sweep * float(i) / float(steps)
		var p = Vector2(x + roundi(cos(a) * rx), y + roundi(sin(a) * ry))
		if points.is_empty() or points[points.size() - 1] != p:
			points.append(p)
	if points.size() >= 2:
		c.draw_polyline(points, col)


func _disc(c: CanvasItem, x: int, y: int, rx: int, ry: int, col: Color) -> void:
	for dy in range(-ry, ry + 1):
		var f = float(dy) / float(ry)
		var dx = roundi(sqrt(maxf(0.0, 1.0 - f * f)) * rx)
		_box(c, x - dx, y + dy, dx * 2 + 1, 1, col)


func _star(c: CanvasItem, x: int, y: int, r: int, col: Color) -> void:
	_box(c, x, y - r, 1, r * 2 + 1, col)
	_box(c, x - r, y, r, 1, col)
	_box(c, x + 1, y, r, 1, col)