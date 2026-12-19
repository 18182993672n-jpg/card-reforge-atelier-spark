extends RefCounted

const GOLD = Color("#f0bf69")
const IVORY = Color("#fff0ca")
const INK = Color("#211812")
const MUTED_INK = Color("#5c493a")
const JEWELS = [
	Color("#0753cb"), Color("#8709aa"), Color("#e86409"),
	Color("#087c76"), Color("#a12a46")
]
const NUMERALS = ["一", "二", "三", "四", "五", "六", "七", "八", "九", "十", "十一"]


func show_ui(c, d: Dictionary, preview: String) -> void:
	var base = int(d.base)
	var count = base + 3
	var focus = int(c.focus)
	var active = focus >= 0 and focus < count and focus < d.ids.size()
	var current: Dictionary = {}
	var candidate: Dictionary = {}
	var used = 0
	if active:
		used = int(d.used[focus])
		var id = str(d.ids[focus])
		if not id.is_empty():
			current = c.db.index[id]
	if not preview.is_empty():
		candidate = c.db.index[preview]

	_cabinet(c)
	_paper(c, Rect2(782, 100, 1006, 682))
	_profile(c, d, count)
	_slots(c, d, base, count, focus)
	_current(c, current, focus, active, used, not preview.is_empty())
	_preview(c, candidate, d)


func _noise(seed: int, sample: int) -> float:
	var k = posmod(seed * 7919 + sample * 104729, 65521)
	return float(posmod(k * k * 37 + k * 127 + 17, 65521)) / 65521.0


func _notch(r: Rect2, k: float) -> PackedVector2Array:
	return PackedVector2Array([
		r.position + Vector2(k, 0), Vector2(r.end.x - k, r.position.y),
		Vector2(r.end.x, r.position.y + k), r.end - Vector2(0, k),
		r.end - Vector2(k, 0), Vector2(r.position.x + k, r.end.y),
		Vector2(r.position.x, r.end.y - k), r.position + Vector2(0, k)
	])


func _fill(c, r: Rect2, k: float, color: Color) -> void:
	c.draw_colored_polygon(_notch(r, k), color)


func _rim(c, r: Rect2, k: float, color: Color, weight: float = 1.0) -> void:
	var points = _notch(r, k)
	points.append(points[0])
	c.draw_polyline(points, color, weight, true)


func _diamond(c, p: Vector2, x: float, y: float, color: Color) -> void:
	c.draw_colored_polygon(PackedVector2Array([
		p - Vector2(0, y), p + Vector2(x, 0),
		p + Vector2(0, y), p - Vector2(x, 0)
	]), color)


func _star(c, p: Vector2, radius: float, color: Color) -> void:
	var points = PackedVector2Array()
	for i in range(8):
		var angle = float(i) * PI / 4.0 - PI / 2.0
		var reach = radius if i % 2 == 0 else radius * 0.24
		points.append(p + Vector2(cos(angle) * 0.82, sin(angle)) * reach)
	c.draw_colored_polygon(points, color)


func _rivet(c, p: Vector2, radius: float, brass: bool = true) -> void:
	c.draw_circle(p + Vector2(0.7, 1.1), radius + 1.1, Color("#100c0d"), true, -1.0, true)
	_diamond(c, p, radius + 0.9, radius + 0.9, Color("#946138") if brass else Color("#596879"))
	c.draw_circle(p, radius * 0.76, Color("#9c662d") if brass else Color("#576983"), true, -1.0, true)
	c.draw_line(p - Vector2(radius * 0.45, radius * 0.45), p + Vector2(radius * 0.24, -radius * 0.38), Color("#ffe1a0") if brass else Color("#c1d1e2"), 1.2, true)
	c.draw_line(p + Vector2(-0.4, 0.9), p + Vector2(radius * 0.45, radius * 0.38), Color("#382521"), 1.0, true)


func _corners(c, r: Rect2, length: float, heavy: bool, bright: bool = false) -> void:
	for i in range(4):
		var dx = 1.0 if i % 2 == 0 else -1.0
		var dy = 1.0 if i < 2 else -1.0
		var p = Vector2(r.position.x + 3.0 if dx > 0.0 else r.end.x - 3.0,
			r.position.y + 3.0 if dy > 0.0 else r.end.y - 3.0)
		var x = Vector2(dx, 0)
		var y = Vector2(0, dy)
		var lip = length * 0.48
		var points = PackedVector2Array([
			p + y * length, p + y * (lip * 0.55) + x * (lip * 0.55),
			p + x * length, p + x * length + y * (lip * 0.52),
			p + (x + y) * lip, p + y * length + x * (lip * 0.52)
		])
		var base = Color("#352c2c") if heavy else Color("#50331e")
		c.draw_colored_polygon(points, base)
		points.append(points[0])
		c.draw_polyline(points, Color("#eab566") if bright else Color("#9b6943"), 1.2, true)
		_rivet(c, p + (x + y) * (lip * 0.59), maxf(1.8, length * 0.15), not heavy or bright)


