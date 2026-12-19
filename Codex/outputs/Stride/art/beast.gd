extends RefCounted

const INK = Color("#211923")
const WOOD_D = Color("#3b2830")
const WOOD = Color("#60403a")
const BARK = Color("#8c604b")
const BARK_L = Color("#b18765")
const FUR_D = Color("#66453f")
const FUR = Color("#95705a")
const FUR_L = Color("#bf9874")
const CREAM_D = Color("#ad8569")
const CREAM = Color("#e7c8a1")
const IVORY = Color("#ffe9c5")
const WHITE = Color("#fff6da")
const GOLD = Color("#ffc44f")
const AMBER = Color("#b36730")
const MOSS_D = Color("#344836")
const MOSS = Color("#56723d")
const LEAF = Color("#87a14c")
const LEAF_L = Color("#b3c466")
const PETAL_D = Color("#bca9a2")
const BLUSH = Color("#cb806b")
const COAL = Color("#49363a")
const COAL_L = Color("#735453")
const ORE_D = Color("#a8432f")
const ORE = Color("#ed792f")
const ORE_L = Color("#ffad43")
const ORE_H = Color("#ffdd79")

var _canvas: CanvasItem
var _ground: Vector2
var _flip = 1
var _dx = 0
var _dy = 0
var _time = 0.0
var _wave = 0.0
var _stride = 0
var _breath = 0
var _charge = 0.0
var _dip = 0
var _blink = 0.0

func actor(c: CanvasItem, kind: String, p: Vector2, t: float, walk: bool, left: bool, action: float, rear=false, cycle=0.0) -> void:
	_canvas = c
	_ground = p.round()
	_flip = -1 if left else 1
	_dx = 0
	_dy = 0
	_time = t
	_charge = clampf(action, 0.0, 1.0)
	_dip = roundi(_charge * 2.0)
	_wave = sin(t * TAU * (2.7 if walk else 1.1))
	_stride = roundi(sin(cycle) * 2.0) if walk else 0
	_breath = roundi(absf(_wave)) if walk else roundi((1.0 + sin(t * 3.8)) * 0.5)
	var clock = fposmod(t + fposmod(p.x * 0.031 + p.y * 0.017, 3.1), 3.9)
	_blink = clampf(1.0 - absf(clock - 3.65) / 0.125, 0.0, 1.0)
	match kind:
		"stag":
			_stag()
		"slime":
			_slime()
		"shroom":
			_shroom()
		"bat":
			_bat()
		"mole":
			_mole()
		"capy":
			_capy(rear)
		"wolf":
			_wolf()
		"spider":
			_spider()
		"snake":
			_snake()

func _r(x: int, y: int, w: int, h: int, color: Color) -> void:
	var lx = x + _dx
	if _flip < 0:
		lx = -lx - w
	_canvas.draw_rect(Rect2(_ground + Vector2(lx, y + _dy), Vector2(w, h)), color)

func _p(points: Array, color: Color) -> void:
	var lo = points[1]
	var hi = lo
	for i in range(1, points.size(), 2):
		lo = mini(lo, points[i])
		hi = maxi(hi, points[i])
	var hits: Array[float] = []
	for y in range(lo, hi):
		hits.clear()
		var scan = y + 0.5
		var a = points.size() - 2
		for b in range(0, points.size(), 2):
			var ay = points[a + 1]
			var by = points[b + 1]
			if (ay > scan) != (by > scan):
				hits.append(points[a] + (points[b] - points[a]) * (scan - ay) / (by - ay))
			a = b
		hits.sort()
		for i in range(0, hits.size() - 1, 2):
			var x0 = ceili(hits[i] - 0.5)
			var x1 = ceili(hits[i + 1] - 0.5)
			if x1 > x0:
				_r(x0, y, x1 - x0, 1, color)

func _e(x: int, y: int, rx: int, ry: int, color: Color) -> void:
	for row in range(-ry, ry + 1):
		var v = row / (ry + 0.45)
		var half = floori((rx + 0.4) * sqrt(1.0 - v * v))
		_r(x - half, y + row, 2 * half + 1, 1, color)

func _line(x: int, y: int, end_x: int, end_y: int, width: int, color: Color) -> void:
	var n = maxi(1, maxi(absi(end_x - x), absi(end_y - y)))
	for i in range(n + 1):
		var f = float(i) / n
		_r(roundi(lerpf(x, end_x, f)) - (width >> 1), roundi(lerpf(y, end_y, f)) - (width >> 1), width, width, color)

func _eye(x: int, y: int, rx: int, ry: int, iris: Color, dark: Color, look: int = 0) -> void:
	if _blink > 0.64:
		_r(x - rx, y, rx * 2 + 1, 1, INK)
		_r(x - rx, y - 1, 1, 1, INK)
		_r(x + rx, y - 1, 1, 1, INK)
		return
	var h = maxi(2, ry - roundi(_blink * ry))
	_e(x, y, rx, h, INK)
	_e(x, y + 1, rx - 1, h - 1, IVORY)
	_e(x + look, y, rx - 1, h - 1, dark)
	_r(x + look - rx + 2, y + h - 2, rx * 2 - 3, 2, iris)
	_e(x + look, y - 1, maxi(1, rx - 2), h - 1, INK)
	_r(x + look - 1, y - h + 1, 2, 2 if h > 2 else 1, WHITE)
	_r(x + look + 1, y + h - 2, 1, 1, WHITE)

