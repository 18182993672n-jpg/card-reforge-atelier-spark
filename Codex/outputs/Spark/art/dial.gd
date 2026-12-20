extends RefCounted

const BRASS = Color("#9c713e")
const GOLD = Color("#dbad66")
const GILT = Color("#f3d49a")
const WALNUT = Color("#301e18")
const SHADOW = Color("#110d10")
const CREAM = Color("#ffe9bc")
const MINT = Color("#baffdc")


func life(c, hp: float, max_hp: float, gold: int, dust: int):
	var frame = PackedVector2Array([
		Vector2(27, 37), Vector2(41, 24), Vector2(368, 24), Vector2(386, 39),
		Vector2(386, 104), Vector2(371, 121), Vector2(46, 121), Vector2(27, 106)
	])
	c.draw_colored_polygon(frame, SHADOW)
	frame.append(frame[0])
	c.draw_polyline(frame, BRASS, 2.0, true)
	c.draw_colored_polygon(PackedVector2Array([
		Vector2(32, 39), Vector2(44, 29), Vector2(366, 29), Vector2(381, 41),
		Vector2(381, 102), Vector2(368, 116), Vector2(48, 116), Vector2(32, 103)
	]), WALNUT)
	c.draw_line(Vector2(96, 30), Vector2(364, 30), GOLD)
	c.draw_line(Vector2(101, 77), Vector2(376, 77), Color("#67452e"))
	c.draw_line(Vector2(103, 112), Vector2(364, 112), Color("#503225"))
	c.draw_line(Vector2(106, 117), Vector2(364, 117), BRASS)
	for x in [101, 370]:
		c.disc(Vector2(x, 108), 2.4, SHADOW)
		c.disc(Vector2(x - 0.5, 107.5), 1.2, GOLD)

	var shield = PackedVector2Array([
		Vector2(31, 34), Vector2(45, 35), Vector2(66, 21), Vector2(87, 35),
		Vector2(101, 34), Vector2(98, 74), Vector2(89, 94), Vector2(66, 114),
		Vector2(43, 94), Vector2(34, 74)
	])
	c.draw_colored_polygon(shield, BRASS)
	shield.append(shield[0])
	c.draw_polyline(shield, SHADOW, 2.0, true)
	c.draw_polyline(PackedVector2Array([
		Vector2(35, 38), Vector2(46, 39), Vector2(66, 25), Vector2(86, 39), Vector2(97, 38)
	]), GILT, 2.0, true)
	c.draw_colored_polygon(PackedVector2Array([
		Vector2(38, 42), Vector2(48, 43), Vector2(66, 31), Vector2(84, 43),
		Vector2(94, 42), Vector2(91, 72), Vector2(83, 89), Vector2(66, 105),
		Vector2(49, 89), Vector2(41, 72)
	]), Color("#251719"))
	for side in [-1, 1]:
		c.draw_polyline(PackedVector2Array([
			Vector2(66 + side * 23, 48), Vector2(66 + side * 22, 74),
			Vector2(66 + side * 15, 88), Vector2(66 + side * 5, 96)
		]), GOLD, 1.0, true)
		c.disc(Vector2(66 + side * 23, 47), 1.7, GILT)
	c.disc(Vector2(66, 39), 2.0, GOLD)
	c.draw_colored_polygon(PackedVector2Array([
		Vector2(66, 56), Vector2(59, 49), Vector2(50, 51), Vector2(45, 59),
		Vector2(48, 70), Vector2(66, 89), Vector2(84, 70), Vector2(87, 59),
		Vector2(82, 51), Vector2(73, 49)
	]), Color("#a8203e"))
	c.draw_colored_polygon(PackedVector2Array([
		Vector2(45, 59), Vector2(50, 51), Vector2(59, 49),
		Vector2(66, 56), Vector2(60, 65), Vector2(48, 70)
	]), Color("#f57479"))
	c.draw_colored_polygon(PackedVector2Array([
		Vector2(66, 56), Vector2(73, 49), Vector2(82, 51), Vector2(87, 59),
		Vector2(84, 70), Vector2(72, 65)
	]), Color("#d54056"))
	c.draw_colored_polygon(PackedVector2Array([
		Vector2(60, 65), Vector2(66, 56), Vector2(72, 65), Vector2(66, 89)
	]), Color("#ed5060"))
	c.draw_colored_polygon(PackedVector2Array([
		Vector2(66, 89), Vector2(72, 65), Vector2(84, 70)
	]), Color("#79142f"))
	c.draw_line(Vector2(51, 54), Vector2(58, 52), Color("#ffd4ba"), 1.5, true)
	c.disc(Vector2(66, 97), 1.5, GOLD)

	c.draw_rect(Rect2(105, 37, 272, 35), SHADOW)
	c.draw_rect(Rect2(107, 39, 268, 31), BRASS)
	c.draw_line(Vector2(108, 39), Vector2(374, 39), GILT)
	c.draw_rect(Rect2(110, 42, 262, 25), Color("#190b13"))
	c.draw_rect(Rect2(113, 44, 256, 21), Color("#460f21"))
	var fill = 256.0 * (clampf(hp / max_hp, 0.0, 1.0) if max_hp > 0.0 else 0.0)
	if fill > 0.0:
		c.draw_rect(Rect2(113, 44, fill, 21), Color("#8b1734"))
		c.draw_rect(Rect2(113, 45, fill, 11), Color("#bc2b48"))
		c.draw_rect(Rect2(113, 46, fill, 4), Color("#df5264"))
		c.draw_rect(Rect2(113, 63, fill, 1), Color("#600e28"))
		var rim = minf(fill, 2.0)
		c.draw_rect(Rect2(113 + fill - rim, 46, rim, 16), Color("#ffb399"))
	for segment in range(1, 8):
		var offset = segment * 32
		var x = 113 + offset
		c.draw_rect(Rect2(x, 44, 1, 21), Color(0.13, 0.025, 0.07, 0.46))
		var shine = clampf(fill - offset - 1.0, 0.0, 9.0)
		if shine > 0.0:
			c.draw_rect(Rect2(x + 1, 46, shine, 2), Color("#f98684"))
	var health = "%d/%d" % [maxi(0,ceili(hp)), int(max_hp)]
	var health_size = mini(18, floori(330.0 / health.length()))
	c.label(113, 56, 256, health, health_size, SHADOW, 1)
	c.label(113, 54, 256, health, health_size, Color.WHITE, 1)

	var coin = Vector2(127, 94)
	c.disc(coin + Vector2(0, 1), 12, SHADOW)
	c.disc(coin, 11, BRASS)
	c.disc(coin - Vector2(0, 1), 9, GOLD)
	c.disc(coin, 6.5, Color("#78502d"))
	c.draw_arc(coin, 8, PI, TAU, 12, GILT, 1.0, true)
	c.draw_colored_polygon(PackedVector2Array([
		Vector2(127, 88), Vector2(131, 94), Vector2(127, 99), Vector2(123, 94)
	]), GILT)
	c.draw_line(Vector2(127, 90), Vector2(127, 97), BRASS)
	c.draw_line(Vector2(237, 83), Vector2(237, 105), Color("#67452e"))
	c.draw_colored_polygon(PackedVector2Array([
		Vector2(258, 81), Vector2(262, 90), Vector2(270, 94), Vector2(262, 98),
		Vector2(258, 107), Vector2(254, 98), Vector2(246, 94), Vector2(254, 90)
	]), Color("#846cba"))
	c.draw_colored_polygon(PackedVector2Array([
		Vector2(258, 81), Vector2(258, 94), Vector2(246, 94), Vector2(254, 90)
	]), Color("#e8d2ff"))
	c.draw_colored_polygon(PackedVector2Array([
		Vector2(258, 94), Vector2(270, 94), Vector2(262, 98), Vector2(258, 107)
	]), Color("#ac8de5"))
	c.disc(Vector2(258, 94), 1.5, Color("#fff2ff"))
	var gold_text = str(gold)
	var dust_text = str(dust)
	c.label(146, 94, 83, gold_text, mini(18, floori(115.0 / gold_text.length())), CREAM)
	c.label(278, 94, 88, dust_text, mini(18, floori(120.0 / dust_text.length())), Color("#e9d5ff"))