func _wood(c, r: Rect2, seed: int, vertical: bool = false) -> void:
	_fill(c, r, 5.0, Color("#201519"))
	_fill(c, r.grow(-1.5), 4.0, Color("#4a2d25"))
	_rim(c, r.grow(-2.5), 4.0, Color("#69442e"), 1.6)
	var long_side = r.size.y if vertical else r.size.x
	var short_side = r.size.x if vertical else r.size.y
	for i in range(clampi(int(long_side / 6.0), 12, 95)):
		var u = 5.0 + _noise(seed, i * 4) * (long_side - 10.0)
		var v = 4.0 + _noise(seed, i * 4 + 1) * (short_side - 8.0)
		var reach = minf(long_side - 4.0 - u, 4.0 + _noise(seed, i * 4 + 2) * 75.0)
		var ripple = (_noise(seed, i * 4 + 3) - 0.5) * 2.6
		var a = Vector2(v, u) if vertical else Vector2(u, v)
		var b = Vector2(v + ripple, u + reach * 0.64) if vertical else Vector2(u + reach * 0.64, v + ripple)
		var e = Vector2(v, u + reach) if vertical else Vector2(u + reach, v)
		var ink = Color(0.75, 0.41, 0.22, 0.19) if i % 3 == 0 else Color(0.06, 0.035, 0.05, 0.46)
		c.draw_polyline(PackedVector2Array([r.position + a, r.position + b, r.position + e]), ink, 1.0 + float(i % 4) * 0.55, true)


func _frame(c, r: Rect2, seed: int, bright: bool = false) -> void:
	_fill(c, r, 7.0, Color("#1b1211"))
	_wood(c, r.grow(-2.0), seed)
	_rim(c, r.grow(-4.0), 5.0, GOLD if bright else Color("#a2724b"), 2.0)
	_rim(c, r.grow(-8.0), 4.0, Color("#26181a"), 2.0)
	c.draw_line(r.position + Vector2(12, 4), Vector2(r.end.x - 12, r.position.y + 4), Color("#ffe0a1") if bright else Color("#c28c60"), 1.5, true)
	c.draw_line(Vector2(r.position.x + 9.0, r.end.y - 4.0), r.end - Vector2(10, 4), Color("#613a25"), 2.0, true)
	_corners(c, r.grow(-1.0), 19.0, true, bright)


func _steel(c, r: Rect2, seed: int, selected: bool = false) -> void:
	if selected:
		_rim(c, r.grow(2.0), 9.0, Color(1.0, 0.61, 0.12, 0.18), 5.0)
		_rim(c, r.grow(0.5), 7.0, Color(1.0, 0.67, 0.18, 0.45), 4.0)
	_fill(c, r, 7.0, Color("#0d0d12"))
	_fill(c, r.grow(-3.0), 6.0, Color("#272018") if selected else Color("#15171d"))
	var inner = r.grow(-6.0)
	for row in range(12):
		var t = float(row) / 12.0
		var shade = Color("#352a1a").lerp(Color("#201a17"), t) if selected else Color("#1e222b").lerp(Color("#11131a"), t)
		var y = inner.position.y + inner.size.y * t
		c.draw_rect(Rect2(inner.position.x, y, inner.size.x, minf(inner.end.y - y, inner.size.y / 12.0 + 0.5)), shade)
	for i in range(clampi(int(r.size.x / 12.0), 16, 75)):
		var x = inner.position.x + 3.0 + _noise(seed, i * 3) * (inner.size.x - 10.0)
		var y = inner.position.y + 3.0 + _noise(seed, i * 3 + 1) * (inner.size.y - 8.0)
		c.draw_line(Vector2(x, y), Vector2(minf(inner.end.x - 1.0, x + 4.0 + 22.0 * _noise(seed, i * 3 + 2)), y - 1.0), Color(0.54, 0.49, 0.46, 0.035), 1.0, true)
	_rim(c, r.grow(-5.0), 6.0, Color("#4d3824") if selected else Color("#2d2e38"))
	_rim(c, r.grow(-2.0), 6.0, Color("#ffc667") if selected else Color("#8a5938"), 2.0 if selected else 1.4)
	c.draw_line(r.position + Vector2(13, 2), Vector2(r.end.x - 13, r.position.y + 2), Color("#ffedb3") if selected else Color("#bd8554"), 1.25, true)
	_corners(c, r, 14.0, false, selected)