func _smile(x: int, y: int, color: Color = INK) -> void:
	_r(x - 2, y, 1, 1, color)
	_r(x - 1, y + 1, 3, 1, color)
	_r(x + 2, y, 1, 1, color)

func _leaf(x: int, y: int, vx: int, vy: int, color: Color = LEAF) -> void:
	var mx = x + roundi(vx * 0.48)
	var my = y + roundi(vy * 0.48)
	var wx = roundi(-vy * 0.31)
	var wy = roundi(vx * 0.31)
	_p([x,y, mx+wx,my+wy, x+vx,y+vy, mx-wx,my-wy], MOSS_D)
	_p([x+signi(vx),y+signi(vy), mx+wx,my+wy, x+vx,y+vy, mx,my], color)
	_r(mx, my, 1, 1, LEAF_L)

func _flower(x: int, y: int, wide: bool = false) -> void:
	if wide:
		_r(x - 3, y - 1, 7, 3, MOSS_D)
		_r(x - 1, y - 3, 3, 7, MOSS_D)
		_r(x - 2, y - 1, 5, 3, PETAL_D)
		_r(x - 1, y - 2, 3, 5, PETAL_D)
		_r(x - 2, y - 1, 4, 2, WHITE)
		_r(x - 1, y - 2, 2, 4, WHITE)
	else:
		_r(x - 2, y, 5, 1, PETAL_D)
		_r(x, y - 2, 1, 5, WHITE)
		_r(x - 1, y - 1, 3, 3, WHITE)
	_r(x, y, 1, 1, GOLD)

func _gem(x: int, y: int, w: int, h: int, lean: int = 0, honey: bool = false) -> void:
	var top = x + lean
	var edge = maxi(1, w - 2)
	var bright = GOLD if honey else ORE_L
	var mid = Color("#dc9437") if honey else ORE
	_p([x-w,y-2, x-w,y-h+5, top,y-h, x+w,y-h+5, x+w,y-2, x,y+1], INK)
	_p([x-edge,y-3, x-w+1,y-h+5, top,y-h+1, x+w-1,y-h+5, x+edge,y-2, x,y], ORE_D)
	_p([top,y-h+1, x+w-1,y-h+5, x+1,y-2, top-1,y-h+6], mid)
	_p([x-w+1,y-h+5, top,y-h+1, top-1,y-h+6, x-1,y-2], bright)
	_r(top - 1, y - h + 3, 1, 2, ORE_H)

func _hoof(x: int, y: int) -> void:
	_p([x-6,y-9, x+5,y-9, x+7,y-3, x+5,y, x-6,y, x-8,y-3], INK)
	_p([x-5,y-8, x+4,y-8, x+5,y-3, x+3,y-1, x-5,y-1, x-6,y-3], WOOD)
	_r(x - 4, y - 4, 7, 1, BARK)
	_r(x - 1, y - 3, 1, 2, INK)