func _antlers(c):
	var antlers = [
		[Vector2(774, 52), Vector2(751, 56), Vector2(725, 53), Vector2(700, 47),
			Vector2(672, 40), Vector2(649, 32), Vector2(634, 22)],
		[Vector2(730, 53), Vector2(711, 41), Vector2(703, 30), Vector2(701, 22)],
		[Vector2(708, 49), Vector2(689, 38), Vector2(679, 26), Vector2(669, 22)],
		[Vector2(687, 44), Vector2(669, 45), Vector2(654, 41), Vector2(646, 36)],
		[Vector2(670, 39), Vector2(658, 28), Vector2(656, 22)],
		[Vector2(752, 56), Vector2(735, 60), Vector2(713, 60), Vector2(694, 55)],
		[Vector2(723, 46), Vector2(720, 35), Vector2(724, 28), Vector2(731, 27),
			Vector2(735, 32), Vector2(731, 36)]
	]
	for side in [-1, 1]:
		for index in range(antlers.size()):
			var points = PackedVector2Array()
			for point in antlers[index]:
				points.append(Vector2(900 + side * ((900 - point.x)*0.87), point.y))
			c.draw_polyline(points, Color("#50321f"), 4.0 if index == 0 else 2.5, true)
			c.draw_polyline(points, GOLD if index < 4 else BRASS, 1.5 if index == 0 else 1.0, true)
		for position in [Vector2(634, 22), Vector2(669, 22), Vector2(701, 22), Vector2(735, 32)]:
			c.disc(Vector2(900 + side * ((900 - position.x)*0.87), position.y), 1.4, GILT)

