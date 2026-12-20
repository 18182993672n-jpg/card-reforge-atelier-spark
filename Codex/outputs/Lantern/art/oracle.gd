extends RefCounted

const INK = Color("#100c20")
const NIGHT = Color("#211531")
const INDIGO = Color("#35285a")
const VIOLET = Color("#625488")
const LILAC = Color("#9e8ab7")
const WINE = Color("#460e30")
const RED = Color("#851939")
const ROSE = Color("#c83e58")
const GOLD = Color("#d79740")
const BRASS = Color("#85502c")
const SUN = Color("#ffe59a")
const IVORY = Color("#fff0d0")
const BONE = Color("#c5aab9")

func _poly(c, xy: Array, tint: Color, at: Vector2 = Vector2.ZERO, side: int = 1) -> void:
	var points = PackedVector2Array()
	for i in range(0, xy.size(), 2):
		points.append(at + Vector2(xy[i] * side, xy[i + 1]))
	c.draw_colored_polygon(points, tint)

func _cut(c, a: Vector2, axis: Vector2, rib: Vector2, xy: Array, tint: Color) -> void:
	var points = PackedVector2Array()
	for i in range(0, xy.size(), 2):
		points.append((a + axis * xy[i] + rib * xy[i + 1]).round())
	c.draw_colored_polygon(points, tint)

func _joint(p: Vector2, side: int, lift: float) -> Vector2:
	return Vector2(p.x * side, p.y - lift * clampf((p.x - 12.0) / 46.0, 0.0, 1.0))

func _feather(c, side: int, lift: float, data: Array, upper: bool) -> void:
	var a = _joint(Vector2(data[0], data[1]), side, lift)
	var axis = _joint(Vector2(data[2], data[3]), side, lift) - a
	var rib = Vector2(-axis.y, axis.x).normalized() * data[4] * side
	var fill = VIOLET if upper else INDIGO
	var light = LILAC if upper else VIOLET
	_cut(c, a, axis, rib, [0,0,.20,-1,.62,-.9,.88,-.5,1,0,.84,.55,.44,1,.16,.75], INK)
	_cut(c, a, axis, rib, [.08,0,.24,-.69,.60,-.62,.86,-.32,.94,0,.80,.33,.45,.73,.22,.48], fill)
	_cut(c, a, axis, rib, [.19,-.18,.46,-.48,.73,-.23,.82,0,.48,-.04], light)
	_cut(c, a, axis, rib, [.73,-.39,.88,-.33,.98,0,.82,.37,.72,.42,.81,0], BRASS)
	_cut(c, a, axis, rib, [.80,-.27,.89,-.22,.97,0,.85,.15], GOLD)

func _halo(c, t: float, charge: float, rage: bool) -> void:
	var hub = Vector2(0, -60)
	for i in range(16):
		var angle = i * TAU / 16.0
		var ray = Vector2.from_angle(angle)
		var cross = Vector2(-ray.y, ray.x)
		var length = 35.0 + float(i % 2) * 2.0
		if rage:
			length = 37.0 + sin(t * 7.0 + i * 2.0) * 1.8
		_cut(c, hub, ray, cross, [31,-2.4,length,0,31,2.4,33,0], GOLD if rage else BRASS)
		if rage or i % 4 == 0:
			c.draw_line((hub + ray * 33.0).round(), (hub + ray * (length - .5)).round(), SUN, 1)
	c.draw_circle(hub, 34, INK)
	c.draw_circle(hub, 32, GOLD)
	c.draw_circle(hub + Vector2(2, 2), 29, BRASS)
	c.draw_circle(hub + Vector2(2, 2), 27, NIGHT)
	c.draw_arc(hub, 30, PI * .98, PI * 1.77, 28, IVORY if rage else SUN, 2)
	c.draw_arc(hub, 32, .02, 1.18, 18, SUN, 1)
	c.draw_arc(hub + Vector2(2, 2), 23, 3.15, 5.72, 24, INDIGO, 1)
	for i in range(4):
		var turn = t * .36 + i * TAU / 4.0
		var radius = 28.5 - charge * 4.0
		c.draw_arc(hub, radius, turn, turn + .2 + charge * .58, 14, SUN if rage or charge > .5 else GOLD, 1)

