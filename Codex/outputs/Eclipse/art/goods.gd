extends RefCounted

const INK = Color("#21171b")
const DARK = Color("#36221f")
const END_GRAIN = Color("#503021")
const OAK = Color("#76492d")
const OAK_LIGHT = Color("#a06b40")
const GRAIN = Color("#bd8750")
const SHADE = Color("#20131a66")
const CONTACT = Color("#22141bab")
const BRASS_DARK = Color("#765035")
const BRASS = Color("#c8964f")
const GOLD = Color("#f2ca79")
const SPARK = Color("#fff0bc")
const LINEN = Color("#d5b78a")
const TYPE_INK = Color("#6e503c")
const LEAF_DARK = Color("#273127")
const LEAF = Color("#4d6033")
const LEAF_LIGHT = Color("#89924a")
const POT = Color("#6e4833")
const RED = Color("#ad494a")
const ORANGE = Color("#db813a")
const YELLOW = Color("#cfa847")
const BLUE = Color("#487dc0")
const PURPLE = Color("#765399")
const GREEN = Color("#52966b")
const CARD_COLORS = [ORANGE, BLUE, GREEN, RED, PURPLE, YELLOW]
const STOCK_ROWS = [69.0, 133.0, 197.0]

# Call from the static CanvasItem's _draw. Draw stock on a second CanvasItem above it.
func furniture(c:CanvasItem) -> void:
	_wall(c)
	_boundary(c)
	_rug(c, 24, 144, 49, 29, Color("#363449"), Color("#50435b"), Color("#8e7453"))
	_counter(c)
	_rug(c, 356, 64, 83, 48, Color("#63342f"), Color("#743c35"), Color("#ab6943"))
	_sofa(c, 375, 54)
	_tea_table(c, 393, 93)
	for i in range(5):
		_display(c, 155, 69 + i * 32, i)
	for row in range(2):
		_display(c, 211, 90 + row * 26, 5 + row * 2)
		_display(c, 246, 90 + row * 26, 6 + row * 2)

func stock(c:CanvasItem,t:float,items:Array) -> void:
	for i in range(mini(items.size(), STOCK_ROWS.size())):
		if typeof(items[i]) != TYPE_COLOR:
			continue
		var tone: Color = items[i]
		tone.a = 1.0
		var y: float = STOCK_ROWS[i]
		var phase = sin(t * 3.1 + i * 1.8)
		var glow = tone.lightened(0.37)
		_p(c, 155, y, [-5,-10, 4,-10, 7,-7, 7,6, 5,10, -5,10, -7,7, -7,-7], Color(glow, 0.13 + phase * 0.045))
		_r(c, 149.5, y - 7.5, 11, 15.5, Color(glow, 0.19 + phase * 0.06))
		_card(c, 155, y, tone, i * 2 + 1, 1.0, 0.68 + phase * 0.22)
		_r(c, 148, y - 6 - roundf(phase), 0.5, 1, Color(glow, 0.65))
		_r(c, 161.5, y + 2 + roundf(phase), 1, 0.5, Color(glow, 0.74))
		_r(c, 159.5, y - 9.5, 0.5, 0.5, Color(SPARK, 0.58 + phase * 0.36))

func _snap(n:float) -> float:
	return roundf(n * 2.0) * 0.5

func _r(c:CanvasItem,x:float,y:float,w:float,h:float,color:Color) -> void:
	var left = _snap(x)
	var top = _snap(y)
	var right = _snap(x + w)
	var bottom = _snap(y + h)
	if right > left and bottom > top:
		c.draw_rect(Rect2(left, top, right - left, bottom - top), color)

func _p(c:CanvasItem,x:float,y:float,coords:Array,color:Color,sx:float = 1.0,sy:float = 1.0) -> void:
	var points = PackedVector2Array()
	for i in range(0, coords.size(), 2):
		var point = Vector2(_snap(x + coords[i] * sx), _snap(y + coords[i + 1] * sy))
		if points.is_empty() or point != points[points.size() - 1]:
			points.append(point)
	if points.size() > 1 and points[0] == points[points.size() - 1]:
		points.resize(points.size() - 1)
	if points.size() >= 3 and not Geometry2D.triangulate_polygon(points).is_empty():
		c.draw_colored_polygon(points, color)

func _shadow(c:CanvasItem,x:float,y:float,w:float,h:float) -> void:
	_p(c, x, y, [-0.5,-0.15, -0.36,-0.5, 0.31,-0.5, 0.49,-0.26, 0.5,0.21, 0.32,0.5, -0.31,0.5, -0.5,0.22], SHADE, w, h)

func _wood(c:CanvasItem,x:float,y:float,w:float,h:float,key:int,face:Color = OAK) -> void:
	_r(c, x, y, w, h, INK)
	_r(c, x + 1, y + 1, w - 2, h - 2, face)
	_r(c, x + 1, y + 1, w - 2, 0.5, GRAIN)
	_r(c, x + 1, y + h - 2, w - 2, 1, END_GRAIN)
	var span = maxi(1, int(w) - 9)
	var rows = maxi(1, int(h) - 4)
	for i in range(int(w / 5)):
		var xx = x + 2 + (i * 13 + key * 7) % span
		var yy = y + 2 + (i * 3 + key) % rows
		_r(c, xx, yy, minf(2 + i % 5, x + w - 2 - xx), 0.5, face.darkened(0.24))
		if i % 3 == 0:
			_r(c, xx + 1, yy + 0.5, 2, 0.5, face.lightened(0.17))