func _cabinet(c) -> void:
	c.draw_rect(Rect2(0, 84, 1800, 726), Color("#0c0c11"))
	c.draw_rect(Rect2(9, 92, 747, 697), Color("#17161a"))
	_wood(c, Rect2(1, 85, 1798, 16), 11)
	_wood(c, Rect2(1, 781, 1798, 28), 21)
	_wood(c, Rect2(1, 86, 17, 721), 22, true)
	_wood(c, Rect2(744, 86, 40, 721), 23, true)
	_wood(c, Rect2(1785, 86, 14, 721), 24, true)
	c.draw_line(Vector2(761, 91), Vector2(761, 799), Color("#1a1113"), 4.0)
	c.draw_line(Vector2(769, 103), Vector2(769, 779), Color("#a27551"), 1.5)
	for p in [Vector2(1, 86), Vector2(1, 781), Vector2(739, 86), Vector2(739, 774), Vector2(1767, 86), Vector2(1767, 777)]:
		var bracket = Rect2(p, Vector2(31, 27))
		_fill(c, bracket, 5.0, Color("#2b2930"))
		_rim(c, bracket.grow(-1.0), 4.0, Color("#76533e"), 1.5)
		_rivet(c, p + Vector2(8, 8), 2.8)
		_rivet(c, p + Vector2(23, 18), 3.2)


func _paper(c, r: Rect2) -> void:
	_fill(c, r.grow(2.0), 7.0, Color("#322219"))
	_fill(c, r, 6.0, Color("#997450"))
	var inner = r.grow(-3.0)
	_fill(c, inner, 4.0, Color("#c5a782"))
	for i in range(245):
		var x = _noise(90, i * 5)
		var y = _noise(90, i * 5 + 1)
		var size = 2.0 + _noise(90, i * 5 + 2) * 23.0
		if i % 3 == 0:
			x = x * x * x * 0.27
			if i % 2 == 0:
				x = 1.0 - x
		var p = inner.position + Vector2(size + x * (inner.size.x - size * 2.0), size + y * (inner.size.y - size * 2.0))
		var points = PackedVector2Array()
		for n in range(8):
			var angle = float(n) * TAU / 8.0
			var reach = size * (0.58 + 0.42 * _noise(91 + i, n))
			points.append(p + Vector2(cos(angle), sin(angle) * 0.78) * reach)
		var ink = Color(0.33, 0.19, 0.12, 0.053) if i % 4 < 3 else Color(1.0, 0.88, 0.68, 0.11)
		c.draw_colored_polygon(points, ink)
	for i in range(195):
		var p = inner.position + Vector2(5.0 + _noise(94, i * 3) * (inner.size.x - 12.0),
			4.0 + _noise(94, i * 3 + 1) * (inner.size.y - 8.0))
		var reach = 0.6 + _noise(94, i * 3 + 2) * 3.3
		c.draw_line(p, p + Vector2(reach, reach * 0.32), Color(0.29, 0.17, 0.10, 0.095), 1.0, true)
	for i in range(8):
		_rim(c, r.grow(-2.0 - float(i) * 1.5), 5.0, Color(0.31, 0.17, 0.08, 0.16 - float(i) * 0.016), 2.5)
	for p in [r.position + Vector2(12, 11), Vector2(r.end.x - 11, r.position.y + 12),
		Vector2(r.position.x + 11, r.end.y - 11), r.end - Vector2(11, 11)]:
		c.draw_circle(p, 2.6, Color("#a08265"))
		c.draw_circle(p - Vector2(0.4, 0.7), 1.15, Color("#e6cba8"))
	c.draw_line(Vector2(784, 376), Vector2(1786, 376), Color(0.32, 0.19, 0.12, 0.27), 8.0, true)
	c.draw_line(Vector2(785, 375), Vector2(1785, 375), Color("#69503b"), 2.0, true)
	c.draw_line(Vector2(785, 378), Vector2(1785, 378), Color("#deb994"), 1.6, true)


func _crest(c, r: Rect2) -> void:
	_frame(c, r, 31, true)
	var field = r.grow(-12.0)
	_fill(c, field, 5.0, Color("#39251f"))
	_rim(c, field, 5.0, Color("#c5874b"), 1.4)
	_rim(c, field.grow(-4.0), 4.0, Color("#66422e"))
	var p = r.get_center()
	_diamond(c, p + Vector2(1, 2), 34, 37, Color("#160e13"))
	_diamond(c, p, 31, 34, Color("#f3ab53"))
	_diamond(c, p, 27, 30, Color("#6c3824"))
	_diamond(c, p, 24, 27, Color("#24191d"))
	_star(c, p, 22, Color("#b55d2d"))
	_star(c, p - Vector2(0, 1), 17, Color("#ffcf84"))
	_star(c, p - Vector2(1, 2), 10, Color("#fff2b9"))
	for offset in [Vector2(-19, -17), Vector2(20, 16), Vector2(18, -18), Vector2(-17, 19)]:
		_diamond(c, p + offset, 1.8, 2.8, Color("#a2633d"))


