extends RefCounted

const PALETTES = {
	"forest": "101321 222c38 19252e 35464e 3b4c51 424c50 515f62 293942 465357 465a61 526469 7b8c86 34434e 607575 71563e b49864 dec488 2d4149 294e45 527763 b9c59c",
	"mine": "111326 25263d 1c2034 353a56 3b425e 403d57 525870 2b304a 494d66 484e70 53597b 858eac 373d5a 626a8f 78543f be9561 efcf89 30324e 502a59 a74d98 e4a7d1",
	"boss": "150f21 2e222f 221827 483342 503948 463646 614954 3b2937 59424d 594252 654c5b 927482 412d41 785b6b 805a37 c7a363 f6d88e 3e2839 553530 94644a d4a06c"
}

var scatter=preload("res://art/ground.gd").new()
var occluders={}

func foreground(c,area):
	if not occluders.has(area):return
	var data=occluders[area]
	var rng=RandomNumberGenerator.new()
	rng.state=data[1]
	_prop(c,data[0],rng,area,data[2])

func room(c: CanvasItem, theme: String, room_seed: int, doors: Array, boxes: Array,active=false) -> void:
	if not PALETTES.has(theme):
		theme = "forest"
	var keys = "ink grout pit flag flag_alt flag_warm edge shade grain stone stone_alt light face coping bronze gold glint med growth accent shine".split(" ")
	var swatches = String(PALETTES[theme]).split(" ")
	var p = {}
	for i in range(keys.size()):
		p[keys[i]] = Color.html("#" + swatches[i])
	var rng = RandomNumberGenerator.new()
	rng.seed = room_seed

	_floor(c, p, rng)
	for point in [Vector2i(104, 74), Vector2i(344, 74), Vector2i(104, 199), Vector2i(344, 199)]:
		_socket(c, p, point.x, point.y, theme == "boss")
	_margin_details(c, p, rng, theme)
	_compass(c, p, theme == "boss")

	_wall_run(c, p, rng, 0, 0, 448, 192, 256, doors.has("N"))
	_wall_run(c, p, rng, 1, 0, 448, 192, 256, doors.has("S"))
	_wall_run(c, p, rng, 2, 32, 240, 104, 168, doors.has("W"))
	_wall_run(c, p, rng, 3, 32, 240, 104, 168, doors.has("E"))

	for px in [0, 432]:
		_pier(c, p, px, 0, 16, 34)
		_pier(c, p, px, 234, 16, 22)
	for px in [174, 256]:
		if doors.has("N"):
			_pier(c, p, px, 0, 18, 34)
		if doors.has("S"):
			_pier(c, p, px, 240, 18, 16)
	for py in [86, 168]:
		if doors.has("W"):
			_pier(c, p, 0, py, 16, 18)
		if doors.has("E"):
			_pier(c, p, 432, py, 16, 18)

	var corners=[Vector2(24,38),Vector2(424,38),Vector2(23,226),Vector2(425,226)]
	for point in corners:
		for i in range(9,0,-1):
			c.draw_circle(point,10+i*5,Color("0b0c1210"))
		for i in 20:
			var at=point+Vector2(rng.randi_range(-14,14),rng.randi_range(-8,8))
			var tint=p.accent if i%3 else p.growth
			_r(c,at.x,at.y,4,2,p.ink)
			_r(c,at.x,at.y-2,3,3,tint)
			_r(c,at.x+1,at.y-3,2,1,p.shine)
	for x in [55,129,317,391]:
		var y=30
		_r(c,x-9,4,18,30,p.ink)
		_r(c,x-7,5,14,26,p.face)
		_r(c,x-5,6,10,24,p.stone_alt)
		_r(c,x-8,5,16,2,p.light)
		_r(c,x-7,29,14,3,p.bronze)
		if theme=="boss":
			_r(c,x-6,10,12,34,Color("6d2034"))
			for j in 6:_r(c,x-6+j,44+j,12-j*2,1,p.gold)
			_kite(c,x,37,3,p.gold)
		else:
			for j in 6:
				var dx=x-14+rng.randi_range(0,26)
				var length=rng.randi_range(3,13)
				for k in length:
					_r(c,dx,5+k*2,2,3,p.growth)
					if k%2==0:_r(c,dx-1,5+k*2,3,1,p.accent)
	for i in 7:
		_r(c,16,32+i*3,416,3,Color(0.03,0.02,0.08,0.17-i*0.022))
		_r(c,16+i*2,32,2,208,Color(0.03,0.02,0.08,0.12-i*0.015))
		_r(c,430-i*2,32,2,208,Color(0.03,0.02,0.08,0.12-i*0.015))
	# Warm or amethyst light pools on the same floor as the actors.
	var light=Color("ba81ff") if theme=="mine" else Color("ffb766")
	for x in [55,129,317,391]:
		for i in range(14,0,-1):
			var spread=i*3.4
			var pool=PackedVector2Array()
			for j in 24:
				var ray=Vector2.RIGHT.rotated(j*TAU/24.0)
				pool.append(Vector2(x,55)+ray*Vector2(spread,spread*1.17))
			c.draw_colored_polygon(pool,Color(light,0.012))
	scatter.paint(c,theme,room_seed,boxes)
	preload("res://art/terrain.gd").paint(c,theme,room_seed,boxes)
	if active:occluders.clear()
	var props = boxes.duplicate()
	props.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.end.y < b.end.y)
	for area in props:
		for shift in [2,4,6]:
			c.draw_rect(Rect2(area.position+Vector2(-shift,shift),area.size),Color("090d1735"))
		if active:occluders[area]=[p,rng.state,theme]
		_prop(c, p, rng, area, theme)