func _tack(c:CanvasItem,x:float,y:float) -> void:
	_r(c, x, y, 1.5, 1.5, BRASS_DARK)
	_r(c, x, y, 1, 0.5, GOLD)
	_r(c, x + 0.5, y + 0.5, 0.5, 0.5, BRASS)

func _crate(c:CanvasItem,x:float,y:float,w:float,h:float,key:int) -> void:
	_shadow(c, x + w * 0.57, y + h, w + 5, 4)
	_p(c, x, y, [0,1, 3,-2, w,-2, w+3,1, w+3,h-3, w,h, 0,h], INK)
	_p(c, x, y, [1,1, 3,-1.5, w-0.5,-1.5, w+1.5,1], OAK_LIGHT)
	_p(c, x, y, [w,2, w+2,0.5, w+2,h-3.5, w,h-1], END_GRAIN)
	_wood(c, x, y + 1, w, h - 1, key, OAK)
	_r(c, x + 2, y + 3, w - 4, h - 5, END_GRAIN)
	for i in range(1, 4):
		_r(c, x + w * i / 4, y + 3, 0.5, h - 5, DARK)
	for direction in [-1, 1]:
		_p(c, x + w * 0.5, y + 3, [-w*0.31,0, -w*0.20,0, w*0.31,h-6, w*0.21,h-5], OAK_LIGHT, direction)
	_r(c, x + 1, y + h - 2.5, w - 2, 1, OAK_LIGHT)
	_tack(c, x + 1, y + 2)
	_tack(c, x + w - 2.5, y + h - 3)

func _barrel(c:CanvasItem,x:float,y:float,s:float) -> void:
	_shadow(c, x + 0.5, y, 9 * s, 3 * s)
	_p(c, x, y, [-4,-8, -3,-10, 2.5,-10, 4,-8, 4.5,-3, 3,0, -3,0, -4.5,-3], INK, s, s)
	_p(c, x, y, [-3,-8, -2,-9, 2,-9, 3.5,-7.5, 3.5,-3, 2.5,-1, -2.5,-1, -3.5,-3], OAK, s, s)
	_r(c, x - 2 * s, y - 7 * s, 0.5 * s, 6 * s, GRAIN)
	_r(c, x + 1.5 * s, y - 8 * s, 0.5 * s, 7 * s, END_GRAIN)
	for yy in [-7, -3]:
		_r(c, x - 4 * s, y + yy * s, 8 * s, 1 * s, DARK)
		_r(c, x - 3 * s, y + yy * s, 3 * s, 0.5, BRASS_DARK)
	_r(c, x - 2 * s, y - 9 * s, 4 * s, 0.5 * s, GRAIN)

func _plant(c:CanvasItem,x:float,y:float,s:float,key:int,pot_color:Color = POT) -> void:
	_shadow(c, x + s, y - s, 13 * s, 5 * s)
	_p(c, x, y, [-5,-8, 5,-8, 5,-5, 4,-4, 3,0, -3,0, -4,-2, -4,-4, -5,-5], INK, s, s)
	_p(c, x, y, [-3.5,-5, 3.5,-5, 2.5,-1, -2.5,-1], pot_color, s, s)
	_r(c, x - 4.5 * s, y - 7 * s, 9 * s, 1.5 * s, pot_color.lightened(0.24))
	_r(c, x - 2.5 * s, y - 4.5 * s, 0.5 * s, 2.5 * s, pot_color.lightened(0.31))
	_r(c, x + 2 * s, y - 5 * s, s, 3 * s, pot_color.darkened(0.38))
	_r(c, x - 3.5 * s, y - 7.5 * s, 7 * s, s, DARK)
	_p(c, x, y, [-1,-7, -0.5,-20, 0.5,-25, 1.5,-24, 0.5,-15, 1,-7], LEAF_DARK, s, s)
	for i in range(6):
		var side = 1.0 if (i + key) % 2 == 0 else -1.0
		var yy = y - (9 + i * 2.6) * s
		var reach = s * (1.12 - i * 0.085)
		_p(c, x, yy, [0,1, 2,-2, 4,-4, 7,-4, 8,-2, 6,0, 4,0, 2,1], LEAF_DARK, side * reach, s)
		_p(c, x, yy, [0,0, 3,-3, 6,-3.5, 7,-2, 5,-0.5, 2,0.5], LEAF.lightened(i * 0.035), side * reach, s)
		_p(c, x, yy, [2,-0.5, 4,-2.5, 6,-2.5, 4,-1.5], LEAF_LIGHT, side * reach, s)
		if (i + key) % 4 == 0:
			_r(c, x + side * 3.5 * reach, yy - 2.5 * s, s, s, BRASS)

func _bottle(c:CanvasItem,x:float,y:float,tone:Color,kind:int) -> void:
	var w = 2.5 + (kind % 3) * 0.5
	_p(c, x, y, [-1,-7, 1,-7, 1,-5, w,-3.5, w,-1, w-1,0, -w+1,0, -w,-1, -w,-3.5, -1,-5], INK)
	_p(c, x, y, [-0.5,-5, 0.5,-5, w-0.5,-3, w-0.5,-1, -w+0.5,-1, -w+0.5,-3], tone.darkened(0.34))
	_r(c, x - w + 1, y - 2.5, w * 2 - 2, 1.5, tone)
	_r(c, x - 1, y - 7.5, 2, 1, BRASS_DARK)
	_r(c, x - 1, y - 7.5, 1.5, 0.5, BRASS)
	_r(c, x - w + 1, y - 3.5, 0.5, 2, tone.lightened(0.52))
	_r(c, x, y - 2.5, 1.5, 1, LINEN if kind % 2 == 0 else tone.lightened(0.28))