func _jewel(c, r: Rect2, color: Color) -> void:
	_fill(c, Rect2(r.position + Vector2(0, 1), r.size), 4.0, Color("#191019"))
	_fill(c, r, 4.0, color.darkened(0.39))
	_fill(c, r.grow(-2.0), 3.0, color)
	c.draw_rect(Rect2(r.position.x + 3.0, r.get_center().y, r.size.x - 6.0, r.size.y * 0.5 - 3.0), Color(0.09, 0.01, 0.14, 0.12))
	c.draw_line(r.position + Vector2(5, 2), Vector2(r.end.x - 6, r.position.y + 2), color.lightened(0.34), 1.5)
	_diamond(c, r.position + Vector2(4, 4), 1.7, 2.1, color.lightened(0.60))
	_diamond(c, r.end - Vector2(4, 4), 1.7, 2.1, color.lightened(0.36))


func _profile(c, d: Dictionary, count: int) -> void:
	_steel(c, Rect2(17, 94, 730, 166), 34)
	_crest(c, Rect2(42, 120, 116, 122))
	c.label(181, 127, 539, str(d.title), 31, IVORY)
	var shown = 0
	var occupied = 0
	for i in range(mini(count, d.ids.size())):
		var id = str(d.ids[i])
		if id.is_empty():
			continue
		occupied += 1
		if shown < 3:
			var entry: Dictionary = c.db.index[id]
			c.label(181, 165 + shown * 29, 544, str(entry.description), 20, JEWELS[i % JEWELS.size()].lightened(0.23))
			shown += 1
	if occupied > shown:
		c.label(479, 126, 237, "共 %d 条词条" % occupied, 18, Color("#bfaaa0"), 2)


func _slots(c, d: Dictionary, base: int, count: int, focus: int) -> void:
	var rows = ceili(float(count) / 2.0)
	var gap = 7.0
	var height = (514.0 - float(rows - 1) * gap) / float(rows)
	var reference_heights = [90.0, 100.0, 82.0, 78.0, 64.0, 65.0]
	var y = 267.0
	for row in range(rows):
		var h = reference_heights[row] if rows == 6 else height
		for col in range(2):
			var i = row * 2 + col
			if i >= count:
				break
			var w = 729.0 if col == 0 and i == count - 1 else 360.0
			var r = Rect2(18.0 + float(col) * 369.0, y, w, h)
			var unlocked = i < d.ids.size()
			var entry: Dictionary = {}
			var used = 0
			if unlocked:
				used = int(d.used[i])
				var id = str(d.ids[i])
				if not id.is_empty():
					entry = c.db.index[id]
			_slot(c, r, i, entry, used, i >= base, unlocked, focus == i)
		y += h + gap


func _slot(c, r: Rect2, i: int, entry: Dictionary, used: int, extra: bool, unlocked: bool, selected: bool) -> void:
	_steel(c, r, 100 + i, selected)
	var x = r.position.x
	var y = r.position.y
	var cy = r.get_center().y
	var color = IVORY if selected else Color("#c6c8d1")
	if not unlocked:
		color = Color("#918d91")
	c.label(x + 22, cy - minf(18.0, r.size.y * 0.19), 164, "词条" + NUMERALS[i], 20, color)
	var uses_color = Color("#c8c3c5")
	if used >= 3:
		uses_color = Color("#efa86c")
	if selected:
		uses_color = Color("#ffe5a1")
	if not unlocked:
		uses_color = Color("#87818b")
	c.label(x + 296, cy + 1, 45, ("%d/3" % (3 - used) if used<=3 else "险%d" % (6-used)), 20, uses_color, 2)

	if entry.is_empty():
		var p = Vector2(x + 175, cy + 1)
		var size = clampf(r.size.y * 0.39, 22.0, 37.0)
		_diamond(c, p + Vector2(0, 1.5), size + 2, size + 2, Color("#0d0c11"))
		_diamond(c, p, size, size, Color("#695749") if unlocked else Color("#494249"))
		_diamond(c, p, size - 2, size - 2, Color("#222028"))
		_diamond(c, p, size - 5, size - 5, Color("#16161d"))
		_star(c, p + Vector2(1, 1), size * 0.64, Color("#0c0c10"))
		_star(c, p, size * 0.59, Color("#68584e") if unlocked else Color("#504952"))
		c.draw_line(p - Vector2(0, size * 0.49), p, Color("#8c796c") if unlocked else Color("#736970"), 1.0, true)
	else:
		var jewel_h = clampf(r.size.y * 0.45, 25.0, 43.0)
		var name = Rect2(x + 22, y + r.size.y * 0.48, 154, jewel_h)
		var badge = Rect2(x + 187, cy - 22.0, 94, 23)
		if r.size.y >= 80.0:
			badge = Rect2(x + 187, cy - 32.0, 94, 29)
		_jewel(c, name, JEWELS[i % JEWELS.size()])
		var caption = str(entry.name)
		if caption.length() > 10 and jewel_h >= 36.0:
			var half = ceili(caption.length() / 2.0)
			c.label(name.position.x + 3, name.get_center().y - 8, 148, caption.left(half), 14, IVORY, 1)
			c.label(name.position.x + 3, name.get_center().y + 8, 148, caption.substr(half), 14, IVORY, 1)
		else:
			_light_text(c, name.grow(-4.0), caption, 17)
		_tag(c, badge, str(c.db.TYPES[entry.polarity]), str(entry.polarity), false)
		badge.position.y += badge.size.y + 4.0
		_tag(c, badge, str(c.db.CATS[entry.category]), "gear", false)

	if extra or not unlocked:
		var add = Rect2(x + 224, cy - 16.0, 67, 32)
		if not entry.is_empty():
			add = Rect2(x + 122, cy - minf(18.0, r.size.y * 0.19) - 11, 54, 21)
		_plaque(c, add, "附加", 15 if entry.is_empty() else 12, unlocked)
	if unlocked:
		c.hit(x, y, r.size.x, r.size.y, "slot", i)


