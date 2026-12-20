extends RefCounted

func draw(c, t: float) -> void:
	var s = c.db.s
	var level = int(s.get("guild", 0))
	var items = c.db.rules.guild
	var gold = int(s.get("gold", 0))
	var dust = int(s.get("dust", 0))
	var sold = int(s.sold)
	var wins = int(s.wins)
	c.label(109, 187, 394, "售卡与出征解锁改造", 19, c.SOFT, 1)
	c.label(523, 187, 394, "永久改造", 28, c.GOLD, 1)
	c.label(937, 187, 394, "已完成 %d / 3" % level, 19, c.JADE, 1)
	for i in range(3):
		var x = 109 + i * 414
		var item = items[i]
		var current = i == level
		var done = i < level
		var edge = Color("634737")
		if current:
			edge = c.GOLD
		elif done:
			edge = Color("638576")
		c.frame(x, 216, 394, 500, Color("251914"), edge)
		c.frame(x + 9, 225, 376, 482, Color("302019"), Color("563d30"))
		for side in [-1, 1]:
			for row in [232, 700]:
				c.draw_rect(Rect2(x + 195 + side * 178, row, 4, 4), edge)
		_medal(c, Vector2(x + 197, 343), i, current, t)
		c.label(x + 14, 457, 366, item.name, 31, c.GOLD if current else c.BONE, 1)
		c.label(x + 14, 492, 366, item.desc, 20, c.SOFT, 1)
		for y in [514, 635]:
			c.draw_rect(Rect2(x + 28, y, 338, 1), edge)
			c.draw_rect(Rect2(x + 194, y - 2, 6, 5), edge)
		var sale_ok = sold >= item.sales
		var win_ok = wins >= item.wins
		var gold_ok = gold >= item.gold
		var dust_ok = dust >= item.dust
		c.label(x + 16, 544, 178, "售出 %d / %d" % [sold, item.sales], 19, c.JADE if sale_ok else c.SOFT, 1)
		c.label(x + 200, 544, 178, "胜场 %d / %d" % [wins, item.wins] if item.wins else "无需通关", 19, c.JADE if win_ok else c.SOFT, 1)
		c.label(x + 16, 593, 178, "金币 %d" % item.gold, 20, c.GOLD if gold_ok or done else c.PINK, 1)
		c.label(x + 200, 593, 178, "星砂 %d" % item.dust, 20, c.BONE if dust_ok or done else c.PINK, 1)
		if done:
			c.label(x + 20, 674, 354, "已完成", 24, c.JADE, 1)
		elif not current:
			c.label(x + 20, 674, 354, "完成上一阶后解锁", 20, c.SOFT, 1)
		elif sale_ok and win_ok and gold_ok and dust_ok:
			c.btn(x + 46, 650, 302, 48, "升级", "ask", "upgrade", c.GOLD, 24)
		else:
			var missing = PackedStringArray()
			if not sale_ok:
				missing.append("售出未达标")
			if not win_ok:
				missing.append("胜场未达标")
			if not gold_ok:
				missing.append("金币不足")
			if not dust_ok:
				missing.append("星砂不足")
			c.label(x + 16, 674, 362, " · ".join(missing), 16, c.PINK, 1)

func _poly(c, o: Vector2, a: Array, ink: Color, flip: int = 1) -> void:
	var points = PackedVector2Array()
	for j in range(0, a.size(), 2):
		points.append(o + Vector2(a[j] * flip, a[j + 1]) * 5)
	c.draw_colored_polygon(points, ink)

func _oct(c, o: Vector2, r: int, ink: Color) -> void:
	var b = r - 5
	_poly(c, o, [-b,-r,b,-r,r,-b,r,b,b,r,-b,r,-r,b,-r,-b], ink)

func _medal(c, o: Vector2, i: int, current: bool, t: float) -> void:
	var enamel = [Color("873d28"), Color("2d6b60"), Color("49416e")][i]
	var light = [Color("f6bc74"), Color("a6e4cd"), Color("ded1ff")][i]
	var brass = Color("a97945")
	var cream = Color("ffdf9e")
	var dark = Color("24191e")
	_oct(c, o + Vector2(0, 5), 18, Color("190f10"))
	_oct(c, o, 18, Color("513222"))
	_oct(c, o, 17, brass)
	_oct(c, o + Vector2(0, -5), 16, cream)
	_oct(c, o, 15, dark)
	_oct(c, o, 14, enamel.darkened(0.38))
	_oct(c, o + Vector2(0, -5), 12, enamel)
	for sx in [-1, 1]:
		for sy in [-1, 1]:
			var q = o + Vector2(sx * 65, sy * 65)
			_poly(c, q, [0,-1,1,0,0,1,-1,0], dark)
			c.draw_rect(Rect2(q - Vector2(2, 2), Vector2(4, 4)), cream)
			c.draw_rect(Rect2(o + Vector2(sx * 50 - 2, sy * 55 - 2), Vector2(4, 4)), enamel.lightened(0.3))
	var gem = light
	if current:
		gem = light.lerp(Color.WHITE, 0.27 + 0.23 * sin(t * 2.3))
	for dy in [-75, 75]:
		_poly(c, o + Vector2(0, dy), [0,-2,2,0,0,2,-2,0], dark)
		_poly(c, o + Vector2(0, dy), [0,-1,1,0,0,1,-1,0], gem)
	match i:
		0:
			_poly(c, o, [-13,-6,12,-6,12,-2,6,0,4,3,4,5,8,7,8,10,-8,10,-8,7,-4,5,-4,2,-10,0,-13,-3], dark)
			_poly(c, o, [-12,-5,11,-5,11,-3,5,-1,2,2,2,5,7,8,7,9,-7,9,-7,8,-2,5,-2,1,-9,-1], brass)
			_poly(c, o, [-12,-5,11,-5,8,-3,-9,-3], light)
			_poly(c, o, [-2,1,3,0,1,5,-2,6], cream)
			_poly(c, o, [-5,7,4,7,6,8,-6,8], cream)
		1:
			for side in [-1, 1]:
				_poly(c, o, [3,-2,13,-9,12,-3,10,-1,12,-2,10,3,8,4,9,4,6,8,3,7], dark, side)
				_poly(c, o, [4,-1,12,-7,11,-4,5,1,10,-2,9,1,5,4,8,3,6,6,4,7], light, side)
			_poly(c, o, [0,-10,7,-7,6,4,4,8,0,11,-4,8,-6,4,-7,-7], dark)
			_poly(c, o, [0,-8,6,-6,5,4,0,9,-5,4,-6,-6], cream)
			_poly(c, o, [0,-6,4,-5,3,3,0,7,-3,3,-4,-5], enamel)
			_poly(c, o, [0,-4,2,0,0,4,-2,0], light)
		2:
			for side in [-1, 1]:
				var q = o + Vector2(side * 25, 0)
				_poly(c, q, [-5,-10,5,-10,1,-2,6,-2,-4,11,-2,2,-6,2], dark, side)
				_poly(c, q, [-4,-9,3,-9,-1,-1,4,-1,-2,7,-1,1,-5,1], light, side)
				_poly(c, q, [-3,-8,1,-8,-3,0,-4,0], Color.WHITE, side)
			_poly(c, o, [0,-3,1,0,0,3,-1,0], cream)