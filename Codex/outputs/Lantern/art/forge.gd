extends RefCounted

const GOLD = Color("#f0bf69")
const IVORY = Color("#fff0ca")
const INK = Color("#211812")
const MUTED_INK = Color("#5c493a")
const COLORS={"positive":Color("12765e"),"negative":Color("a12e45"),"chaos":Color("69329e")}
const NUMERALS = ["一", "二", "三", "四", "五", "六", "七", "八", "九", "十", "十一"]


func show_ui(c,d):
	var i=c.focus
	var count=d.ids.size()
	var entry=c.db.index.get(d.ids[i],{})
	_cabinet(c)
	_paper(c,Rect2(782,100,1006,682))
	_profile(c,d,count)
	_slots(c,d,d.get("original_slots",d.base),count,i)
	_current(c,entry,i,d)
	_result(c,d,i)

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
	c.label(181,129,310,d.title,32,IVORY,0,c.serif)
	c.label(476,129,239,"%d 槽白卡   ·   %d / %d"%( [d.base,count-d.ids.count(""),count] ),20,GOLD,2)
	var price=c.db.value(d)
	var net=c.db.quote(d,c.db.rules.visitors.rates.find(1.0)).net
	c.label(181,177,168,"投入  %d"%d.cost,23,IVORY)
	c.label(353,177,156,"估价  %d"%price,23,GOLD)
	c.label(518,177,194,"货架  %+d"%net,23,c.JADE if net>=0 else c.PINK,2)
	var task="符合委托" if c.db.matches_order(d) else "当前委托"
	var goal=c.db.lantern_goal()
	if goal:
		var ready=c.db.imprint(d)==goal
		var request=c.db.rules.inscriptions[goal].name
		var offer="封卡可交付  %d 金"%c.db.lantern_price(d) if ready else "封卡前启用   ·   估价 +%d 金"%c.db.rules.order_bonus
		c.label(181,222,535,"萤需要「%s」    ·    %s"%[request,offer],22,c.JADE if ready else c.GOLD)
	else:
		c.label(181,222,535,"%s    ·    售出%s卡额外获得 %d 金币"%[task,c.db.CATS[c.db.request_type()],c.db.rules.order_bonus],20,c.JADE if c.db.matches_order(d) else Color("cebca3"))

func _slots(c,d,base,count,focus):
	var goal=d.get("goal","")
	if not goal:goal=c.db.imprint(d)
	var parts=c.db.ingredients(d,goal) if goal else []
	var ready=goal and not parts.has(-1)
	var cols=1 if count<=4 else 2
	var rows=ceili(float(count)/cols)
	var h=(515.0-7*(rows-1))/rows
	var w=729 if cols==1 else 360
	for i in count:
		var x=18+(i%cols)*369
		var y=267+floori(float(i)/cols)*(h+7)
		var r=Rect2(x,y,w if i!=count-1 or count%2==0 else 729,h)
		var a=c.db.index.get(d.ids[i],{})
		var used=d.used[i]
		var selected=i==focus
		var free=c.db.free_slot(d,i)
		var safe=int(c.db.rules.safe)
		var state="安全 %d/%d"%[safe-used,safe]
		var color=c.JADE
		if free:
			state="免费初抽"
			color=GOLD
		elif used>=safe:
			state="危险 %d/%d"%[c.db.limit()-used,c.db.limit()-safe] if used<c.db.limit() else "已用尽"
			color=c.PINK
		_steel(c,r,100+i,selected)
		var top=y+minf(32,h*0.26)
		c.label(x+20,top,157,("附加槽 " if i>=base else "词条 ")+NUMERALS[i],20,GOLD if selected else Color("d4c7c0"))
		if i in parts:c.star(Vector2(x+135,top),9,c.GOLD)
		if goal and used<c.db.limit():
			var chance=c.db.mark_chance(d,i,goal)
			var tint=c.PINK if ready and chance<0.5 else (c.SOFT if chance==0.0 else c.VIOLET)
			c.label(x+147,top,78,"%.1f%%"%(chance*100),19,tint,1)
		c.label(x+r.size.x-157,top,136,state,19,color,2)
		var row_h=minf(52,h*0.44)
		var cy=y+h*0.66
		var cw=r.size.x
		var name_box=Rect2(x+18,cy-row_h/2,cw-149,row_h)
		if a:
			_jewel(c,name_box,COLORS[a.polarity])
			if a.name.length()>10 and cw<500:
				var half=ceili(a.name.length()/2.0)
				c.label(x+23,cy-8,cw-159,a.name.left(half),16,IVORY,1)
				c.label(x+23,cy+8,cw-159,a.name.substr(half),16,IVORY,1)
			else:c.label(x+23,cy,cw-159,a.name,22,IVORY,1)
			var tx=x+cw-120
			_sun(c,Vector2(tx+9,cy-11),7,a.polarity)
			_gear(c,Vector2(tx+9,cy+12),7)
			c.label(tx+29,cy-11,64,c.db.TYPES[a.polarity],17,IVORY)
			c.label(tx+29,cy+12,64,c.db.CATS[a.category],17,IVORY)
		else:
			_rim(c,name_box,5,Color("95744a"))
			c.label(x+23,cy,cw-159,"＋  待抽取" if free else "空槽",20,GOLD,1)
		c.hit(x,y,cw,h,"slot",i)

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