func _sun(c, p: Vector2, s: float, kind: String) -> void:
	var color = Color("#e9a02e")
	if kind == "negative":
		color = Color("#bd614b")
	elif kind == "chaos":
		color = Color("#e8ae49")
	for i in range(8):
		var angle = TAU * float(i) / 8.0
		var ray = Vector2(cos(angle), sin(angle))
		c.draw_line(p + ray * (s * 0.66), p + ray * (s + 0.8), Color("#231614"), 4.1, true)
		c.draw_line(p + ray * (s * 0.69), p + ray * s, color, 2.2, true)
	c.draw_circle(p, s * 0.69, Color("#2c1b14"), true, -1.0, true)
	c.draw_circle(p, s * 0.54, color, true, -1.0, true)
	c.draw_circle(p - Vector2(s * 0.14, s * 0.19), s * 0.25, color.lightened(0.67), true, -1.0, true)


func _gear(c, p: Vector2, s: float) -> void:
	var points = PackedVector2Array()
	for i in range(32):
		var angle = float(i) * TAU / 32.0
		var reach = s if i % 4 < 2 else s * 0.73
		points.append(p + Vector2(cos(angle), sin(angle)) * reach)
	c.draw_colored_polygon(points, Color("#708092"))
	points.append(points[0])
	c.draw_polyline(points, Color("#181a20"), 1.6, true)
	c.draw_arc(p - Vector2(0.3, 0.4), s * 0.64, PI * 0.88, PI * 1.87, 14, Color("#c3d0db"), 1.25, true)
	c.draw_circle(p, s * 0.39, Color("#20222c"), true, -1.0, true)
	_diamond(c, p, s * 0.23, s * 0.25, Color("#bbc9d8"))


func _tag(c, r: Rect2, text: String, icon: String, paper: bool) -> void:
	var edge = Color("#856548") if paper else Color("#303a49")
	var fill = Color("#c8aa85") if paper else Color("#222936")
	_fill(c, r, 4.0, edge)
	_fill(c, r.grow(-1.5), 3.0, fill)
	_rim(c, r.grow(-3.0), 2.0, Color("#ddc09a") if paper else Color("#161c27"))
	var icon_x = 27.0 if paper else 19.0
	var p = Vector2(r.position.x + icon_x, r.get_center().y)
	if icon == "gear":
		_gear(c, p, minf(r.size.y * 0.34, 13.0))
	else:
		_sun(c, p, minf(r.size.y * 0.35, 13.0), icon)
	if paper:
		_paper_text(c, Rect2(r.position.x + 46.0, r.position.y, r.size.x - 55.0, r.size.y), text, 22, INK, 1)
	else:
		c.label(r.position.x + 34.0, p.y, r.size.x - 39.0, text, 17, Color("#e2e4eb"), 1)


func _plaque(c, r: Rect2, text: String, size: int, lit: bool = true) -> void:
	_fill(c, Rect2(r.position + Vector2(0, 2), r.size), 5.0, Color(0.12, 0.07, 0.06, 0.48))
	_fill(c, r, 5.0, Color("#241816"))
	_fill(c, r.grow(-2.0), 4.0, Color("#483124") if lit else Color("#31282a"))
	_fill(c, r.grow(-5.0), 3.0, Color("#2d2224") if lit else Color("#241f24"))
	_rim(c, r.grow(-2.0), 4.0, Color("#aa7648") if lit else Color("#65564c"))
	c.draw_line(r.position + Vector2(6, 3), Vector2(r.end.x - 6, r.position.y + 3), Color("#c28f5f") if lit else Color("#7e695c"), 1.0, true)
	for p in [r.position + Vector2(5, 5), r.end - Vector2(5, 5)]:
		_rivet(c, p, 1.5, lit)
	if not text.is_empty():
		c.label(r.position.x + 6, r.get_center().y, r.size.x - 12, text, size, IVORY if lit else Color("#a0958f"), 1)