func _frame(c:CanvasItem,x:float,y:float,w:float,h:float,key:int) -> void:
	_r(c, x + 1, y + 1, w, h, SHADE)
	_wood(c, x, y, w, h, key, OAK_LIGHT)
	_r(c, x + 1.5, y + 1.5, w - 3, h - 3, BRASS_DARK)
	_r(c, x + 2.5, y + 2.5, w - 5, h - 5, Color("#485263"))
	_p(c, x + 3, y + h - 3, [0,0, 0,-2, 0.25,-0.68, 0.40,-0.45, 0.67,-0.90, 1,-0.35, 1,0], Color("#8b6652"), w - 6, h - 6)
	_p(c, x + 3, y + h - 3, [0,0, 0.22,-0.24, 0.39,-0.13, 0.68,-0.48, 1,-0.24, 1,0], Color("#493b3d"), w - 6, h - 6)
	_r(c, x + w - 6, y + 3, 1.5, 1, GOLD)
	_r(c, x + 2, y + 1, w - 4, 0.5, BRASS)

func _portrait(c:CanvasItem,x:float,y:float) -> void:
	_wood(c, x, y, 9, 10, 3, OAK_LIGHT)
	_r(c, x + 1.5, y + 1.5, 6, 7, BRASS_DARK)
	_r(c, x + 2, y + 2, 5, 6, Color("#534152"))
	_p(c, x + 4.5, y + 7.5, [-2,0, -2,-1, -0.5,-1.5, -1,-2.5, -0.5,-4, 0.5,-4, 1.5,-3, 0.5,-2, 0.5,-1.5, 2,-1, 2,0], LINEN)
	_r(c, x + 3, y + 6.5, 3, 1, Color("#79474a"))
	_r(c, x + 1.5, y + 1, 5.5, 0.5, BRASS)

func _cabinet(c:CanvasItem,x:float,y:float,w:float,h:float,key:int) -> void:
	_r(c, x + 2, y + 2, w, h - 2, SHADE)
	_wood(c, x + 1, y + 2, w - 2, h - 2, key, END_GRAIN)
	_r(c, x + 3, y + 5, w - 6, h - 9, DARK)
	for i in range(int((w - 8) / 4)):
		var xx = x + 4 + i * 4
		var ht = 3 + (i * 7 + key) % 4
		var tone: Color = CARD_COLORS[(i + key) % CARD_COLORS.size()]
		_r(c, xx, y + h - 4 - ht, 3, ht, INK)
		_r(c, xx + 0.5, y + h - 4 - ht + 0.5, 2, ht - 1, tone.darkened(0.47))
		_r(c, xx + 0.5, y + h - 6, 2, 0.5, BRASS)
		_r(c, xx + 1, y + h - 4 - ht + 1, 0.5, 1, LINEN)
	_wood(c, x, y, w, 5, key, OAK_LIGHT)
	_r(c, x + 2, y + h - 4, w - 4, 1.5, OAK)
	for xx in [x + 1, x + w - 4]:
		_r(c, xx, y + 5, 3, h - 5, INK)
		_r(c, xx + 0.5, y + 5, 1.5, h - 6, OAK)
		_r(c, xx + 0.5, y + h - 2, 2, 0.5, OAK_LIGHT)

func _wall(c:CanvasItem) -> void:
	_crate(c, 89, 42, 9, 8, 2)
	_plant(c, 92, 51, 0.91, 1)
	_cabinet(c, 146, 34, 25, 17, 4)
	_wood(c, 146, 28, 25, 12, 8, OAK)
	_r(c, 148, 38, 21, 0.5, GRAIN)
	_tack(c, 148, 30)
	_tack(c, 167.5, 30)
	_cabinet(c, 175, 35, 35, 16, 2)
	_plant(c, 180, 36, 0.42, 1)
	_bottle(c, 188, 35, GREEN, 2)
	_lamp(c, 202, 36, 0.7)
	_cabinet(c, 217, 35, 55, 16, 7)
	_wood(c, 221, 27, 6, 9, 4, OAK_LIGHT)
	_wood(c, 228, 28, 6, 8, 3, LINEN.darkened(0.2))
	_r(c, 223, 30, 2, 1, BRASS)
	_r(c, 230, 31, 2, 2, BRASS_DARK)
	_bottle(c, 247, 36, PURPLE, 1)
	_plant(c, 266, 37, 0.46, 3)
	_cabinet(c, 331, 39, 11, 12, 1)
	_portrait(c, 332, 32)
	_frame(c, 360, 26, 29, 14, 2)
	_wood(c, 354, 39, 42, 12, 4)
	_r(c, 356, 44, 38, 5, END_GRAIN)
	for i in range(3):
		_wood(c, 356 + i * 13, 44, 12, 4, i + 2, OAK)
		_tack(c, 361 + i * 13, 45)
	_r(c, 355, 49, 2, 2, INK)
	_r(c, 393, 49, 2, 2, INK)
	_plant(c, 362, 42, 0.49, 2)
	_p(c, 376, 41, [-4,-1, 4,-1, 2,1, -2,1], BRASS_DARK)
	_r(c, 373, 39.5, 6, 0.5, GOLD)
	_r(c, 375, 39, 2.5, 1, ORANGE)
	_bottle(c, 386, 42, BLUE, 2)
	_cabinet(c, 405, 38, 25, 11, 8)
	_frame(c, 410, 26, 15, 8, 5)
	_plant(c, 416, 40, 0.50, 0, Color("#514c4d"))
	_wood(c, 438, 42, 11, 8, 3)
	_bottle(c, 441, 43, ORANGE, 1)
	_bottle(c, 446, 43, GREEN, 0)