func _r(c, x: int, y: int, w: int, h: int, tint: Color) -> void:
	if w > 0 and h > 0:
		c.draw_rect(Rect2(x, y, w, h), tint)

func _floor(c, p: Dictionary, rng: RandomNumberGenerator) -> void:
	_r(c, 0, 0, 448, 256, p.grout)
	var flags = [p.flag, p.flag, p.flag_alt, p.flag_warm]
	for row in range(12):
		var y = row * 23
		var h = mini(23, 256 - y)
		var seam = -(row % 2) * 24
		while seam < 448:
			var next_seam = seam + rng.randi_range(39, 56)
			var x = maxi(0, seam)
			var w = mini(448, next_seam) - x
			seam = next_seam
			var stone = flags[rng.randi_range(0, 3)]
			_r(c, x + 1, y + 2, w - 2, h - 3, p.shade)
			_r(c, x + 2, y + 1, w - 4, h - 3, stone)
			_r(c, x + 1, y + 4, w - 3, h - 8, stone)
			_r(c, x + 3, y + 1, w - 7, 1, p.edge)
			_r(c, x + 1, y + 4, 1, h - 10, p.edge)
			if w < 16 or h < 12:
				continue
			var fleck = x + rng.randi_range(5, w - 8)
			_r(c, fleck, y + 6, rng.randi_range(2, 5), 1, p.grain)
			_r(c, x + w - 8, y + h - 6, 4, 1, p.shade)
			if rng.randi_range(0, 2) == 0:
				_r(c, fleck, y + h - 4, 1, 4, p.grout)
				_r(c, fleck - 3, y + h - 5, 4, 1, p.shade)
				_r(c, fleck - 4, y + h - 8, 1, 3, p.shade)
				_r(c, fleck - 3, y + h - 4, 3, 1, p.grain)

func _wall_run(c, p: Dictionary, rng: RandomNumberGenerator, side: int, first: int, last: int, gap_a: int, gap_b: int, open: bool) -> void:
	if open:
		_wall(c, p, rng, side, first, gap_a)
		_wall(c, p, rng, side, gap_b, last)
	else:
		_wall(c, p, rng, side, first, last)