func _current(c, entry: Dictionary, focus: int, active: bool, used: int, has_preview: bool) -> void:
	var label = "当前词条"
	if focus >= 0 and focus < NUMERALS.size():
		label = "词条" + NUMERALS[focus]
	_plaque(c, Rect2(808, 119, 134, 49), label, 23)
	if entry.is_empty():
		var text = "请选择词条槽位" if not active else "空槽位"
		_paper_text(c, Rect2(960, 120, 630, 44), text, 23, MUTED_INK, 1, false, HORIZONTAL_ALIGNMENT_LEFT)
	else:
		var name = str(entry.name)
		var width = clampf(_width(c.font, name, 21) + 35.0, 126.0, 791.0)
		var badge = Rect2(960, 124, width, 41)
		_jewel(c, badge, JEWELS[focus % JEWELS.size()])
		_light_text(c, badge.grow(-6.0), name, 21)
		_paper_text(c, Rect2(846, 176, 888, 62), str(entry.description), 25, INK, 3)
		var flavor = str(entry.flavor_text)
		if not flavor.is_empty():
			_paper_text(c, Rect2(852, 237, 873, 38), "“" + flavor + "”", 20, MUTED_INK, 2, true)
		_tag(c, Rect2(1121, 293, 133, 49), str(c.db.TYPES[entry.polarity]), str(entry.polarity), true)
		_tag(c, Rect2(1274, 293, 133, 49), str(c.db.CATS[entry.category]), "gear", true)
	_roll_button(c, active, focus, used, has_preview)


func _roll_button(c, active: bool, focus: int, used: int, has_preview: bool) -> void:
	var r = Rect2(1534, 273, 227, 82)
	var enabled = active and has_preview and used < 6
	var danger = active and used >= 3 and used < 6
	c.draw_rect(Rect2(r.position + Vector2(1, 4), r.size), Color(0.19, 0.10, 0.07, 0.25))
	_frame(c, r, 54, enabled)
	_fill(c, r.grow(-10.0), 5.0, Color("#271e21") if enabled else Color("#30272a"))
	_rim(c, r.grow(-10.0), 5.0, Color("#713d29") if enabled and danger else Color("#513c35"))
	var p = r.position + Vector2(54, 41)
	c.draw_circle(p, 25.0, Color("#3a2724"), true, -1.0, true)
	_roll_icon(c, p, GOLD if enabled else Color("#8c7867"))
	c.label(r.position.x + 91, r.position.y + 27, 116, "刷新", 26, IVORY if enabled else Color("#a39894"), 1)

	var note = "请选择槽位"
	if active:
		note = "费用 " + _money(int(c.db.fee(focus)))
		if used >= 6:
			note = "次数已用尽"
		elif not has_preview:
			note = "暂无预览"
	c.label(r.position.x + 82, r.position.y + 56, 132, note, 15, GOLD if enabled else Color("#b0a39a"), 1)
	if danger:
		_paper_text(c, Rect2(1412, 300, 113, 40), "碎卡率 %d%%" % roundi(c.db.rules.risk[used - 3] * 100), 16, Color("#9a3321"), 1, false, HORIZONTAL_ALIGNMENT_RIGHT)
	if enabled:
		if danger:
			c.hit(r.position.x, r.position.y, r.size.x, r.size.y, "ask", "risk")
		else:
			c.hit(r.position.x, r.position.y, r.size.x, r.size.y, "roll", 0)


func _roll_icon(c, p: Vector2, tint: Color) -> void:
	for i in range(2):
		var begin = float(i) * PI + 0.22
		var end = begin + 2.28
		c.draw_arc(p + Vector2(0, 1), 17.5, begin, end, 20, Color("#160f13"), 7.0, true)
		c.draw_arc(p, 17.5, begin, end, 20, tint, 4.0, true)
		var radial = Vector2(cos(end), sin(end))
		var tangent = Vector2(-radial.y, radial.x)
		var point = p + radial * 17.5
		c.draw_colored_polygon(PackedVector2Array([
			point + tangent * 6.5, point - tangent * 5.0 + radial * 5.8,
			point - tangent * 5.0 - radial * 5.8
		]), tint)