func _antler() -> void:
	_p([-7,-53,-16,-53,-27,-60,-38,-60,-48,-66,-54,-73,-57,-80,-56,-85,-52,-90,-47,-91,
		-52,-85,-52,-79,-47,-74,-43,-73,-44,-78,-42,-83,-46,-87,-45,-92,-42,-94,-41,-90,
		-37,-87,-34,-91,-29,-94,-24,-93,-29,-89,-32,-84,-32,-78,-36,-72,-35,-68,-28,-68,
		-25,-72,-26,-78,-23,-83,-18,-86,-14,-86,-17,-82,-20,-79,-19,-74,-15,-76,-12,-80,
		-10,-79,-10,-75,-15,-70,-17,-64,-11,-61], INK)
	_p([-9,-55,-16,-55,-27,-62,-37,-62,-47,-67,-53,-74,-55,-80,-54,-85,-51,-88,
		-53,-81,-50,-75,-46,-72,-41,-71,-42,-78,-40,-83,-44,-87,-44,-91,-41,-87,
		-37,-85,-34,-89,-29,-92,-26,-92,-30,-89,-34,-83,-34,-78,-38,-72,-37,-67,
		-34,-66,-27,-66,-23,-71,-24,-77,-22,-82,-18,-84,-21,-79,-21,-75,-19,-72,-14,-75,
		-12,-78,-11,-77,-15,-72,-18,-67,-18,-63,-12,-59], WOOD)
	_p([-54,-82,-53,-85,-53,-80,-49,-74,-42,-70,-40,-71,-40,-77,-36,-84,-31,-90,
		-33,-84,-37,-77,-39,-73,-39,-69,-35,-65,-28,-64,-22,-67,-21,-72,-22,-77,
		-19,-81,-21,-76,-19,-71,-15,-74,-13,-75,-17,-70,-19,-64,-16,-60,-10,-56,
		-16,-57,-26,-62,-34,-63,-43,-66,-49,-70,-53,-76], BARK)
	_line(-51,-76,-46,-71,1,BARK_L)
	_line(-39,-77,-35,-83,1,BARK_L)
	_line(-36,-65,-31,-64,1,BARK_L)
	_line(-25,-65,-21,-69,1,BARK_L)
	_line(-24,-62,-17,-58,1,WOOD_D)
	_line(-51,-73,-45,-68,1,WOOD_D)
	_line(-42,-89,-40,-86,1,BARK_L)
	_p([-58,-80,-59,-83,-55,-85,-52,-83,-48,-82,-49,-78,-53,-77], MOSS_D)
	_p([-58,-81,-55,-84,-52,-82,-50,-82,-51,-80,-55,-79], MOSS)
	_p([-44,-72,-45,-76,-41,-78,-37,-76,-36,-73,-38,-69,-42,-69], MOSS_D)
	_p([-44,-74,-41,-77,-39,-76,-37,-74,-39,-72,-43,-72], LEAF)
	_p([-37,-64,-34,-68,-30,-68,-27,-69,-24,-68,-25,-64,-29,-62,-34,-62], MOSS_D)
	_p([-36,-65,-33,-67,-29,-66,-26,-68,-25,-66,-28,-64,-33,-63], MOSS)
	_line(-49,-72,-46,-64,1,MOSS_D)
	_line(-46,-64,-47,-60,1,MOSS)
	_line(-33,-64,-31,-57,1,MOSS)
	var sway = roundi(sin(_time * 3.7 + _flip))
	_leaf(-46,-65,-6,-2)
	_leaf(-47,-62,-3,5,MOSS)
	_leaf(-31,-58,4,3+sway)
	_leaf(-29,-65,6,-5)
	_leaf(-53,-81,-6,-3)
	_leaf(-40,-75,4,-7)
	_leaf(-33,-83,5,-4)
	_leaf(-20,-73,5,-2)
	_r(-56,-81,2,1,LEAF_L)
	_r(-32,-66,2,1,LEAF)
	if _flip > 0:
		_flower(-54,-83,true)
		_flower(-40,-75,true)
		_flower(-27,-67)
		_flower(-33,-85)
		_flower(-47,-64)
	else:
		_flower(-56,-79)
		_flower(-43,-75,true)
		_flower(-33,-66,true)
		_flower(-21,-73)
		_flower(-36,-85)
	if _charge > 0.02:
		var pulse = 0.72 + 0.28 * sin(_time * 13.0)
		var glow = Color(1.0, 0.85, 0.36, _charge * pulse)
		var core = Color(1.0, 0.98, 0.72, _charge)
		_line(-53,-84,-51,-77,2,glow)
		_line(-51,-77,-45,-71,2,glow)
		_line(-38,-73,-33,-84,2,glow)
		_line(-35,-66,-25,-65,2,glow)
		_line(-25,-65,-21,-72,2,glow)
		_line(-25,-63,-15,-58,2,glow)
		_r(-50,-76,1,2,core)
		_r(-35,-80,1,2,core)
		_r(-32,-66,3,1,core)
		for i in range(4):
			var rise = fposmod(_time * 0.9 + i * 0.29 + _flip * 0.1, 1.0)
			var px = -55 + i * 11 + roundi(sin(_time * 7.0 + i) * 2.0)
			var py = -70 - i * 3 - roundi(rise * 10.0)
			var spark = Color(1.0, 0.94, 0.56, _charge * sin(rise * PI))
			_r(px, py, 1, 3, spark)
			if _charge > 0.55:
				_r(px - 1, py + 1, 3, 1, spark)