func _wall(c, p: Dictionary, rng: RandomNumberGenerator, side: int, a: int, b: int) -> void:
	var length = b - a
	var shadow = Color(p.ink, 0.46)
	var penumbra = Color(p.ink, 0.23)
	if side < 2:
		var y = 0 if side == 0 else 240
		var h = 32 if side == 0 else 16
		var cap = 12 if side == 0 else 8
		if side == 0:
			_r(c, a, 32, length, 9, penumbra)
			_r(c, a, 32, length, 4, shadow)
		else:
			_r(c, a, 235, length, 5, penumbra)
			_r(c, a, 238, length, 2, shadow)
		_r(c, a, y, length, h, p.ink)
		_r(c, a, y + cap + 2, length, h - cap - 4, p.face)
		_course(c, p, rng, a, b, y + 1, cap - 1, true)
		_course(c, p, rng, a, b, y + cap + 2, h - cap - 4, false)
		_r(c, a + 1, y + h - 3, length - 2, 1, p.stone)
		return

	var x = 0 if side == 2 else 432
	var cast_x = 16 if side == 2 else 426
	var bevel_x = x + (2 if side == 2 else 5)
	_r(c, cast_x, a, 6, length, penumbra)
	_r(c, 16 if side == 2 else 430, a, 2, length, shadow)
	_r(c, x, a, 16, length, p.ink)
	_r(c, x + 1, a, 14, length, p.face)
	var y = a
	while y < b:
		var h = mini(rng.randi_range(16, 25), b - y)
		_r(c, bevel_x + 1, y + 1, 8, h - 2, p.coping)
		_r(c, bevel_x, y + 2, 8, h - 4, p.stone)
		_r(c, bevel_x + 1, y + 1, 6, 1, p.light)
		_r(c, bevel_x, y + 3, 1, h - 6, p.coping)
		_r(c, cast_x - 2 if side == 2 else x + 1, y + 2, 1, h - 4, p.stone_alt)
		_r(c, x + 1, y + h - 1, 14, 1, p.ink)
		y += h

func _course(c, p: Dictionary, rng: RandomNumberGenerator, a: int, b: int, y: int, h: int, cap: bool) -> void:
	var x = a
	while x < b:
		var w = mini(rng.randi_range(25, 45), b - x)
		var body = p.stone if rng.randi_range(0, 2) == 0 else p.stone_alt
		_r(c, x, y + 1, w - 1, h - 1, p.face)
		_r(c, x + 1, y, w - 3, h - 1, body)
		_r(c, x + 2, y, w - 5, 1, p.light if cap else p.coping)
		if cap and w >= 12:
			_r(c, x + 1, y + 2, 1, h - 4, p.coping)
			_r(c, x + w - 9, y + h - 3, 5, 1, p.stone)
			_r(c, x + w - 7, y + h - 4, 2, 1, p.face)
		x += w

func _pier(c, p: Dictionary, x: int, y: int, w: int, h: int) -> void:
	_r(c, x, y + 2, w, h - 2, p.ink)
	_r(c, x + 1, y + 1, w - 2, 5, p.coping)
	_r(c, x + 3, y, w - 6, 1, p.light)
	_r(c, x + 2, y + 2, w - 5, 1, p.light)
	_r(c, x + 2, y + 6, w - 4, h - 11, p.face)
	_r(c, x + 3, y + 7, 2, h - 13, p.light)
	_r(c, x + 5, y + 7, 2, h - 13, p.stone_alt)
	_r(c, x + w - 5, y + 7, 2, h - 13, p.stone)
	_r(c, x + 1, y + h - 5, w - 2, 4, p.stone)
	_r(c, x + 2, y + h - 5, w - 4, 1, p.coping)
	var mid = y + (h >> 1) + 1
	_kite(c, x + (w >> 1), mid, 2, p.ink)
	_kite(c, x + (w >> 1), mid, 1, p.gold)

func _kite(c, x: int, y: int, radius: int, tint: Color) -> void:
	for dy in range(-radius, radius + 1):
		var span = (radius - absi(dy)) * 2
		_r(c, x - span, y + dy, span * 2 + 1, 1, tint)