func _preview(c, entry: Dictionary, d: Dictionary) -> void:
	_plaque(c, Rect2(847, 393, 217, 45), "新词条预览", 22)
	var r = Rect2(869, 437, 828, 136)
	c.draw_rect(Rect2(r.position + Vector2(1, 5), r.size), Color(0.25, 0.12, 0.07, 0.30))
	_frame(c, r, 64)
	var well = Rect2(895, 461, 776, 87)
	_vortex(c, well, not entry.is_empty())
	_rim(c, well.grow(2.0), 7.0, Color("#21121f"), 3.0)
	_rim(c, well.grow(-1.0), 5.0, Color("#743678"), 1.2)
	_corners(c, r, 27.0, true)
	if entry.is_empty():
		c.label(923, 505, 720, "暂无预览", 27, Color("#b697c7"), 1)
	else:
		_light_text(c, Rect2(929, 463, 707, 82), str(entry.name), 34, Color("#ffc5ff"))
		_paper_text(c, Rect2(930, 583, 705, 105), str(entry.description), 24, INK, 4)
		var flavor = str(entry.flavor_text)
		if not flavor.is_empty():
			_paper_text(c, Rect2(905, 690, 555, 39), "“" + flavor + "”", 18, MUTED_INK, 2, true)
		_tag(c, Rect2(1482, 687, 128, 44), str(c.db.TYPES[entry.polarity]), str(entry.polarity), true)
		_tag(c, Rect2(1630, 687, 131, 44), str(c.db.CATS[entry.category]), "gear", true)
	_finish(c, int(c.db.value(d)))


func _vortex(c, r: Rect2, ready: bool) -> void:
	_fill(c, r, 7.0, Color("#170e20"))
	var p = r.get_center()
	var t = float(c.t)
	var flash = clampf(float(c.flash) * 2.0, 0.0, 1.0)
	var strength = 1.0 if ready else 0.32
	for i in range(27):
		var k = float(i) / 26.0
		var glow = pow(maxf(0.0, sin(k * PI)), 0.65)
		var shade = Color("#160f21").lerp(Color("#48205e"), glow * strength * (0.67 + flash * 0.31))
		c.draw_rect(Rect2(r.position.x + 6, r.position.y + 3.0 + k * (r.size.y - 9.0), r.size.x - 12.0, 3.25), shade)
	for band in range(3):
		var points = PackedVector2Array()
		for i in range(97):
			var a = TAU * float(i) / 96.0
			var wave = 1.0 + 0.018 * sin(a * 5.0 - t * 1.1 + float(band))
			var x = cos(a) * r.size.x * (0.448 - float(band) * 0.014) * wave
			var y = sin(a) * (31.0 - float(band) * 3.5) + cos(a * 2.0 - t * 0.7) * 2.6 - x * 0.017
			points.append(p + Vector2(x, y))
		c.draw_polyline(points, Color(0.70, 0.08, 1.0, (0.11 + flash * 0.10) * strength), 9.0 - float(band), true)
		c.draw_polyline(points, Color(0.78, 0.15, 1.0, (0.47 - 0.12 * float(band) + flash * 0.24) * strength), 1.4, true)
	for i in range(82):
		var a = _noise(71, i * 3) * TAU + t * (0.075 + float(i % 6) * 0.015)
		var depth = _noise(71, i * 3 + 1)
		var v = p + Vector2(cos(a) * (170.0 + depth * 177.0), sin(a) * (11.0 + depth * 20.0))
		var pulse = 0.5 + 0.5 * sin(t * 3.2 + float(i) * 2.1)
		var tint = Color(0.94, 0.37 + 0.44 * pulse, 1.0, strength * (0.16 + 0.65 * pulse))
		if i % 13 == 0:
			var s = 2.5 + pulse * 2.4 + flash
			c.draw_circle(v, s + 2.0, Color(0.84, 0.19, 1.0, 0.16 * strength), true, -1.0, true)
			_star(c, v, s, tint)
		else:
			c.draw_circle(v, 0.5 + _noise(71, i * 3 + 2) * 0.95, tint, true, -1.0, true)


func _coin(c, p: Vector2) -> void:
	c.draw_circle(p + Vector2(1, 1.6), 12.5, Color("#745034"), true, -1.0, true)
	c.draw_circle(p, 11.3, Color("#d9922c"), true, -1.0, true)
	c.draw_arc(p, 9.1, 0, TAU, 24, Color("#ffe1a0"), 1.4, true)
	c.draw_arc(p + Vector2(0.8, 0.6), 7.4, 0, TAU, 20, Color("#a85f22"), 1.1, true)
	_diamond(c, p, 4, 6, Color("#f9c56a"))