func _stag() -> void:
	_hoof(-20, -2 + mini(0, _stride))
	_hoof(20, -2 - maxi(0, _stride))
	_p([-25,-33,-18,-45,19,-45,27,-33,29,-20,31,-14,26,-15,24,-8,19,-4,10,-4,6,-8,
		-7,-8,-12,-4,-22,-4,-27,-8,-28,-13,-32,-13,-28,-20], INK)
	_p([-24,-32,-16,-43,16,-43,26,-31,27,-19,29,-15,25,-16,23,-9,18,-6,10,-6,5,-11,
		-7,-10,-12,-6,-21,-6,-25,-9,-26,-16,-29,-15,-26,-21], FUR_D)
	_p([-24,-30,-18,-36,-18,-26,-22,-20,-21,-15,-24,-16,-26,-11,-26,-21], FUR)
	_p([19,-34,25,-26,25,-20,27,-16,23,-17,22,-10,19,-14,19,-20,16,-17], FUR)
	_hoof(-14 + _stride, mini(0, -_stride))
	_hoof(14 + _stride, mini(0, _stride))
	_dx = roundi(_stride * 0.5)
	_dy = _dip - _breath
	_antler()
	_flip = -_flip
	_dx = -_dx
	_antler()
	_flip = -_flip
	_dx = -_dx
	_p([-19,-39,-24,-31,-21,-29,-26,-23,-22,-23,-23,-17,-18,-19,-18,-14,-13,-16,-11,-11,
		-7,-12,-3,-8,0,-5,4,-10,8,-9,11,-14,15,-12,17,-17,21,-17,20,-22,25,-23,22,-27,
		24,-32,17,-40], INK)
	_p([-19,-37,-22,-31,-19,-29,-23,-24,-20,-24,-21,-19,-17,-20,-16,-16,-12,-17,-10,-13,
		-6,-14,-2,-9,0,-7,4,-12,7,-11,10,-16,14,-14,16,-19,19,-18,18,-23,23,-24,
		20,-28,22,-31,16,-38], CREAM_D)
	_p([-16,-34,-19,-27,-15,-27,-18,-22,-13,-24,-14,-19,-9,-21,-11,-16,-6,-19,-6,-14,
		-2,-15,0,-9,5,-17,7,-15,10,-22,14,-18,14,-24,19,-23,16,-28,19,-30,14,-36], CREAM)
	_line(-15,-27,-12,-30,1,IVORY)
	_line(-11,-22,-9,-26,1,IVORY)
	_line(-4,-17,-6,-22,1,IVORY)
	_line(4,-16,7,-23,1,IVORY)
	_line(12,-22,11,-26,1,IVORY)
	for side in range(2):
		_p([-12,-48,-20,-54,-28,-57,-37,-56,-35,-51,-30,-46,-23,-44,-16,-44], INK)
		_p([-15,-48,-22,-53,-29,-55,-35,-55,-32,-50,-28,-47,-22,-46], FUR)
		_p([-18,-48,-25,-52,-31,-53,-28,-49,-24,-47], Color("#a46e67"))
		_line(-33,-54,-27,-53,1,FUR_L)
		_leaf(-23,-49,-5,-6,MOSS)
		_flip = -_flip
		_dx = -_dx
	_p([-19,-43,-17,-49,-12,-54,-6,-56,1,-55,7,-56,14,-53,18,-49,21,-42,
		19,-36,15,-33,12,-28,8,-27,5,-23,-5,-23,-9,-27,-13,-28,-16,-33,-20,-36], INK)
	_p([-18,-42,-15,-49,-11,-52,-6,-54,0,-53,7,-54,13,-52,17,-48,19,-42,
		17,-37,14,-34,11,-29,7,-28,4,-25,-4,-25,-8,-28,-12,-29,-15,-34,-18,-37], FUR)
	_p([-16,-43,-12,-49,-7,-50,-3,-46,0,-41,3,-46,8,-50,13,-48,16,-44,12,-43,8,-41,
		5,-35,4,-31,0,-30,-4,-32,-6,-37,-9,-42], BARK_L)
	_p([-17,-39,-13,-41,-9,-38,-7,-34,-3,-34,0,-37,4,-34,8,-35,11,-39,16,-40,17,-36,
		13,-32,10,-29,6,-29,4,-26,-4,-26,-7,-29,-11,-30,-15,-33], CREAM)
	_p([-15,-36,-11,-37,-8,-34,-11,-32,-15,-33], IVORY)
	_p([8,-34,12,-37,16,-36,14,-33,10,-32], IVORY)
	_line(-15,-44,-10,-46,2,FUR_D)
	_line(10,-46,15,-44,2,FUR_D)
	_eye(-10,-40,5,5,GOLD,AMBER,1)
	_eye(10,-40,5,5,GOLD,AMBER,-1)
	_r(-15,-35,2,1,BLUSH)
	_r(13,-35,2,1,BLUSH)
	_e(0,-30,5,3,IVORY)
	_p([-4,-32,-3,-34,3,-34,4,-32,2,-30,0,-29,-2,-30], INK)
	_r(-2,-33,4,1,Color("#91676a"))
	_r(0,-30,1,2,INK)
	_smile(0,-28,WOOD)
	_p([-15,-50,-17,-54,-12,-53,-10,-56,-6,-55,-2,-56,2,-54,7,-57,9,-54,
		14,-55,16,-51,12,-48,7,-49,3,-46,0,-48,-5,-46,-8,-49,-12,-47], MOSS_D)
	_p([-14,-51,-13,-53,-8,-52,-5,-54,-2,-53,2,-51,6,-54,10,-52,14,-53,
		13,-50,8,-50,3,-48,0,-50,-5,-48,-8,-51,-12,-49], MOSS)
	_leaf(-6,-51,-5,-5)
	_leaf(0,-51,2,6,LEAF_L)
	_leaf(7,-52,5,-5)
	_flower(-10,-52)
	_flower(8,-52,true)
	_leaf(-21,-23,-5,3,MOSS)
	_leaf(19,-23,6,3,MOSS)
	_flower(-21,-22)
	_r(19,-19,2,1,LEAF_L)