# The silhouette doubles as a chapter marker, even with colour turned down.
func _crest(c,chapter:int,rage:bool):
	if chapter==0:
		_antlers(c)
		return
	var fire=Color("ff9258") if rage else Color("c5afff")
	for side in [-1,1]:
		var base=Vector2(900+side*127,49)
		var v=Vector2(side,1)
		var anchor=base+Vector2(88*side,-13)
		c.draw_line(base,anchor,SHADOW,7)
		c.draw_line(base,anchor,BRASS,4)
		if chapter==1:
			# Faceted shards and the burning core of the furnace.
			for i in 4:
				var root=base+Vector2(12+18*i,2-i)*v
				var peak=root+Vector2(10+4*i,-17-6*i)*v
				var edge=root+Vector2(15,-7)*v
				var left=root+Vector2(2,-11)*v
				c.draw_colored_polygon(PackedVector2Array([root,left,peak,edge]),Color("493046"))
				c.draw_colored_polygon(PackedVector2Array([root,left,peak]),fire)
				c.draw_polyline(PackedVector2Array([left,peak,edge]),GILT,1.5,true)
			for i in 3:
				var q=base+Vector2(18+i*24,6-i)*v
				c.draw_line(q,q+Vector2(15,-2)*v,BRASS,3)
			c.disc(anchor,12,SHADOW)
			c.disc(anchor,10,BRASS)
			c.disc(anchor,8,Color("681d26"))
			c.star(anchor,8,Color("fff1a7") if rage else Color("ff9854"))
		else:
			# Crescent, descending feather vanes and the eclipse's orbit.
			c.disc(anchor,17,SHADOW)
			c.disc(anchor,15,fire if rage else GILT)
			c.disc(anchor+Vector2(6,-4)*v,13,Color("241c39"))
			c.star(anchor+Vector2(5,-4)*v,7,GILT)
			for i in 3:
				var q=base+Vector2(3+i*16,-2-i*2)*v
				var tip=q+Vector2(34,-25+5*i)*v
				var knee=q+Vector2(18,-6)*v
				c.draw_colored_polygon(PackedVector2Array([q,q-Vector2(0,8),tip,knee]),Color("634579"))
				c.draw_polyline(PackedVector2Array([q-Vector2(0,8),tip,knee]),fire,1.6,true)
				c.draw_line(q+Vector2(3,6)*v,q+Vector2(25,3)*v,GOLD,2)
			c.star(anchor+Vector2(18,-21)*v,4,GILT)