func _finish(c, value: int) -> void:
	var r = Rect2(1534, 739, 227, 39)
	_plaque(c, r, "", 20)
	_rim(c, r.grow(-3.0), 4.0, Color("#d6a157"), 1.5)
	var p = r.position + Vector2(30, 19.5)
	_diamond(c, p, 12, 14, Color("#1e171a"))
	_diamond(c, p, 10, 11, Color("#b4773c"))
	_diamond(c, p, 8, 9, Color("#533126"))
	_star(c, p, 7, Color("#ffcf79"))
	c.label(r.position.x + 45, r.get_center().y, r.size.x - 57, "封印成卡", 22, IVORY, 1)

	var price = "预估价  " + _money(value)
	var width = minf(391.0, _width(c.font, price, 20))
	var x = 1511.0 - width
	_coin(c, Vector2(x - 17, 757))
	_paper_text(c, Rect2(x, 738, width + 1, 38), price, 20, INK, 1, false, HORIZONTAL_ALIGNMENT_RIGHT)
	c.hit(r.position.x, r.position.y, r.size.x, r.size.y, "finish", 0)


func _money(value: int) -> String:
	var raw = str(value)
	var out = ""
	var first = 1 if value < 0 else 0
	for i in range(raw.length()):
		if i > first and (raw.length() - i) % 3 == 0:
			out += ","
		out += raw.substr(i, 1)
	return out


func _width(font: Font, text: String, size: int) -> float:
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x


func _word_part(ch: String) -> bool:
	var code = ch.unicode_at(0)
	return (code >= 48 and code <= 57) or (code >= 65 and code <= 90) or (code >= 97 and code <= 122)


func _wrap(font: Font, text: String, size: int, width: float, limit: int) -> Array[String]:
	var lines: Array[String] = []
	for paragraph in text.split("\n"):
		var rest = paragraph.strip_edges()
		while _width(font, rest, size) > width and rest.length() > 1:
			var lo = 1
			var hi = rest.length()
			while lo < hi:
				var mid = (lo + hi + 1) >> 1
				if _width(font, rest.left(mid), size) <= width:
					lo = mid
				else:
					hi = mid - 1
			var cut = mini(lo, rest.length() - 1)
			var end = cut
			while end > 0 and _word_part(rest.substr(end - 1, 1)) and _word_part(rest.substr(end, 1)):
				end -= 1
			if end > 0:
				cut = end
			lines.append(rest.left(cut).strip_edges())
			if lines.size() > limit:
				return lines
			rest = rest.substr(cut).strip_edges()
		lines.append(rest)
		if lines.size() > limit:
			break
	return lines


func _fit(font: Font, text: String, r: Rect2, size: int, minimum: int, limit: int) -> Dictionary:
	var lines: Array[String] = []
	var pitch = 0.0
	var allowed = limit
	for attempt in range(size, minimum - 1, -1):
		size = attempt
		pitch = ceilf(font.get_height(size)) + 1.0
		allowed = clampi(floori((r.size.y + 2.0) / pitch), 1, limit)
		lines = _wrap(font, text, size, r.size.x, allowed)
		if lines.size() <= allowed:
			break
	if lines.size() > allowed:
		lines.resize(allowed)
		var last = lines[allowed - 1].strip_edges()
		while not last.is_empty() and _width(font, last + "…", size) > r.size.x:
			last = last.left(last.length() - 1)
		lines[allowed - 1] = last + "…"
	return {"lines": lines, "size": size, "pitch": pitch}


func _light_text(c, r: Rect2, text: String, size: int, tint: Color = IVORY) -> void:
	var fit = _fit(c.font, text, r, size, maxi(12, size - 6), 2)
	var lines: Array = fit.lines
	var y = r.get_center().y - float(lines.size() - 1) * float(fit.pitch) * 0.5
	for line in lines:
		c.label(r.position.x, y, r.size.x, line, fit.size, tint, 1)
		y += float(fit.pitch)


func _paper_text(c, r: Rect2, text: String, size: int, ink: Color, limit: int, serif: bool = false, align: int = HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var font: Font = c.font
	if serif:
		var alternate = c.get("serif") as Font
		if alternate != null:
			font = alternate
	var fit = _fit(font, text, r, size, maxi(12, size - 8), limit)
	var lines: Array = fit.lines
	var ascent = font.get_ascent(fit.size)
	var descent = font.get_descent(fit.size)
	var y = r.get_center().y + (ascent - descent - float(lines.size() - 1) * float(fit.pitch)) * 0.5
	for line in lines:
		var x = r.position.x
		var width = _width(font, line, fit.size)
		if align == HORIZONTAL_ALIGNMENT_CENTER:
			x += (r.size.x - width) * 0.5
		elif align == HORIZONTAL_ALIGNMENT_RIGHT:
			x += r.size.x - width
		if serif:
			c.draw_string(font, Vector2(x, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fit.size, ink)
		else:
			c.draw_string(c.font, Vector2(x, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fit.size, ink)
		y += float(fit.pitch)