func _slime() -> void:
	var stretch = _breath * 2 - _dip
	var side = _stride
	_p([-18,-7,-16,-15,-12,-22-stretch,-6+side,-26-stretch,5+side,-27-stretch,
		12,-23-stretch,16,-17,18,-11,20,-6,19,-3,15,-1,5,0,-9,0,-17,-2,-20,-4], INK)
	_p([-17,-7,-15,-15,-11,-21-stretch,-5+side,-25-stretch,5+side,-26-stretch,
		11,-22-stretch,15,-17,17,-10,19,-6,18,-4,14,-2,4,-1,-9,-1,-16,-3,-19,-5], Color("#45613a"))
	_p([-15,-7,-14,-14,-9,-21-stretch,-2+side,-24-stretch,6,-24-stretch,12,-19,15,-11,
		16,-6,11,-3,0,-2,-11,-3,-17,-5], Color("#80a846"))
	_p([-14,-8,-11,-17,-6,-20-stretch,5,-21-stretch,11,-17,13,-10,10,-6,3,-4,-7,-4,-12,-6], Color("#a8cb5d"))
	_line(-14,-4,-10,-3,1,Color("#dfed8b"))
	_line(6,-3,13,-5,1,Color("#bbd866"))
	_r(-12,-16,2,3,Color("#edf8bd"))
	_r(-9,-19,3,1,WHITE)
	_r(12,-8,2,1,Color("#d4e983"))
	_eye(-6,-12,4,5,GOLD,Color("#80502e"))
	_eye(6,-12,4,5,GOLD,Color("#80502e"))
	_r(-12,-8,3,2,Color("#ecaf76"))
	_r(10,-8,3,2,Color("#ecaf76"))
	_smile(0,-7)
	_dx = side
	_dy = -stretch
	_line(-2,-24,-5,-36,2,MOSS_D)
	_leaf(-4,-33,-9,-5)
	_leaf(-4,-34,9,-6)
	_leaf(-8,-24,-8,4,MOSS)
	_leaf(5,-25,10,7)
	_leaf(10,-23,5,8,MOSS)
	_e(5,-27,2,4,WOOD_D)
	_r(4,-29,3,5,IVORY)
	_p([0,-29,1,-33,4,-35,9,-34,12,-30,10,-28,2,-28], INK)
	_p([1,-30,3,-33,7,-34,10,-32,11,-30,7,-29,2,-29], BARK)
	_r(3,-32,2,1,IVORY)
	_r(8,-31,2,1,CREAM)
	_flower(-9,-24,true)
	_flower(13,-19)

func _shroom() -> void:
	_e(-7,-3+mini(0,_stride),5,3,INK)
	_e(7,-3-maxi(0,_stride),5,3,INK)
	_r(-10,-4+mini(0,_stride),6,2,CREAM_D)
	_r(4,-4-maxi(0,_stride),6,2,CREAM_D)
	_dy = _dip - _breath
	_e(-12,-10+_stride,4,5,INK)
	_e(12,-10-_stride,4,5,INK)
	_e(-12,-10+_stride,2,3,CREAM)
	_e(12,-10-_stride,2,3,CREAM)
	_e(0,-13,13,12,INK)
	_e(0,-13,11,11,CREAM_D)
	_e(0,-15,10,10,CREAM)
	_e(0,-14,8,8,IVORY)
	_p([-22,-22,-19,-28,-14,-34,-7,-38,0,-39,8,-38,15,-34,20,-29,22,-23,20,-19,
		14,-17,-14,-17,-20,-19], INK)
	_p([-20,-22,-17,-28,-12,-33,-6,-37,0,-38,8,-37,14,-33,19,-28,21,-23,18,-20,
		13,-18,-13,-18,-19,-20], Color("#a95843"))
	_p([-18,-25,-15,-30,-9,-34,-3,-37,4,-37,11,-34,15,-29,16,-26,8,-27,1,-28,-8,-27], Color("#c87b56"))
	_p([-20,-22,-17,-23,-9,-24,9,-24,17,-23,20,-22,16,-20,10,-18,-9,-18,-16,-20], CREAM_D)
	_p([-18,-22,-9,-23,9,-23,18,-22,13,-20,5,-19,-8,-19,-14,-20], CREAM)
	for x in [-14, -9, -4, 4, 9, 14]:
		_line(x,-22,x-signi(x),-20,1,BARK)
	_p([-15,-29,-12,-33,-9,-33,-8,-31,-11,-28,-14,-28], IVORY)
	_p([-6,-36,0,-38,4,-37,5,-34,2,-32,-3,-33], CREAM)
	_r(-2,-36,5,2,IVORY)
	_p([8,-31,10,-34,14,-33,16,-30,14,-28,10,-28], IVORY)
	_r(16,-26,3,1,CREAM)
	_r(-19,-26,3,1,CREAM)
	_r(-5,-27,3,2,CREAM)
	_leaf(15,-23,5,-5)
	_leaf(16,-23,5,2,MOSS)
	_flower(17,-25)
	_eye(-5,-13,4,4,GOLD,AMBER)
	_eye(5,-13,4,4,GOLD,AMBER)
	_r(-10,-9,3,1,BLUSH)
	_r(8,-9,3,1,BLUSH)
	_smile(0,-8)
	_leaf(-5,-4,-5,-3)
	_leaf(4,-4,5,-3)
	_flower(0,-4)