func _boundary(c:CanvasItem) -> void:
	_plant(c, 15, 110, 1.07, 2)
	_plant(c, 16, 207, 0.94, 3)
	_barrel(c, 76, 248, 1.03)
	_crate(c, 81, 235, 15, 13, 3)
	_crate(c, 83, 230, 13, 11, 4)
	_barrel(c, 103, 247, 0.92)
	_plant(c, 119, 255, 0.90, 0)
	_barrel(c, 142, 257, 0.91)
	_crate(c, 147, 244, 15, 13, 6)
	_p(c, 169, 257, [-6,0, -6,-6, -3,-11, 2,-11, 5,-7, 6,-1, 4,1, -4,1], INK)
	_p(c, 169, 257, [-5,-1, -5,-6, -2,-10, 2,-10, 4,-6, 4.5,-1], Color("#746652"))
	_p(c, 169, 257, [-4,-6, -2,-10, 2,-10, 3,-7, 0,-5], Color("#a08d70"))
	_r(c, 166, 249.5, 6, 1, BRASS_DARK)
	_plant(c, 183, 256, 0.62, 3)
	_plant(c, 397, 255, 1.06, 3)
	_plant(c, 457, 254, 0.65, 2)
	_plant(c, 506, 118, 1.05, 2)
	_plant(c, 512, 251, 1.09, 0)
	_barrel(c, 529, 240, 1.25)
	_crate(c, 518, 243, 15, 12, 4)
	_crate(c, 577, 226, 12, 13, 7)
	_barrel(c, 587, 249, 0.95)
	_plant(c, 588, 256, 1.03, 1)

func _rug(c:CanvasItem,x:float,y:float,w:float,h:float,body:Color,field:Color,trim:Color) -> void:
	_r(c, x + 1, y + 2, w, h, SHADE)
	_r(c, x, y, w, h, INK)
	_r(c, x + 1, y + 1, w - 2, h - 2, body)
	_r(c, x + 2, y + 2, w - 4, h - 4, trim.darkened(0.3))
	_r(c, x + 3, y + 3, w - 6, h - 6, body.darkened(0.2))
	_r(c, x + 5, y + 4, w - 10, h - 8, trim.darkened(0.15))
	_r(c, x + 6, y + 5, w - 12, h - 10, field)
	for i in range(1, int(w) - 5, 3):
		_r(c, x + 2 + i, y + 3.5, 1, 0.5, trim)
		_r(c, x + w - 3 - i, y + h - 4, 1, 0.5, trim)
	for i in range(5, int(h) - 4, 3):
		_r(c, x + 4, y + i, 0.5, 1, trim)
		_r(c, x + w - 4.5, y + i, 0.5, 1, trim)
	for side in [-1, 1]:
		for edge in [-1, 1]:
			var xx = x + w * 0.5 + side * (w * 0.5 - 6)
			var yy = y + h * 0.5 + edge * (h * 0.5 - 6)
			_p(c, xx, yy, [0,0, -7,0, -9,-2, -6,-3, -5,-1, -3,-1, -4,-4, -1,-4, -1,-6, -3,-5, -2,-8, 0,-7], trim, side, edge)
			_p(c, xx - side * 7, yy - edge * 5, [0,-2, 2,0, 0,2, -2,0], trim.darkened(0.15))
	var mid_x = x + w * 0.5
	var mid_y = y + h * 0.5
	_p(c, mid_x, mid_y, [0,-1, 0.29,0, 0,1, -0.29,0], trim.darkened(0.28), w * 0.55, h * 0.29)
	_p(c, mid_x, mid_y, [0,-1, 0.29,0, 0,1, -0.29,0], body, w * 0.49, h * 0.24)