func _current(c,a,i,d):
	_plaque(c,Rect2(814,119,144,54),"词条"+NUMERALS[i],23)
	if a:
		var badge=Rect2(981,121,clampf(_width(c.font,a.name,26)+50,160,743),51)
		_jewel(c,badge,COLORS[a.polarity])
		_light_text(c,badge.grow(-4),a.name,26)
		_paper_text(c,Rect2(839,182,885,91),a.description,26,INK,4)
		if a.flavor_text!="":_paper_text(c,Rect2(845,271,880,39),"“"+a.flavor_text+"”",19,MUTED_INK,2,true)
		_tag(c,Rect2(832,314,127,44),c.db.TYPES[a.polarity],a.polarity,true)
		_tag(c,Rect2(970,314,127,44),c.db.CATS[a.category],"gear",true)
		var without=d.duplicate(true)
		without.ids[i]=""
		_paper_text(c,Rect2(1135,312,586,47),"本槽对当前估价的贡献    %+d 金币"%(c.db.value(d)-c.db.value(without)),22,INK,1,false,HORIZONTAL_ALIGNMENT_RIGHT)
	else:
		_paper_text(c,Rect2(836,191,889,105),"附加槽首次抽取免费，不消耗安全重铸次数。" if c.db.free_slot(d,i) else "此处的词条已被清除，可以花费金币重铸。",25,INK,2)