func _bat() -> void:
	var wing = roundi(sin(_time * TAU * (6.5 if _stride != 0 else 4.0)) * (4.0 + _charge * 2.0))
	_dy = -1 - _breath
	for side in range(2):
		_p([-5,-19,-10,-25,-17,-28-wing,-22,-31-wing,-21,-24-wing,-20,-16,
			-19,-9,-15,-12,-11,-12,-9,-7,-4,-11], INK)
		_p([-6,-18,-11,-24,-18,-28-wing,-21,-29-wing,-19,-22-wing,-19,-16,
			-18,-11,-15,-13,-11,-13,-8,-10,-5,-12], Color("#513968"))
		_p([-19,-25-wing,-13,-23,-14,-18,-17,-14,-18,-17], Color("#88639b"))
		_p([-12,-22,-7,-18,-6,-13,-9,-12,-12,-15], Color("#a378ae"))
		_line(-20,-27-wing,-13,-23,1,Color("#af86bd"))
		_line(-13,-23,-11,-14,1,Color("#37263f"))
		_e(-6,-4,3,2,INK)
		_r(-7,-4,2,1,CREAM_D)
		_flip = -_flip
	_e(0,-12,10,9,INK)
	_e(0,-12,8,8,Color("#514253"))
	_p([-12,-23,-12,-32,-9,-38,-5,-35,-1,-28,2,-28,5,-35,9,-38,12,-33,12,-23,
		13,-19,10,-13,5,-10,-5,-10,-10,-13,-13,-18], INK)
	_p([-11,-24,-11,-32,-9,-36,-6,-34,-2,-27,2,-27,6,-34,9,-36,11,-32,11,-24,
		12,-19,9,-14,5,-12,-5,-12,-9,-14,-12,-18], Color("#65546a"))
	_p([-10,-31,-9,-34,-6,-31,-4,-25,-7,-24,-10,-27], Color("#d494a6"))
	_p([10,-31,9,-34,6,-31,4,-25,7,-24,10,-27], Color("#d494a6"))
	_p([-8,-20,-4,-21,0,-19,5,-21,9,-18,8,-14,4,-10,6,-9,2,-8,0,-6,-3,-8,-5,-8,-4,-11,-9,-15], CREAM)
	_eye(-5,-20,4,5,GOLD,AMBER)
	_eye(5,-20,4,5,GOLD,AMBER)
	_r(-1,-16,3,1,Color("#966473"))
	_smile(0,-14)
	_r(-2,-14,1,2,WHITE)
	_r(2,-14,1,2,WHITE)

func _mole() -> void:
	_dy = _dip - _breath
	_e(0,-15,17,15,INK)
	_e(0,-15,15,14,COAL)
	_e(0,-11,10,9,CREAM_D)
	_e(0,-12,8,7,CREAM)
	_gem(-12,-23,4,11,-2)
	_gem(12,-22,4,11,2)
	_gem(-6,-27,5,11,-1)
	_gem(6,-27,5,12,1)
	_p([-15,-17,-14,-25,-9,-30,-2,-32,5,-30,12,-28,15,-21,13,-15,
		8,-12,-8,-12,-13,-14], INK)
	_p([-14,-18,-13,-24,-8,-29,-2,-30,5,-29,11,-27,14,-21,12,-16,
		7,-13,-7,-13,-12,-15], COAL_L)
	_p([-12,-18,-9,-22,-5,-22,0,-19,5,-22,9,-22,13,-19,11,-15,7,-12,-7,-12,-11,-14], CREAM)
	_gem(0,-29,6,11,1)
	_r(-10,-25,3,1,BARK_L)
	_r(8,-26,2,1,BARK_L)
	_eye(-6,-19,4,4,GOLD,AMBER)
	_eye(6,-19,4,4,GOLD,AMBER)
	_e(0,-15,4,2,IVORY)
	_e(0,-16,2,1,BLUSH)
	_smile(0,-14)
	_dy = 0
	for side in range(2):
		_dy = mini(0, _stride) - _dip
		_e(-14,-7,8,7,INK)
		_e(-14,-8,7,6,COAL)
		_r(-19,-10,4,2,COAL_L)
		for i in range(3):
			var x = -19 + i * 4
			var y = -8 - (i % 2)
			_p([x-2,y,x+1,y-2,x+3,y,x+2,y+6,x,y+8,x-2,y+4], INK)
			_p([x-1,y,x+1,y-1,x+2,y+1,x+1,y+5,x,y+6,x-1,y+3], CREAM)
			_r(x,y,1,3,IVORY)
		_flip = -_flip
		_stride = -_stride

func _capy(rear) -> void:
	_e(-9,-4+mini(0,_stride),6,4,INK)
	_e(10,-4-maxi(0,_stride),6,4,INK)
	_r(-12,-3+mini(0,_stride),7,2,FUR_D)
	_r(7,-3-maxi(0,_stride),7,2,FUR_D)
	_dy = _dip - _breath
	_e(0,-13,17,12,INK)
	_e(0,-13,15,11,FUR)
	_p([-15,-17,-12,-22,11,-22,14,-16,13,-9,9,-5,-8,-5,-13,-9], FUR_L)
	_p([-10,-11,-5,-9,5,-10,11,-12,8,-7,4,-5,-6,-5], CREAM_D)
	_e(-12,-29,4,5,INK)
	_e(12,-29,4,5,INK)
	_e(-12,-29,2,3,BARK)
	_e(12,-29,2,3,BARK)
	_dx = roundi(_stride * 0.5)
	_p([-16,-22,-13,-28,-8,-31,-4,-32,-3,-34,1,-32,5,-33,8,-30,14,-28,
		16,-23,17,-17,15,-12,10,-10,-10,-10,-15,-13,-17,-17], INK)
	_p([-15,-22,-12,-27,-7,-30,-1,-31,5,-31,8,-29,13,-27,15,-22,16,-17,
		14,-13,9,-11,-9,-11,-14,-14,-16,-17], Color("#b38158"))
	_p([-12,-25,-7,-28,-3,-29,4,-29,10,-27,13,-24,10,-21,6,-22,1,-20,-5,-22,-10,-21], Color("#d0a272"))
	if rear:
		_p([-14,-16,-7,-18,0,-15,8,-18,14,-16,7,-11,-6,-11],FUR)
		_e(0,-8,3,2,FUR_D)
		return
	_e(0,-17,10,5,FUR_D)
	_e(0,-17,9,4,Color("#b88c68"))
	_e(0,-18,7,3,CREAM_D)
	_eye(-8,-23,3,4,GOLD,AMBER)
	_eye(8,-23,3,4,GOLD,AMBER)
	_p([-5,-19,-4,-21,4,-21,5,-19,2,-17,-2,-17], INK)
	_r(-3,-20,5,1,COAL_L)
	_r(0,-17,1,2,WOOD_D)
	_smile(0,-15,WOOD_D)
	_r(-12,-19,2,1,BLUSH)
	_r(11,-19,2,1,BLUSH)
	_r(-7,-16,1,1,FUR_D)
	_r(7,-16,1,1,FUR_D)
	_r(-4,-28,2,1,IVORY)
	_r(0,-29,1,2,CREAM)