func _counter(c:CanvasItem) -> void:
	_p(c, 10, 112, [1,13, 88,13, 93,20, 93,97, 87,104, 71,104, 68,98, 68,29, 0,29], SHADE)
	_wood(c, 12, 128, 67, 12, 4, END_GRAIN)
	_r(c, 16, 132, 59, 5.5, DARK)
	for i in range(3):
		var xx = 17 + i * 21
		_r(c, xx, 133, 10, 5, END_GRAIN)
		_r(c, xx + 1, 133.5, 4, 2, Color("#6b6550"))
		_r(c, xx + 5.5, 134, 2, 2.5, Color("#82705c"))
		_r(c, xx + 1, 134, 2.5, 0.5, LINEN)
		_r(c, xx - 3, 131, 2, 13, INK)
		_r(c, xx - 2.5, 132, 1, 10.5, OAK)
	_wood(c, 79, 194, 20, 17, 3, END_GRAIN)
	_r(c, 82, 199, 14, 8, DARK)
	_r(c, 81, 207, 16, 2, OAK)
	_p(c, 10, 112, [0,2, 2,0, 87,0, 89,2, 89,86, 87,90, 70,90, 68,87, 68,21, 1,21, 0,19], INK)
	_p(c, 10, 112, [1,2, 3,1, 86,1, 88,3, 88,86, 86,88, 70,88, 69,85, 69,19, 1,19], OAK_LIGHT)
	_r(c, 13, 113.5, 82, 1, GRAIN)
	_r(c, 97, 116, 1, 81, END_GRAIN)
	_r(c, 80, 135, 1, 62, GRAIN)
	_r(c, 11, 130, 67, 2, END_GRAIN)
	_r(c, 81, 198, 16, 1.5, END_GRAIN)
	for i in range(14):
		var xx = 14 + i * 19 % 62
		var yy = 114.5 + i * 7 % 14
		_r(c, xx, yy, 3 + i % 6, 0.5, OAK)
		_r(c, 82 + i * 3 % 9, 136 + i * 17 % 59, 4, 0.5, OAK)
	for point in [Vector2(12,114), Vector2(95,114), Vector2(81,136), Vector2(95,196), Vector2(81,196)]:
		_tack(c, point.x, point.y)
	_bottle(c, 15, 128, Color("#488b9a"), 0)
	_bottle(c, 20, 125, GREEN, 1)
	_bottle(c, 19, 130, ORANGE, 0)
	_spellbook(c, 33, 122)
	_paper(c, 43, 119, 12, 10, true)
	_coins(c, 62, 124)
	_quill_book(c, 81, 121)
	_lamp(c, 91, 144, 0.78)
	_bottle(c, 86, 152, BLUE, 2)
	_bottle(c, 92, 154, PURPLE, 1)
	_paper(c, 83, 160, 12, 11, false)
	_paper(c, 81.5, 162, 12, 11, false)
	_coins(c, 89, 178)
	_balance(c, 88, 191)

func _spellbook(c:CanvasItem,x:float,y:float) -> void:
	_p(c, x + 1, y + 1, [-9,-6, 6,-8, 10,-5, 9,7, 1,9, -9,6], CONTACT)
	_p(c, x, y, [-9,-8, -4,-9, 0,-7, 5,-9, 9,-8, 9,6, 5,7, 0,9, -4,7, -9,7], INK)
	_p(c, x, y, [-8,-7, -4,-8, 0,-6, 5,-8, 8,-7, 8,5, 4,6, 0,8, -4,6, -8,6], BRASS_DARK)
	_p(c, x, y, [-7,-7, -4,-7, -0.5,-5.5, -0.5,6, -4,4.5, -7,5], LINEN)
	_p(c, x, y, [0.5,-5.5, 5,-7, 7,-6, 7,4, 4,4.5, 0.5,6], Color("#5a9ca5"))
	_r(c, x - 0.5, y - 5, 1, 11.5, DARK)
	_r(c, x - 8.5, y - 5.5, 1, 9, GOLD)
	_r(c, x + 7.5, y - 6, 1.5, 10.5, BRASS)
	for i in range(6):
		_r(c, x - 6, y - 4.5 + i * 1.5, 2 + i % 3 * 0.5, 0.5, TYPE_INK)
	_p(c, x + 3.5, y - 0.5, [0,-4, 1,-1, 3,0, 1,1, 0,4, -0.5,1, -2.5,0, -0.5,-1], Color("#a5dad2"))
	_p(c, x + 3.5, y - 0.5, [0,-1.5, 1,0, 0,1.5, -1,0], SPARK)
	_r(c, x + 5.5, y - 4.5, 0.5, 1, SPARK)
	_r(c, x + 2, y + 3, 0.5, 0.5, SPARK)
	_tack(c, x - 8.5, y - 7.5)
	_tack(c, x + 7, y + 4)

func _paper(c:CanvasItem,x:float,y:float,w:float,h:float,diagram:bool) -> void:
	_p(c, x, y, [1,0, w-1,0, w,2, w,h-1, w-2,h, 0,h, 0,2], DARK)
	_p(c, x, y, [1.5,0.5, w-1.5,0.5, w-1,2, w-0.5,h-1, w-2,h-0.5, 1,h-0.5, 0.5,2], LINEN)
	_r(c, x + 1.5, y + 1, w - 3.5, 0.5, SPARK)
	_r(c, x + 2, y + h - 1.5, w - 3, 0.5, BRASS_DARK)
	if diagram:
		var ink_blue = Color("#68758e")
		_p(c, x + 5, y + 5, [0,-3, 3,0, 0,3, -3,0], ink_blue)
		_p(c, x + 5, y + 5, [0,-2, 2,0, 0,2, -2,0], LINEN)
		_r(c, x + 4.5, y + 3.5, 1, 3, ink_blue)
		_r(c, x + 3.5, y + 4.5, 3, 0.5, ink_blue)
		_r(c, x + w - 3, y + 3, 1, 4, ink_blue)
	else:
		for i in range(4):
			_r(c, x + 2, y + 2.5 + i * 1.5, w - 4 - i % 3, 0.5, TYPE_INK)
		_r(c, x + w - 4, y + h - 4, 2, 2, RED)