func _result(c,d,i):
	var used=d.used[i]
	var safe=int(c.db.rules.safe)
	var free=c.db.free_slot(d,i)
	var fee=0 if free else c.db.fee(i)
	var out=used>=c.db.limit()
	var danger=used>=safe and not out
	var last={}
	for rec in d.get("history",[]):
		if rec.slot==i:last=rec
	var banner="免费初抽" if free else "随机重铸"
	var info=c.db.order_advice(d,i)
	var sale=info.sale
	var detail="当前按估价售出净赚 %d 金"%sale.net if sale.net>=0 else "当前按估价售出亏损 %d 金"%abs(sale.net)
	if c.db.matches_order(d):detail+="（含货架委托）"
	if sale.chance<=0:detail="估价超出顾客预算，需降价出售"
	detail+="    ·    立即替换，无法撤销"
	if out:
		banner="已用尽"
		detail="可以选择其他槽位，或完成制卡。"
	elif danger:
		banner="危险重铸"
		detail="碎卡概率 %d%%，整卡消失。上方概率已计入碎卡风险。"%roundi(c.db.risk(used)*100)
	elif free:detail=detail.split("    ·")[0]+"    ·    初抽不扣次数"
	_plaque(c,Rect2(832,396,195,48),"基础概率",21)
	var weights=c.db.book.roll_weights.polarity
	_paper_text(c,Rect2(1040,396,685,48),"正向 %d%%     负面 %d%%     混沌 %d%%"%[roundi(weights.positive*100),roundi(weights.negative*100),roundi(weights.chaos*100)],21,INK,1,false,HORIZONTAL_ALIGNMENT_RIGHT)
	var r=Rect2(838,455,895,111)
	_frame(c,r,64)
	_vortex(c,r.grow(-14),true)
	var verb="初抽" if free else "重铸"
	var text="仅本槽符合委托" if info.sole else ("另有槽位符合委托" if info.other else "尚缺"+c.db.CATS[c.db.request_type()]+"词条")
	if out:text+="   ·   次数用尽"
	else:text+="   ·   "+verb+"后符合委托 %.1f%%"%(info.prob*100)
	if c.db.lantern_goal():text="货架 · "+text
	var mark=c.db.imprint(d)
	var count=0
	for key in c.db.rules.inscriptions:
		if not c.db.ingredients(d,key).has(-1):count+=1
	var line="星纹刻印    ·    %d 组可用    ›"%count
	if mark:
		line="已启用「"+c.db.rules.inscriptions[mark].name+"」"
		if not out and not d.get("goal",""):
			line+="   ·   "+verb+"后保留 %.1f%%"%(100*c.db.mark_chance(d,i,mark))
		line+="   ›"
	var goal=d.get("goal","")
	if goal:
		var name=c.db.rules.inscriptions[goal].name
		if not c.db.ingredients(d,goal).has(-1):
			line="已凑齐「"+name+"」 · 点此选择刻印  ›"
			if not out:
				line="「%s」已凑齐   ·   %s后保留 %.1f%%   ·   点此启用  ›"%[name,verb,100*c.db.mark_chance(d,i,goal)]
		elif not out:
			var chance=c.db.mark_chance(d,i,goal)
			line="追踪「%s」 · 本槽下一抽凑齐 %.1f%%  ›"%[name,chance*100]
			if chance==0:line="「"+name+"」本槽一抽无法凑齐  ·  查看配方  ›"
		else:line="追踪「"+name+"」 · 本槽次数用尽  ›"
		if mark:
			var prefix="可能解除" if c.db.ingredients(d,mark,i).has(-1) else "已启用"
			text=prefix+c.db.rules.inscriptions[mark].name+"  ·  "+text
	c.draw_rect(Rect2(912,469,748,82),Color("211329b0"))
	_light_text(c,Rect2(861,466,849,45),line,26,Color("#ffdda4"))
	_light_text(c,Rect2(861,511,849,38),text,21,Color("#ffdaff"))
	c.hit(838,455,895,111,"marks")
	var desc="保留现有词条无需花费。"
	if last:
		var previous=c.db.index.get(last.old,{}).get("name","空槽")
		desc=previous+" → "+c.db.index[last.new].name+"    ·    "+(last.note if last.note!="" else "上次花费 %d 金，估价 %+d"%[last.spent,last.delta])
	elif free:desc="科技哥增加了三个可用槽位。"
	elif not out:desc="剩余安全重铸 %d 次    ·    本次重铸后余额 %d 金币"%[maxi(0,safe-used),maxi(0,c.db.s.gold-fee)]
	if not out and c.db.s.gold<fee:desc="还差 %d 金币，可以先完成制卡。"%(fee-c.db.s.gold)
	_paper_text(c,Rect2(837,571,897,45),desc,21,MUTED_INK,2)
	_paper_text(c,Rect2(837,620,897,46),detail,23,Color("942b1c") if danger else INK,2)
	var caption=banner if free else banner+"   ·   %d 金币"%fee
	if out:caption=banner
	if not out and c.db.s.gold>=fee:
		c.btn(832,680,322,81,caption,"first" if free else ("ask" if danger else "roll"),"risk" if danger else 0,c.PINK if danger else GOLD,27)
	else:_plaque(c,Rect2(832,680,322,81),caption,24,false)
	if d.get("tempered",false) or free or danger or out:
		_plaque(c,Rect2(1168,680,245,81),"引导已用" if d.get("tempered",false) else "不可引导",23,false)
	else:c.btn(1168,680,245,81,"引导重铸","guide",0,c.VIOLET,25)
	if count and not mark:
		c.btn(1427,680,311,81,"","finish",0,c.JADE,28)
		c.label(1430,706,305,"完成制卡",25,c.JADE,1)
		c.label(1430,740,305,"未启用刻印",18,GOLD,1)
	else:c.btn(1427,680,311,81,"完成制卡","finish",0,c.JADE,28)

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