func _wolf() -> void:
	var sway = roundi(_wave * 2.0)
	_p([9,-12,13,-17,17,-18+sway,20,-24+sway,22,-19+sway,22,-14,19,-9,15,-6,9,-7], INK)
	_p([12,-12,16,-17,19,-17+sway,20,-21+sway,21,-17,20,-12,15,-8,12,-8], Color("#8c8182"))
	_p([16,-17,19,-17+sway,20,-21+sway,21,-17,19,-13,19,-15,17,-14], IVORY)
	_e(0,-12,14,11,INK)
	_e(0,-12,12,10,Color("#827678"))
	_p([-9,-14,9,-14,11,-9,8,-10,8,-5,5,-6,0,-2,-4,-6,-7,-5,-7,-9,-11,-8], CREAM)
	_e(-8,-4+mini(0,_stride),5,4,INK)
	_e(8,-4-maxi(0,_stride),5,4,INK)
	_e(-8,-4+mini(0,_stride),4,3,CREAM)
	_e(8,-4-maxi(0,_stride),4,3,CREAM)
	_r(-10,-3+mini(0,_stride),1,2,CREAM_D)
	_r(9,-3-maxi(0,_stride),1,2,CREAM_D)
	_dy = _dip - _breath
	_p([-15,-25,-16,-33,-13,-39,-9,-38,-4,-32,4,-32,9,-38,13,-39,16,-33,15,-25,18,-21,
		16,-20,19,-16,15,-17,14,-13,11,-14,8,-10,3,-11,0,-9,-4,-11,-8,-10,-12,-13,
		-15,-13,-16,-16,-19,-16,-17,-20,-18,-21], INK)
	_p([-14,-25,-15,-33,-13,-37,-10,-36,-5,-30,5,-30,10,-36,13,-37,15,-33,14,-25,
		16,-22,14,-21,17,-17,14,-18,13,-14,10,-15,8,-12,3,-12,0,-11,-4,-12,-8,-12,
		-11,-14,-14,-14,-15,-18,-17,-17,-15,-21,-16,-22], Color("#a29692"))
	_p([-13,-28,-13,-34,-12,-35,-8,-31,-7,-28,-11,-26], Color("#c69087"))
	_p([13,-28,13,-34,12,-35,8,-31,7,-28,11,-26], Color("#c69087"))
	_p([-16,-22,-11,-23,-7,-20,-4,-21,0,-25,4,-21,8,-20,12,-23,16,-22,14,-20,
		17,-17,13,-18,13,-14,10,-15,8,-12,3,-12,0,-11,-4,-12,-8,-12,-11,-14,
		-14,-14,-15,-18,-17,-17,-15,-20], IVORY)
	_p([-9,-27,-5,-30,-6,-33,-1,-31,3,-33,2,-30,8,-29,6,-26,2,-27,1,-24,-2,-26,-4,-25,-4,-27], Color("#c2b3a1"))
	_eye(-6,-21,4,5,GOLD,AMBER)
	_eye(6,-21,4,5,GOLD,AMBER)
	_e(0,-15,5,3,WHITE)
	_p([-3,-16,-2,-18,2,-18,3,-16,0,-14], INK)
	_r(-1,-17,2,1,COAL_L)
	_smile(0,-14)
	_r(-11,-16,2,1,BLUSH)
	_r(10,-16,2,1,BLUSH)
	_leaf(-6,-30,-6,-1)
	_leaf(-6,-30,2,-5)
	_flower(-6,-30)
	_leaf(-2,-8,-8,-4)
	_leaf(2,-8,8,-4)
	_leaf(-2,-8,-5,3)
	_leaf(2,-8,5,3)
	_e(0,-7,3,3,WOOD_D)
	_e(0,-7,2,2,AMBER)
	_r(-1,-8,2,1,GOLD)