func _quill_book(c:CanvasItem,x:float,y:float) -> void:
	_p(c, x + 1, y + 1, [-7,-8, 0,-12, 10,0, 9,6, 0,12, -10,0], CONTACT)
	_p(c, x, y, [-7,-8, 0,-12, 8,-7, 13,2, 12,5, 1,13, -10,1, -11,-2], INK)
	_p(c, x, y, [-9,0, 1,12, 12,4, 11,2, 0,9], LINEN)
	_p(c, x, y, [-10,-2, 0,-11, 7,-7, 12,2, 1,10], Color("#594059"))
	_p(c, x, y, [-8,-2, 0,-9, 6,-6, 10,2, 1,8], Color("#6c4c62"))
	_p(c, x, y, [-4,-1, -3,-2, 0,-1, 2,-4, 3,-3, 2,0, 4,2, 3,3, 0,1, -1,3, -2,2, -1,0], GOLD)
	_p(c, x - 2, y - 3, [-4,3, -2,-1, -1,-3, 0,-7, 3,-11, 6,-12, 8,-11, 8,-8, 6,-6, 4,-6, 4,-4, 1,-3, -1,0], INK)
	_p(c, x - 2, y - 3, [-3,2, 0,-4, 1,-7, 4,-10, 6,-11, 7,-10, 7,-8, 5,-7, 3,-7, 3,-5, 0,-4], Color("#66879f"))
	_p(c, x - 2, y - 3, [-4,3, -1,-2, 4,-9, 6,-10, 3,-6, 0,-2, -3,3], Color("#b2b8b0"))
	_tack(c, x + 6, y - 5)
	_tack(c, x + 9, y + 2)

func _lamp(c:CanvasItem,x:float,y:float,s:float) -> void:
	_p(c, x, y - 5 * s, [-8,0, -5,-6, 4,-6, 8,-2, 7,3, 3,6, -5,5], Color("#e8a34d26"), s, s)
	_p(c, x, y, [-3,0, -4,-1, -3,-3, -2,-3, -3,-6, -2,-9, -1,-10, -1,-12, 1,-12, 1,-10, 2,-9, 3,-6, 2,-3, 3,-2, 3,0], INK, s, s)
	_p(c, x, y, [-2,-7, -1,-9, 1,-9, 2,-7, 1.5,-4, -1.5,-4], ORANGE, s, s)
	_p(c, x, y, [-1.5,-5, -1,-8, 0,-7, 0.5,-8.5, 1.5,-6, 1,-4, -1,-4], SPARK, s, s)
	_r(c, x - 2.5 * s, y - 3 * s, 5 * s, 0.5, GOLD)
	_r(c, x - 2.5 * s, y - 1.5 * s, 5 * s, 1 * s, BRASS)
	_r(c, x - 1 * s, y - 10.5 * s, 2 * s, 0.5, BRASS)

func _coins(c:CanvasItem,x:float,y:float) -> void:
	for offset in [Vector2(-2.5,0), Vector2(0,-2), Vector2(2,0), Vector2(0.5,1.5)]:
		_p(c, x + offset.x, y + offset.y, [-1.5,-0.5, -0.5,-1, 1,-1, 2,0, 1,1, -1,1], BRASS_DARK)
		_r(c, x + offset.x - 0.5, y + offset.y - 1, 1.5, 0.5, GOLD)
		_r(c, x + offset.x - 1, y + offset.y - 0.5, 2.5, 0.5, BRASS)

func _balance(c:CanvasItem,x:float,y:float) -> void:
	_shadow(c, x, y + 2, 13, 3)
	_p(c, x, y, [-4,2, -4,0, -2,-1, -1,-1, -1,-13, 1,-13, 1,-1, 3,-1, 4,1, 3,2], INK)
	_r(c, x - 0.5, y - 12, 1, 12, BRASS)
	_r(c, x - 0.5, y - 12, 0.5, 10, GOLD)
	_p(c, x, y, [-6,-10, -2,-12, 2,-12, 6,-10, 6,-9, 2,-10, -2,-10, -6,-9], BRASS)
	for side in [-1, 1]:
		var xx = x + side * 5
		_p(c, xx, y - 9, [0,-1, 2.5,5, 1.5,5, 0,0.5, -1.5,5, -2.5,5], BRASS_DARK)
		_p(c, xx, y - 4, [-3,-0.5, 3,-0.5, 2,1, -2,1], INK)
		_r(c, xx - 2.5, y - 4.5, 5, 0.5, GOLD)
	_r(c, x - 3, y, 6, 1, BRASS)