func _socket(c, p: Dictionary, x: int, y: int, gilded: bool) -> void:
	_r(c, x - 17, y - 5, 34, 10, p.shade)
	_r(c, x - 15, y - 7, 30, 14, p.shade)
	_r(c, x - 14, y - 5, 28, 10, p.ink)
	_r(c, x - 13, y - 2, 26, 6, p.pit)
	_r(c, x - 12, y + 5, 24, 1, p.edge)
	for dx in [-10, -5, 0, 5, 10]:
		_r(c, x + dx, y - 3, 1, 7, p.bronze if gilded else p.shade)
	_kite(c, x - 23, y, 2, p.bronze)
	_kite(c, x + 23, y, 2, p.bronze)
	_r(c, x - 24, y, 3, 1, p.gold)
	_r(c, x + 22, y, 3, 1, p.gold)

func _margin_details(c, p: Dictionary, rng: RandomNumberGenerator, theme: String) -> void:
	var points = [Vector2i(41, 49), Vector2i(121, 45), Vector2i(318, 49), Vector2i(397, 57),
		Vector2i(53, 93), Vector2i(396, 91), Vector2i(44, 185), Vector2i(405, 190),
		Vector2i(65, 222), Vector2i(143, 218), Vector2i(305, 220), Vector2i(393, 224)]
	for i in range(points.size()):
		var x = points[i].x + rng.randi_range(-4, 4)
		var y = points[i].y + rng.randi_range(-3, 3)
		if theme == "forest":
			_r(c, x - 11, y + 2, 23, 3, p.growth)
			_r(c, x - 7, y + 5, 13, 2, p.growth)
			for dy in range(0, 12, 2):
				var reach = 2 + mini(dy, 9 - (dy >> 1))
				var stem_x = x + (dy >> 2)
				_r(c, stem_x - reach, y - dy, reach * 2 + 1, 1, p.accent)
				_r(c, stem_x - reach - 2, y - dy - 1, 3, 1, p.accent)
				_r(c, stem_x + reach - 1, y - dy - 1, 3, 1, p.accent)
			_r(c, x + 1, y - 8, 1, 11, p.accent)
			_r(c, x + 11, y - 3, 3, 1, p.shine)
			_r(c, x + 13, y - 2, 3, 1, p.shine)
			_r(c, x - 14, y + 7, 4, 1, p.shine)
		elif theme == "mine":
			for step in range(4):
				_r(c, x - 12 + step * 4, y + 4 - step, 5, 1, p.bronze)
			_r(c, x - 8, y + 3, 3, 1, p.gold)
			if i % 3 != 1:
				_shard(c, p, x - 2, y - 11, 8, 15)
				_shard(c, p, x + 4, y - 5, 6, 10)
			else:
				_r(c, x + 5, y - 2, 2, 2, p.accent)
		else:
			_r(c, x - 12, y, 25, 1, p.bronze)
			_kite(c, x, y, 4, p.bronze)
			_kite(c, x, y, 3, p.flag_alt)
			_kite(c, x, y, 1, p.gold)
			_r(c, x - 12, y - 1, 2, 2, p.gold)
			_r(c, x + 11, y - 1, 2, 2, p.gold)

func _oval(c, x: int, y: int, rx: int, ry: int, tint: Color) -> void:
	var previous = -1
	var start = -ry
	for dy in range(-ry, ry + 2):
		var reach = -1
		if dy <= ry:
			var depth = float(dy) / ry
			reach = int(rx * sqrt(maxf(0.0, 1.0 - depth * depth)))
		if previous != reach:
			if previous >= 0:
				_r(c, x - previous, y + start, previous * 2 + 1, dy - start, tint)
			start = dy
			previous = reach

func _facet(c, a: Vector2i, b: Vector2i, d: Vector2i, tint: Color) -> void:
	var vertices = [a, b, d]
	for py in range(mini(a.y, mini(b.y, d.y)), maxi(a.y, maxi(b.y, d.y))):
		var left = INF
		var right = -INF
		for i in range(3):
			var from = vertices[i]
			var to = vertices[(i + 1) % 3]
			if py < mini(from.y, to.y) or py >= maxi(from.y, to.y):
				continue
			var edge_x = lerpf(from.x, to.x, (py + 0.5 - from.y) / (to.y - from.y))
			left = minf(left, edge_x)
			right = maxf(right, edge_x)
		if left < right:
			_r(c, ceili(left - 0.5), py, ceili(right - 0.5) - ceili(left - 0.5), 1, tint)