func _spider() -> void:
	_dy = _dip - _breath
	_e(0,-20,15,14,INK)
	_e(0,-20,13,13,COAL)
	_gem(-10,-25,4,10,-2)
	_gem(10,-25,4,10,2)
	_gem(0,-24,7,16,0)
	for side in range(2):
		for i in range(4):
			var root_y = -23 + i * 4
			var knee_y = -28 + i * 5 + _stride * (1 if i % 2 == 0 else -1)
			var tip_y = -12 + i * 4 + mini(0, _stride * (1 if i % 2 == 0 else -1))
			var bend = -16 - (i % 2) * 2
			var tip = -19 - (i % 2) * 2
			_line(-9,root_y,bend,knee_y,5,INK)
			_line(bend,knee_y,tip,tip_y,4,INK)
			_line(-10,root_y,bend,knee_y,3,COAL_L)
			_line(bend,knee_y,tip,tip_y-1,2,COAL)
			_p([bend-2,knee_y+1,bend+1,knee_y-2,bend+3,knee_y,bend,knee_y+4], ORE_D)
			_r(bend, knee_y, 2, 2, ORE_L)
			_r(tip - 1, tip_y - 2, 2, 1, ORE)
		_flip = -_flip
		_stride = -_stride
	_p([-13,-12,-12,-19,-8,-23,-3,-21,0,-23,4,-21,8,-23,12,-19,13,-12,9,-7,4,-6,-4,-6,-9,-7], INK)
	_p([-12,-13,-11,-19,-8,-21,-4,-20,0,-22,4,-20,8,-21,11,-19,12,-13,8,-8,4,-7,-4,-7,-8,-8], COAL_L)
	_e(0,-13,10,6,CREAM)
	_e(0,-12,8,4,IVORY)
	_eye(-6,-15,4,5,ORE_H,ORE_D)
	_eye(6,-15,4,5,ORE_H,ORE_D)
	_r(-4,-21,2,2,ORE)
	_r(3,-21,2,2,ORE)
	_r(-4,-21,1,1,ORE_H)
	_r(3,-21,1,1,ORE_H)
	_smile(0,-10)
	_p([-8,-10,-5,-10,-4,-8,-6,-5,-8,-6], INK)
	_p([8,-10,5,-10,4,-8,6,-5,8,-6], INK)
	_r(-7,-9,2,2,IVORY)
	_r(5,-9,2,2,IVORY)

func _snake() -> void:
	var sway = roundi(_wave * 2.0) + _stride
	_p([8,-10,12,-19,16,-20,18,-17,21,-20+sway,22,-15+sway,19,-9,16,-5,10,-5], INK)
	_p([10,-10,13,-18,16,-19,18,-15,21,-18+sway,21,-15+sway,18,-9,15,-6,10,-6], COAL_L)
	_gem(16,-15,3,8,1,true)
	_e(0,-7,20,7,INK)
	_e(0,-7,18,6,COAL)
	_p([-17,-6,-12,-9,0,-11,13,-10,18,-7,17,-5,11,-6,-1,-7,-12,-5,-14,-3], COAL_L)
	_line(-12,-4,-6,-3,1,BARK)
	_line(-4,-3,7,-3,1,BARK)
	_gem(-13,-5,3,8,-1,true)
	_gem(11,-4,3,8,1,true)
	_dx = sway
	_dy = _dip - _breath
	_p([-10,-11,-8,-17,-5,-21,-8,-25,-7,-30,4,-31,10,-26,12,-19,8,-14,
		5,-10,9,-8,7,-5,-4,-4,-11,-6], INK)
	_p([-9,-10,-7,-16,-3,-21,-7,-25,-6,-29,3,-30,9,-25,10,-19,7,-15,3,-10,7,-8,6,-6,-4,-5,-10,-7], COAL_L)
	_p([-7,-11,-5,-16,-2,-21,-5,-26,2,-27,6,-23,7,-20,4,-16,1,-13,2,-10,5,-8,-2,-7,-7,-8], CREAM)
	_line(-4,-16,4,-16,1,CREAM_D)
	_line(-6,-12,1,-12,1,CREAM_D)
	_line(-6,-9,2,-9,1,CREAM_D)
	_p([-14,-25,-13,-30,-9,-34,-4,-36,5,-36,11,-32,14,-27,13,-23,9,-20,
		3,-18,-5,-19,-11,-21], INK)
	_p([-13,-25,-12,-30,-8,-33,-3,-35,5,-35,10,-32,13,-27,12,-24,8,-21,3,-19,
		-5,-20,-10,-22], COAL_L)
	_p([-12,-25,-9,-27,-4,-27,0,-25,4,-27,9,-27,12,-25,10,-22,5,-20,-4,-20,-10,-22], CREAM)
	_gem(1,-32,5,8,1,true)
	_gem(-8,-30,3,7,-1,true)
	_gem(9,-29,3,8,1,true)
	_eye(-6,-26,4,5,GOLD,AMBER,1)
	_eye(6,-26,4,5,GOLD,AMBER,-1)
	_r(-2,-24,1,1,WOOD_D)
	_r(2,-24,1,1,WOOD_D)
	_smile(0,-22,WOOD_D)
	if fposmod(_time, 2.1) < 0.28 or _charge > 0.64:
		var tongue = Color("#e68d8a")
		_r(0,-21,1,3,tongue)
		_r(-1,-19,3,1,tongue)
		_r(-1,-18,1,1,tongue)
		_r(1,-18,1,1,tongue)