func _sofa(c:CanvasItem,x:float,y:float) -> void:
	var leather = Color("#873f38")
	var leather_light = Color("#ad5843")
	var seam = Color("#512a2b")
	_shadow(c, x + 24, y + 28, 51, 11)
	for xx in [x + 4, x + 40]:
		_p(c, xx, y + 25, [0,0, 5,0, 5,3, 3,6, 0,6, -1,4], INK)
		_r(c, xx + 0.5, y + 26, 2.5, 4.5, OAK_LIGHT)
		_r(c, xx + 0.5, y + 29, 1, 1, BRASS)
	_p(c, x, y, [0,12, 2,9, 4,9, 4,6, 8,2, 15,0, 21,0, 25,1, 31,0, 39,2, 44,6, 44,9, 47,10, 49,13, 49,23, 46,28, 3,28, 0,24], INK)
	_p(c, x, y, [5,7, 9,3, 16,1, 21,1, 25,2, 32,1, 38,3, 43,7, 43,21, 5,21], leather)
	_p(c, x, y, [6,7, 10,3.5, 18,1.5, 24,2.5, 32,1.5, 39,3.5, 43,7, 40,6, 32,3, 25,4, 19,3, 11,5], leather_light)
	for i in range(3):
		var xx = x + 6 + i * 12
		_p(c, xx, y + 7, [0,0, 2,-2, 9,-2, 12,0, 12,9, 10,12, 1,11, 0,8], leather.lightened(0.035 * (2 - i)))
		_p(c, xx, y + 7, [11,-1, 12,0, 12,9, 10,12, 1,11, 2,10, 9,10, 11,8], seam)
		_r(c, xx + 5, y + 11, 1.5, 1, seam)
		_r(c, xx + 5, y + 11, 0.5, 0.5, leather_light)
		_r(c, xx + 7, y + 9, 0.5, 0.5, leather_light)
	_r(c, x + 4, y + 24, 41, 3, END_GRAIN)
	_r(c, x + 5, y + 25, 39, 0.5, BRASS_DARK)
	for i in range(2):
		var xx = x + 6 + i * 18
		_p(c, xx, y + 18, [0,1, 3,-1, 15,-1, 18,1, 18,5, 16,7, 2,7, 0,5], seam)
		_p(c, xx, y + 18, [1,1, 3,0, 14,0, 17,1, 17,4, 15,5, 2,5, 1,4], leather_light.darkened(i * 0.075))
		_r(c, xx + 3, y + 23.5, 12, 0.5, leather)
	for side in [-1, 1]:
		var xx = x + 24.5 + side * 21
		_p(c, xx, y + 13, [-3,-1, -1,-3, 2,-3, 3.5,-1, 3.5,7, 2,10, -3,10, -3,5], leather, side)
		_p(c, xx, y + 13, [-3,0, -2,-2, 1,-2, 2,-1, 2,1, 0,2, -2,2, -3,1], leather_light, side)
		_p(c, xx, y + 17, [-3,0, 1,1, 2,4, 0,6, -2,6, -2,3], seam, side)
		_tack(c, xx - 0.5, y + 18)

func _tea_table(c:CanvasItem,x:float,y:float) -> void:
	_shadow(c, x + 1, y + 5, 30, 11)
	for dx in [-9, 8]:
		_p(c, x + dx, y + 4, [-1,-1, 2,-1, 2,4, 1,7, -1,7, -2,5], INK)
		_r(c, x + dx - 0.5, y + 6, 1, 3.5, OAK_LIGHT)
	var rim = [-14,-2, -11,-6, -6,-8, 5,-8, 11,-6, 14,-2, 14,2, 11,5, 5,7, -6,7, -11,5, -14,2]
	_p(c, x, y, rim, INK)
	_p(c, x, y, rim, END_GRAIN, 0.93, 0.89)
	_p(c, x, y - 1.5, rim, OAK, 0.92, 0.75)
	_p(c, x, y - 2, [-12,-1, -9,-4, -5,-5.5, 5,-5.5, 9,-4.5, 5,-5, -4,-5, -9,-3.5], OAK_LIGHT)
	_r(c, x - 8, y + 2, 9, 0.5, END_GRAIN)
	_r(c, x + 3, y + 1, 6, 0.5, GRAIN)
	_r(c, x - 4, y + 4, 8, 0.5, OAK_LIGHT)
	_plant(c, x, y + 0.5, 0.57, 2, Color("#506b7b"))

func _display(c:CanvasItem,x:float,y:float,key:int) -> void:
	_shadow(c, x + 1.5, y + 19.5, 37, 9)
	_wood(c, x - 15, y + 7, 30, 13, key, END_GRAIN)
	_r(c, x - 11.5, y + 12, 23, 5.5, DARK)
	_r(c, x - 11.5, y + 17.5, 23, 1, OAK_LIGHT)
	for dx in [-15, 11]:
		_wood(c, x + dx, y + 8, 4, 15, key + 1, OAK)
		_r(c, x + dx + 0.5, y + 20.5, 3, 0.5, END_GRAIN)
	for i in range(2):
		var xx = x - 8 + i * 12
		var tone: Color = CARD_COLORS[(key + i + 1) % CARD_COLORS.size()]
		_r(c, xx, y + 14, 5, 3.5, INK)
		_r(c, xx + 0.5, y + 14, 3.5, 2.5, tone.darkened(0.42))
		_r(c, xx + 1, y + 14, 2.5, 0.5, tone.lightened(0.27))
		_r(c, xx + 2, y + 15, 0.5, 1.5, LINEN)
	_wood(c, x - 17, y - 10, 34, 20, key, OAK_LIGHT)
	_r(c, x - 16, y - 5, 32, 0.5, OAK)
	_r(c, x - 16, y + 9, 32, 2, END_GRAIN)
	_r(c, x - 15.5, y + 9, 31, 0.5, GRAIN)
	_tack(c, x - 15.5, y + 7)
	_tack(c, x + 14, y + 7)
	var middle: Color = CARD_COLORS[(key + 5) % CARD_COLORS.size()]
	var left: Color = CARD_COLORS[(key + 1) % CARD_COLORS.size()]
	var right: Color = CARD_COLORS[(key + 4) % CARD_COLORS.size()]
	var left_y = y - 2 + float(key % 3)
	var right_y = y + 0.5 - float(key % 2) * 3
	_stand(c, x - 10, left_y, 0.72)
	_card(c, x - 10, left_y, left, (key + 2) % 6, 0.72, 0.37)
	_stand(c, x + 10, right_y, 0.72)
	_card(c, x + 10, right_y, right, (key + 3) % 6, 0.72, 0.35)
	_gem(c, x - 13, y + 4.5, right)
	_gem(c, x + 13, y - 6, left)
	_stand(c, x, y, 1.0)
	_card(c, x, y, middle, key % 6, 1.0, 0.44)
	_r(c, x - 2, y + 10.5, 4, 1.5, BRASS_DARK)
	_r(c, x - 1.5, y + 10.5, 3, 0.5, LINEN)
	_r(c, x - 0.5, y + 11, 1.5, 0.5, TYPE_INK)