func _compass(c, p: Dictionary, gilded: bool) -> void:
	var q = Vector2i(224, 136)
	_oval(c, q.x, q.y + 1, 71, 44, p.shade)
	_oval(c, q.x, q.y, 69, 43, p.bronze)
	_oval(c, q.x, q.y + 1, 66, 40, p.ink)
	_oval(c, q.x, q.y, 62, 37, p.med)
	for i in range(32):
		var angle = TAU * i / 32.0
		var x = q.x + roundi(cos(angle) * 64.0)
		var y = q.y + roundi(sin(angle) * 39.0)
		if i % 4 == 0:
			_kite(c, x, y, 2, p.bronze)
			_r(c, x - 1, y - 1, 3, 1, p.glint if i >= 16 else p.gold)
		else:
			_r(c, x, y, 2, 1, p.gold if i >= 16 else p.bronze)
		if gilded or i % 2 == 0:
			_r(c, q.x + roundi(cos(angle) * 54.0), q.y + roundi(sin(angle) * 32.0), 1, 1, p.gold if gilded else p.coping)

	for sx in [-1, 1]:
		for sy in [-1, 1]:
			var tip = q + Vector2i(sx * 36, sy * 22)
			var root = q + Vector2i(0, sy * 8)
			_facet(c, tip, root, q + Vector2i(sx * 13, 0), p.shade)
			_facet(c, tip, q, root, p.gold if gilded else p.bronze)
			_kite(c, q.x + sx * 42, q.y + sy * 24, 1, p.bronze)
			_r(c, q.x + sx * 42, q.y + sy * 24, 1, 1, p.glint)
	for direction in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
		var vertical = direction.x == 0
		var tip = q + direction * (31 if vertical else 54)
		var cross = Vector2i(-direction.y, direction.x) * (12 if vertical else 7)
		_facet(c, tip, q, q + cross, p.gold)
		_facet(c, tip, q, q - cross, p.bronze)
		if vertical:
			_r(c, tip.x, tip.y, 1, 1, p.glint)
	_kite(c, q.x, q.y, 8, p.ink)
	_kite(c, q.x, q.y, 6, p.gold)
	_kite(c, q.x, q.y, 4, p.bronze)
	_kite(c, q.x, q.y, 2, p.glint)
	_r(c, q.x - 1, q.y, 3, 1, p.ink)
	for sx in [-1, 1]:
		var x = q.x + sx * 89
		_r(c, x - 13, q.y, 27, 1, p.bronze)
		_kite(c, x, q.y, 3, p.bronze)
		_kite(c, x, q.y, 1, p.gold)

func _shard(c, p: Dictionary, x: int, y: int, w: int, h: int) -> void:
	if w < 5 or h < 7:
		return
	var ridge=w>>1
	for row in h:
		var half=maxi(1,roundi(ridge*minf(1.0,float(row+1)/maxf(3,h*0.37))))
		_r(c,x+ridge-half,y+row,half*2,1,p.ink)
		_r(c,x+ridge-half+1,y+row,half-1,1,p.accent)
		_r(c,x+ridge,y+row,half-1,1,p.growth)
		if row<h*0.68:_r(c,x+ridge-half+1,y+row,1,1,p.shine)
		if row<h*0.34:_r(c,x+ridge,y+row,1,1,Color("ffe0ff"))