func boss(c, hp:float, max_hp:float, enraged:bool, a):
	_crest(c,a.chapter,enraged)
	for side in [-1,1]:
		var tip = 900 + side * 254
		c.draw_colored_polygon(PackedVector2Array([
			Vector2(tip - 18, 74), Vector2(tip, 67), Vector2(tip + 18, 74), Vector2(tip, 81)
		]), BRASS)
		c.draw_colored_polygon(PackedVector2Array([
			Vector2(tip - 8, 74), Vector2(tip, 70), Vector2(tip + 8, 74), Vector2(tip, 77)
		]), GILT)

	c.draw_colored_polygon(PackedVector2Array([
		Vector2(768, 40), Vector2(783, 23), Vector2(1017, 23), Vector2(1032, 40),
		Vector2(1017, 57), Vector2(783, 57)
	]), BRASS)
	c.draw_colored_polygon(PackedVector2Array([
		Vector2(773, 40), Vector2(785, 26), Vector2(1015, 26), Vector2(1027, 40),
		Vector2(1015, 54), Vector2(785, 54)
	]), Color("#d6ad77"))
	c.draw_rect(Rect2(787, 28, 226, 7), Color("#e9c88f"))
	c.draw_line(Vector2(791, 51), Vector2(1009, 51), Color("#b28251"))
	for x in [784, 1016]:
		c.disc(Vector2(x, 40), 3, Color("#861f36") if enraged else Color("#76512f"))
		c.disc(Vector2(x - 0.6, 39.4), 1.1, GILT)

	var title=a.act.boss+(" · "+a.act.rage if enraged else "")
	var text=Color("6d1921") if enraged else Color("2e1b1b")
	var width=c.font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x
	c.draw_string(c.font,Vector2(roundf(900-width/2),48),title,HORIZONTAL_ALIGNMENT_LEFT,-1,22,text)

	c.draw_rect(Rect2(659, 65, 482, 18), SHADOW)
	c.draw_rect(Rect2(662, 67, 476, 14), BRASS)
	c.draw_line(Vector2(665, 67), Vector2(1135, 67), GOLD)
	c.draw_rect(Rect2(667, 69, 466, 10), Color("#3c0d1c"))
	var fill = 466.0 * (clampf(hp / max_hp, 0.0, 1.0) if max_hp > 0.0 else 0.0)
	if a.boss_tail*466>fill+0.5:
		c.draw_rect(Rect2(667+fill,69,466*a.boss_tail-fill,10),Color("ffbe65"))
	if fill > 0.0:
		c.draw_rect(Rect2(667, 64, fill, 20), Color(0.91, 0.12, 0.25, 0.12))
		c.draw_rect(Rect2(667, 69, fill, 10), Color("#de3553") if enraged else Color("#b62140"))
		c.draw_rect(Rect2(667, 70, fill, 3), Color("#ff818c") if enraged else Color("#ef596b"))
		c.draw_rect(Rect2(667, 77, fill, 2), Color("#791029"))
		var rim = minf(fill, 2.0)
		c.draw_rect(Rect2(667 + fill - rim, 70, rim, 7), Color("#ffd3b6"))
	for division in range(1, 10):
		var x = 667 + division * 46.6
		c.draw_rect(Rect2(x, 69, 1, 10), Color(0.16, 0.03, 0.07, 0.48))
	c.draw_colored_polygon(PackedVector2Array([
		Vector2(891, 83), Vector2(900, 88), Vector2(909, 83), Vector2(900, 92)
	]), GOLD)


func stick(c, origin: Vector2, axis: Vector2):
	c.disc(origin, 84, Color(0.075, 0.048, 0.043, 0.43))
	c.disc(origin, 72, Color(0.08, 0.07, 0.063, 0.24))
	c.draw_arc(origin, 82, 0.0, TAU, 64, Color(0.77, 0.59, 0.37, 0.52), 2.0, true)
	c.draw_arc(origin, 74, 0.0, TAU, 64, Color(0.61, 0.46, 0.29, 0.28), 1.0, true)
	c.draw_arc(origin, 79, PI + 0.25, TAU - 0.45, 28, Color(0.98, 0.8, 0.52, 0.26), 1.0, true)
	for direction in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
		c.draw_line(origin + direction * 69, origin + direction * 80, Color(0.95, 0.74, 0.45, 0.70), 2.0, true)
		c.draw_line(origin + direction * 65, origin + direction * 67, Color(0.95, 0.74, 0.45, 0.38), 1.0, true)
	c.disc(origin, 4, Color(0.86, 0.67, 0.42, 0.32))
	var thumb = origin + axis.limit_length() * 52.0
	c.disc(thumb + Vector2(0, 2), 29, Color(0.05, 0.035, 0.03, 0.59))
	c.disc(thumb, 27, Color(0.73, 0.54, 0.33, 0.65))
	c.disc(thumb, 24, Color(0.22, 0.15, 0.12, 0.83))
	c.disc(thumb - Vector2(0, 2), 20, Color(0.38, 0.28, 0.21, 0.55))
	c.draw_arc(thumb, 24, PI + 0.16, TAU - 0.16, 22, Color(1.0, 0.82, 0.55, 0.66), 1.0, true)
	c.draw_colored_polygon(PackedVector2Array([
		thumb + Vector2(0, -9), thumb + Vector2(9, 0),
		thumb + Vector2(0, 9), thumb + Vector2(-9, 0)
	]), Color(0.83, 0.66, 0.43, 0.48))
	c.disc(thumb, 3, Color(0.98, 0.83, 0.59, 0.65))