func _stand(c:CanvasItem,x:float,y:float,s:float) -> void:
	_p(c, x, y, [-6,8, -3,3, -3,-5, 1,-5, 3,4, 6,8, 5,9, -5,9], INK, s, s)
	_r(c, x - 5 * s, y + 7.5 * s, 10 * s, 1.5 * s, BRASS_DARK)
	_r(c, x - 4.5 * s, y + 7.5 * s, 9 * s, 0.5, GOLD)

func _gem(c:CanvasItem,x:float,y:float,tone:Color) -> void:
	_p(c, x, y, [-2,0, -1.5,-1.5, 0,-2.5, 1.5,-1.5, 2,0, 0.5,1, -1,1], INK)
	_p(c, x, y, [-1.5,0, -0.5,-1.5, 0.5,-2, 1.5,-0.5, 0.5,0.5], tone)
	_r(c, x - 0.5, y - 1.5, 1, 0.5, tone.lightened(0.58))

func _card(c:CanvasItem,x:float,y:float,tone:Color,mark:int,s:float,light:float) -> void:
	var hot = tone.lerp(SPARK, light)
	var paper = tone.darkened(0.58)
	_p(c, x, y, [-4.5,-7, -3.5,-8, 3.5,-8, 4.5,-7, 4.5,7, 3.5,8, -3.5,8, -4.5,7], INK, s, s)
	_r(c, x - 4 * s, y - 7.5 * s, 8 * s, 15 * s, BRASS_DARK)
	_r(c, x - 3.5 * s, y - 7.5 * s, 7 * s, 14.5 * s, BRASS.lerp(GOLD, light))
	_r(c, x - 3 * s, y - 6.5 * s, 6 * s, 12.5 * s, paper)
	_p(c, x, y, [-2.5,-5.5, 2.5,-5.5, 2.5,4.5, 0,5.5, -2.5,4.5], tone.darkened(0.27), s, s)
	for i in range(5):
		_r(c, x + (-2.5 + (i * 3 + mark) % 4) * s, y + (-4.5 + i * 2) * s, 1.5 * s, 0.5, paper.lightened(0.11))
	_r(c, x - 3 * s, y - 7 * s, 4.5 * s, 0.5, SPARK)
	_r(c, x - 3.5 * s, y - 6.5 * s, 0.5, 3 * s, GOLD)
	_r(c, x + 3 * s, y + 4 * s, 0.5, 2.5 * s, GOLD)
	_r(c, x - 1.5 * s, y + 6 * s, 2.5 * s, 0.5, LINEN)
	_r(c, x + 1.5 * s, y - 5.5 * s, 0.5, 1, hot)
	_r(c, x - 2.5 * s, y + 3.5 * s, 0.5, 0.5, hot)
	_sigil(c, x, y - 0.5, mark, s, hot, paper)

func _sigil(c:CanvasItem,x:float,y:float,mark:int,s:float,hot:Color,paper:Color) -> void:
	match mark:
		0:
			_p(c, x, y, [0,-3.5, 2.5,0, 0,3.5, -2.5,0], hot, s, s)
			_p(c, x, y, [0,-2, 1.5,0, 0,2, -1.5,0], paper, s, s)
		1:
			_p(c, x, y, [0.5,-3.5, 2,-1, 2.5,1, 1.5,2.5, -1.5,2.5, -2.5,1, -2,-1, -1,-0.5], hot, s, s)
			_p(c, x, y, [0.5,-1.5, 1.5,1, 0,2, -1,1], paper, s, s)
		2:
			_p(c, x, y, [0,-3.5, 0.75,-1, 2.5,0, 0.75,1, 0,3.5, -0.75,1, -2.5,0, -0.75,-1], hot, s, s)
		3:
			_p(c, x, y, [0,-3.5, 2,-1, 2.5,1, 1.5,2.5, -1.5,2.5, -2.5,1, -2,-1], hot, s, s)
			_r(c, x - 0.5 * s, y - 0.5 * s, s, 2 * s, paper)
		4:
			_p(c, x, y, [0,-3, 2.5,-1, 2,1.5, 0,3, -2,1.5, -2.5,-1], hot, s, s)
			_p(c, x, y, [0,-2, 1.5,-0.5, 1,1, 0,2, -1,1, -1.5,-0.5], paper, s, s)
		_:
			_p(c, x, y, [-2.5,-1.5, 0,-3.5, 2.5,-1.5, 1.5,-1, 0,-2, -1.5,-1], hot, s, s)
			_p(c, x, y, [-2.5,0.5, 0,-1, 2.5,0.5, 0,3], hot, s, s)
	_r(c, x - 0.5 * s, y - 0.5 * s, s, s, SPARK)