func _card(c, angle: float, charge: float, rage: bool) -> void:
	var at = Vector2(cos(angle) * (51.0 - charge * 5.0), -56.0 + sin(angle) * 29.0).round()
	var axis = Vector2(1, sin(angle + .8) * .32)
	var rib = Vector2(-axis.y, 1)
	_cut(c, at, axis, rib, [-5,-7,3,-8,5,-5,5,6,3,8,-4,7,-5,5], INK)
	_cut(c, at, axis, rib, [-4,-6,3,-7,4,-5,4,6,2,7,-4,6], GOLD)
	_cut(c, at, axis, rib, [-3,-5,3,-5,3,5,-3,5], RED)
	_cut(c, at, axis, rib, [0,-4,2,0,0,4,-2,0], SUN if rage else ROSE)
	_cut(c, at, axis, rib, [0,-2,1,0,0,2,-1,0], IVORY)

func _robes(c, charge: float, rage: bool) -> void:
	_poly(c, [-12,-55,12,-55,23,-46,16,-30,17,-22,24,-5,17,-2,7,-3,4,0,-4,0,-7,-3,-17,-2,-24,-5,-17,-22,-16,-30,-23,-46], INK)
	_poly(c, [-17,-6,-15,-4,-10,-5,-8,-9,-5,-9,-4,-6,4,-6,5,-9,8,-9,10,-5,15,-4,17,-6,15,-1,9,-1,6,-3,3,-1,-3,-1,-6,-3,-9,-1,-15,-1], BRASS)
	for side in [-1, 1]:
		_poly(c, [0,-52,12,-53,21,-45,14,-31,15,-22,22,-6,15,-4,5,-7,0,-4], WINE, Vector2.ZERO, side)
		_poly(c, [3,-46,14,-47,16,-40,10,-30,12,-19,18,-8,12,-7,7,-12,6,-22], RED, Vector2.ZERO, side)
		_poly(c, [10,-28,12,-27,14,-17,20,-7,17,-6,11,-16], BRASS, Vector2.ZERO, side)
		_poly(c, [15,-42,17,-43,14,-33,11,-28,10,-30], ROSE, Vector2.ZERO, side)
		_poly(c, [4,-54,12,-57,20,-54,25,-47,19,-47,20,-43,14,-44,11,-39,6,-45], INK, Vector2.ZERO, side)
		_poly(c, [5,-53,12,-55,19,-52,22,-48,17,-50,18,-45,13,-47,11,-42,8,-46], INDIGO, Vector2.ZERO, side)
		_poly(c, [9,-53,13,-54,19,-51,14,-52,15,-48,11,-50,11,-46,9,-49], VIOLET, Vector2.ZERO, side)
		c.draw_rect(Rect2(side * 13 - 1, -36, 2, 2), GOLD)
		c.draw_line(Vector2(8 * side, -8), Vector2(17 * side, -5), GOLD, 1)
	_poly(c, [-7,-44,7,-44,6,-24,8,-11,0,-5,-8,-11,-6,-24], GOLD)
	_poly(c, [-5,-42,5,-42,4,-24,6,-12,0,-8,-6,-12,-4,-24], RED)
	for y in [-30, -23, -16]:
		_poly(c, [0,-3,2,0,0,3,-2,0], GOLD, Vector2(0, y))
	_poly(c, [-7,-43,-4,-47,4,-47,7,-43,5,-37,0,-33,-5,-37], INK)
	_poly(c, [-5,-43,-3,-46,3,-46,5,-43,4,-38,0,-35,-4,-38], SUN)
	_poly(c, [0,-45,4,-42,3,-39,0,-36,-3,-39,-4,-42], WINE)
	_poly(c, [0,-45,3,-42,0,-38,-3,-42], ROSE)
	c.draw_rect(Rect2(-1, -43, 2, 2), IVORY if rage or charge > .4 else SUN)