func dash(c, charge: float, period: float):
	var center = Vector2(1630, 658)
	c.disc(center, 78, SHADOW)
	c.disc(center, 75, BRASS)
	c.disc(center, 71, Color("#4b3021"))
	c.disc(center, 66, GOLD)
	c.disc(center, 63, SHADOW)
	c.disc(center, 60, Color("#13332c"))
	c.disc(center - Vector2(0, 4), 54, Color("#1c4439"))
	c.draw_arc(center, 74, PI + 0.13, TAU - 0.15, 34, GILT, 1.5, true)
	c.draw_arc(center, 69, 0.13, PI - 0.13, 34, Color("#c58d50"), 1.0, true)
	for index in range(24):
		var direction = Vector2.from_angle(index * TAU / 24.0)
		var major = index % 6 == 0
		c.draw_line(center + direction * 67, center + direction * (73 if major else 70),
			GILT if major else BRASS, 2.0 if major else 1.0, true)

	var cooling = charge > 0.0
	var fraction = clampf(charge / period, 0.0, 1.0) if period > 0.0 else 0.0
	var start = -PI * 0.5
	var sweep = TAU * fraction
	var shade = Color(0.025, 0.065, 0.06, 0.63)
	if fraction >= 1.0:
		c.disc(center, 58, shade)
	elif fraction > 0.001:
		var wedge = PackedVector2Array([center])
		var steps = maxi(2, ceili(48 * fraction))
		for index in range(steps + 1):
			wedge.append(center + Vector2.from_angle(start + sweep * index / steps) * 58)
		c.draw_colored_polygon(wedge, shade)
	c.draw_arc(center, 61, 0.0, TAU, 64, Color("#446954"), 1.5, true)
	if fraction > 0.001:
		var marker = center + Vector2.from_angle(start + sweep) * 61
		c.draw_arc(center, 61, start, start + sweep, maxi(3, ceili(64 * fraction)), Color("#8cdfb7"), 2.5, true)
		c.disc(marker, 2.6, MINT)
	elif not cooling:
		c.draw_arc(center, 61, 0.0, TAU, 64, Color("#85cbaa"), 1.5, true)

	var spine = PackedVector2Array([
		Vector2(1609, 653), Vector2(1624, 636), Vector2(1645, 623), Vector2(1666, 613)
	])
	c.draw_polyline(spine, Color(0.39, 1.0, 0.72, 0.14 if cooling else 0.27), 11.0, true)
	c.draw_colored_polygon(PackedVector2Array([
		Vector2(1607, 655), Vector2(1625, 645), Vector2(1639, 642), Vector2(1651, 637),
		Vector2(1643, 646), Vector2(1634, 650), Vector2(1623, 652), Vector2(1614, 656)
	]), Color("#59b989"))
	c.draw_colored_polygon(PackedVector2Array([
		Vector2(1610, 654), Vector2(1623, 639), Vector2(1636, 634), Vector2(1648, 630),
		Vector2(1662, 622), Vector2(1655, 632), Vector2(1645, 638), Vector2(1632, 642),
		Vector2(1621, 649)
	]), Color("#89e2b2"))
	c.draw_colored_polygon(PackedVector2Array([
		Vector2(1608, 654), Vector2(1620, 636), Vector2(1636, 624), Vector2(1653, 615),
		Vector2(1671, 610), Vector2(1662, 619), Vector2(1649, 626), Vector2(1634, 633),
		Vector2(1622, 644), Vector2(1615, 653)
	]), MINT)
	c.draw_polyline(PackedVector2Array([
		Vector2(1618, 640), Vector2(1637, 626), Vector2(1654, 618), Vector2(1667, 613)
	]), Color("#edfff0"), 1.5, true)
	c.draw_colored_polygon(PackedVector2Array([
		Vector2(1587, 655), Vector2(1599, 648), Vector2(1611, 642), Vector2(1600, 651)
	]), Color("#83dcb1"))
	c.draw_colored_polygon(PackedVector2Array([
		Vector2(1589, 666), Vector2(1601, 659), Vector2(1608, 658), Vector2(1600, 662)
	]), MINT)

	if cooling:
		c.label(1591, 675, 78, "%.1f" % charge, 19, MINT, 1)
	else:
		c.draw_line(Vector2(1619, 675), Vector2(1641, 675), Color("#58816a"), 1.0, true)
		c.disc(Vector2(1630, 675), 2.2, MINT)
	for x in [1600, 1660]:
		c.draw_line(Vector2(x - 4, 697), Vector2(x + 4, 697), BRASS, 1.0, true)
		c.disc(Vector2(x, 697), 1.5, GILT)
	c.label(1595, 699, 70, "闪避", 20, SHADOW, 1)
	c.label(1595, 697, 70, "闪避", 20, CREAM, 1)