func _prop(c, p: Dictionary, rng: RandomNumberGenerator, area: Rect2, theme: String) -> void:
	var x = maxi(0, ceili(area.position.x))
	var y = maxi(0, ceili(area.position.y))
	var end_x = mini(448, floori(area.end.x))
	var end_y = mini(256, floori(area.end.y))
	var w = end_x - x
	var h = end_y - y
	_r(c, x, y, w, h, p.ink)
	if w < 11 or h < 9:
		_r(c, x + 1, y + 1, w - 2, h - 2, p.stone)
		return

	var style = posmod(int(x+y+h),4) if theme=="forest" else rng.randi_range(0, 3)
	var top = y - mini(y, mini(8, 2 + (h >> 2)))
	var lip = top + mini(13, maxi(5, (h + y - top) >> 2))
	if theme == "mine" and style >= 2:
		var mound = y + (h >> 1)
		_r(c, x + 2, mound, w - 4, end_y - mound - 2, p.face)
		_r(c, x + 1, mound + 3, w - 2, end_y - mound - 6, p.stone)
		var shard_w = mini(15,maxi(5, w >> 2))
		_shard(c, p, x + w - shard_w - 1, top + 4, shard_w, end_y - top - 8)
		_shard(c, p, x + ((w - shard_w) >> 1), top, shard_w, end_y - top - 3)
		_shard(c, p, x + 1, y + (h >> 2), shard_w, h - (h >> 2) - 2)
		return
	if (style == 0 or (x<=120 and h<=45)) and theme != "boss":
		_crate(c, p, x, top, w, lip, end_y)
		return

	_r(c, x + 1, top + 2, w - 2, end_y - top - 3, p.face)
	_r(c, x + 2, top, w - 4, lip - top, p.stone)
	_r(c, x + 1, top + 2, w - 3, lip - top - 3, p.stone_alt)
	_r(c, x + 3, top, w - 6, 1, p.light)
	_r(c, x + 1, top + 3, 1, lip - top - 4, p.coping)
	_r(c, x + 2, lip, w - 4, 1, p.ink)
	_r(c, x + 2, lip + 2, 2, end_y - lip - 5, p.stone_alt)
	_r(c, x + 3, end_y - 4, w - 6, 2, p.stone)
	if w>34 and h>22:
		for seam in range(x+17,end_x-6,18):
			_r(c,seam,top+2,1,lip-top-2,p.shade)
			_r(c,seam,lip+1,1,end_y-3-lip,p.pit)
			_r(c,seam+1,lip+1,1,end_y-4-lip,p.stone_alt)
		for seam in range(lip+9,end_y-3,10):
			_r(c,x+3,seam,w-6,1,p.pit)
			_r(c,x+3,seam+1,w-6,1,p.stone)
	var mid = x + (w >> 1)
	_r(c, mid, top + 2, 1, 3, p.face)
	_r(c, mid - 3, top + 5, 4, 1, p.face)
	if theme == "boss" or style == 1:
		var center_y = (lip + end_y - 2) >> 1
		_kite(c, mid, center_y, 2, p.ink)
		_kite(c, mid, center_y, 1, p.gold)
		_r(c, mid, center_y - 2, 1, 1, p.glint)
	elif theme == "forest":
		for dy in range(0, mini(12, end_y - lip - 2), 2):
			var vine_x = mini(end_x - 5, x + 3 + (dy >> 2))
			_r(c, vine_x, lip + dy, 2, 2, p.growth)
			_r(c, vine_x + 1, lip + dy, 3, 1, p.accent)

func _crate(c, p: Dictionary, x: int, top: int, w: int, lip: int, bottom: int) -> void:
	var wood = Color("#65473d")
	var endgrain = Color("#86624a")
	var joint = Color("#412d35")
	_r(c, x + 1, top + 1, w - 2, bottom - top - 2, p.ink)
	_r(c, x + 2, top, w - 4, lip - top, endgrain)
	_r(c, x + 2, lip + 1, w - 4, bottom - lip - 3, wood)
	for px in range(x + 6, x + w - 3, 6):
		_r(c, px, top + 1, 1, lip - top - 2, wood)
	for py in range(lip + 5, bottom - 2, 5):
		_r(c, x + 2, py, w - 4, 1, joint)
		_r(c, x + 3, py + 1, w - 6, 1, endgrain)
	for px in [x + 2, x + w - 5]:
		_r(c, px, top + 1, 3, bottom - top - 3, p.face)
		_r(c, px, top + 1, 1, bottom - top - 3, p.coping)
		_r(c, px + 1, lip + 2, 1, 1, p.glint)
		_r(c, px + 1, bottom - 4, 1, 1, p.light)