func _mask(c, at: Vector2, charge: float, rage: bool) -> void:
	_poly(c, [-19,-86,-12,-82,-7,-77,0,-79,7,-77,12,-82,19,-86,18,-66,15,-59,7,-54,0,-50,-7,-54,-15,-59,-18,-66], INK, at)
	for side in [-1, 1]:
		_poly(c, [0,-76,7,-74,13,-79,17,-83,16,-67,13,-60,6,-56,0,-53], BONE, at, side)
		_poly(c, [1,-74,7,-72,12,-76,16,-81,15,-69,12,-63,8,-61,6,-58,2,-60], IVORY, at, side)
		_poly(c, [2,-68,7,-71,14,-72,15,-68,12,-64,7,-63,3,-65], NIGHT, at, side)
		_poly(c, [4,-67,8,-69,13,-70,12,-67,9,-65,6,-65], ROSE if rage else BRASS, at, side)
		_poly(c, [5,-67,9,-69,12,-69,11,-67,8,-65], SUN if rage else GOLD, at, side)
		c.draw_rect(Rect2(at + Vector2(8 * side - 1, -69), Vector2(2, 2)), IVORY)
		c.draw_rect(Rect2(at + Vector2(11 * side - 1, -62), Vector2(2, 1)), BRASS)
		c.draw_rect(Rect2(at + Vector2(8 * side - 1, -59), Vector2(2, 1)), VIOLET)
		if rage:
			c.draw_line(at + Vector2(11 * side, -68), at + Vector2(16 * side, -70), SUN, 1)
			c.draw_rect(Rect2(at + Vector2(14 * side - 1, -73), Vector2(2, 1)), GOLD)
	_poly(c, [0,-77,3,-74,2,-71,0,-69,-2,-71,-3,-74], GOLD, at)
	_poly(c, [0,-76,1,-74,0,-72,-1,-74], IVORY if rage or charge > .5 else WINE, at)
	_poly(c, [0,-67,4,-62,2,-57,0,-54,-2,-57,-4,-62], INK, at)
	_poly(c, [0,-65,2,-62,0,-57,-2,-62], GOLD, at)
	c.draw_rect(Rect2(at + Vector2(-1, -63), Vector2(1, 3)), SUN)

func draw(c, t:float, warn:float, rage:bool,rear=false) -> void:
	var charge = smoothstep(0.0, 1.0, clampf(warn, 0.0, 1.0))
	var lift = 2.5 * sin(t * 2.5) + charge * 15.0 + (4.0 if rage else 0.0)
	var orbit = t * (1.15 if rage else .8) + charge * .6
	_halo(c, t, charge, rage)
	for i in range(5):
		var angle = orbit + i * TAU / 5.0
		if sin(angle) < 0.0:
			_card(c, angle, charge, rage)
	for side in [-1, 1]:
		for data in [[38,-61,58,-63,4], [36,-61,57,-53,5], [33,-60,53,-43,6], [29,-58,46,-36,6], [25,-55,38,-30,6], [20,-53,29,-26,5], [16,-51,22,-29,5]]:
			_feather(c, side, lift, data, false)
		for data in [[31,-59,49,-61,4], [26,-57,44,-52,4], [22,-54,37,-44,4], [18,-51,29,-37,4]]:
			_feather(c, side, lift, data, true)
	_robes(c, charge, rage)
	if rear:
		var hood=Vector2(0,roundf(sin(t*2.5)-charge*2.0))
		_poly(c,[-14,-49,-12,-73,0,-83,12,-73,14,-49,0,-25],INK,hood)
		_poly(c,[-12,-51,-10,-72,0,-80,10,-72,12,-51,0,-30],INDIGO,hood)
		_poly(c,[-11,-60,0,-55,11,-60,0,-42],GOLD,hood)
		_poly(c,[-8,-57,0,-54,8,-57,0,-45],WINE,hood)
		_poly(c,[0,-66,4,-61,0,-56,-4,-61],SUN,hood)
	else:_mask(c, Vector2(0, roundf(sin(t * 2.5) - charge * 2.0)), charge, rage)
	for i in range(5):
		var angle = orbit + i * TAU / 5.0
		if sin(angle) >= 0.0:
			_card(c, angle, charge, rage)