extends RefCounted

const INK = Color("#130f20")
const DEEP = Color("#282039")
const SHADE = Color("#40334e")
const SLATE = Color("#5b4c67")
const EDGE = Color("#93809a")
const SILVER = Color("#c4a9bb")
const GOLD = Color("#a16a51")
const WINE = Color("#422355")
const IRIS = Color("#753da0")
const QUARTZ = Color("#a65bd9")
const LILAC = Color("#d598f3")
const PINK = Color("#ff70db")
const FIRE = Color("#ff702a")
const HOT = Color("#ffdd80")

func poly(c, color:Color, coords:Array, origin:Vector2 = Vector2.ZERO, stretch:Vector2 = Vector2.ONE, lean:float = 0.0) -> void:
	var points = PackedVector2Array()
	for i in range(0, coords.size(), 2):
		var x = coords[i] * stretch.x - coords[i + 1] * lean
		points.append(origin + Vector2(x, coords[i + 1] * stretch.y).round())
	c.draw_colored_polygon(points, color)

func stroke(c, color:Color, coords:Array, width:float = 1.0) -> void:
	for i in range(0, coords.size() - 2, 2):
		c.draw_line(Vector2(coords[i], coords[i + 1]), Vector2(coords[i + 2], coords[i + 3]), color, width)

func pixel(c, color:Color, x:float, y:float, w:float = 1, h:float = 1) -> void:
	c.draw_rect(Rect2(x, y, w, h), color)

func spire(c, x:float, y:float, width:float, height:float, lean:float, glow:Color) -> void:
	var o = Vector2(x, y)
	var s = Vector2(width, height)
	poly(c, INK, [-10,0,-12,-15,-7,-32,1,-40,8,-35,12,-15,9,-2,2,4], o,s,lean)
	poly(c, IRIS, [-8,-1,-10,-15,-5,-31,1,-37,6,-33,10,-15,7,-3,2,2], o,s,lean)
	poly(c, QUARTZ, [-10,-15,-5,-31,1,-37,0,-21,-4,-5,-8,-1], o,s,lean)
	poly(c, WINE, [0,-21,6,-33,10,-15,7,-3,2,2,-4,-5], o,s,lean)
	poly(c, glow, [-5,-31,1,-37,0,-26,-4,-22,-2,-30], o,s,lean)
	poly(c, IRIS, [3,-17,8,-22,9,-17,1,-9], o,s,lean)

func boot(c, side:float) -> void:
	var o = Vector2(side * 14, 0)
	var s = Vector2(side, 1)
	poly(c, INK, [-11,-20,5,-23,11,-16,13,-6,10,0,-9,0,-13,-5], o,s)
	poly(c, SLATE, [-9,-18,5,-20,9,-15,11,-7,7,-3,-9,-3,-11,-6], o,s)
	poly(c, SHADE, [-9,-9,0,-12,9,-10,11,-7,7,-3,-9,-3], o,s)
	poly(c, EDGE, [-10,-9,-5,-14,5,-14,8,-12,-4,-11,-7,-8], o,s)
	poly(c, GOLD, [-8,-6,8,-6,7,-4,-8,-4], o,s)
	pixel(c, DEEP, o.x - 2, -8, 4, 4)

func shoulder(c, side:float) -> void:
	var o = Vector2(side * 24, -59)
	var s = Vector2(side, 1)
	poly(c, INK, [-13,-2,-8,-9,4,-12,13,-8,17,0,14,10,7,15,-6,12,-12,6], o,s)
	poly(c, SHADE, [-11,-1,-7,-7,4,-10,11,-6,15,0,12,8,6,12,-5,10,-10,5], o,s)
	poly(c, SLATE, [-11,-1,-7,-7,4,-10,11,-6,13,-2,7,5,-5,7,-10,4], o,s)
	poly(c, EDGE, [-10,-2,-6,-7,4,-10,11,-6,5,-7,-4,-5], o,s)
	poly(c, DEEP, [-6,-2,1,-6,7,-4,9,0,5,5,-3,5,-6,2], o,s)
	poly(c, GOLD, [-4,-1,1,-4,6,-3,7,0,4,3,1,3,4,-1,1,-2,-2,0,-2,3,-4,2], o,s)
	poly(c, EDGE, [5,8,11,4,10,8,6,10,1,10], o,s)
	pixel(c, SILVER, o.x + side * 9 - 1, o.y - 5, 2, 1)

func fist(c, o:Vector2, side:float, charge:float, rage:bool) -> void:
	var s = Vector2(side, 1)
	var flash = LILAC.lerp(PINK, charge)
	if rage:
		flash = HOT.lerp(PINK, 0.36)
	poly(c, INK, [-15,-5,-12,-9,-11,-14,-7,-15,-4,-12,-1,-16,4,-16,7,-12,11,-14,14,-11,15,-5,15,5,11,12,4,15,-7,14,-13,9,-15,4], o,s)
	poly(c, SHADE, [-13,-4,-9,-8,-4,-7,1,-10,6,-7,11,-9,13,-5,13,5,10,10,3,13,-6,12,-11,8,-13,3], o,s)
	poly(c, SLATE, [-13,-4,-9,-8,-4,-7,1,-10,6,-7,11,-9,13,-5,10,0,4,2,-5,1,-11,4], o,s)
	poly(c, DEEP, [-11,5,-6,2,-2,5,4,4,9,1,13,1,13,5,10,10,3,13,-6,12], o,s)
	poly(c, IRIS, [-12,-6,-10,-12,-7,-13,-4,-9,-5,-5,-9,-3], o,s)
	poly(c, QUARTZ, [-5,-6,-3,-11,0,-14,4,-14,7,-8,4,-3,-1,-2], o,s)
	poly(c, IRIS, [6,-6,8,-10,11,-12,13,-10,13,-5,10,-2], o,s)
	poly(c, flash, [-10,-11,-7,-13,-7,-8,-10,-6], o,s)
	poly(c, flash, [-3,-10,0,-14,4,-14,2,-9,-2,-6], o,s)
	poly(c, flash, [8,-9,11,-12,12,-10,10,-6], o,s)
	poly(c, EDGE, [-12,3,-7,1,-4,2,-9,5,-12,5], o,s)
	poly(c, SLATE, [-6,8,0,6,3,7,9,5,8,9,3,11,-4,11], o,s)
	pixel(c, GOLD, o.x - 2, o.y + 9, 3)
	if rage:
		poly(c, FIRE, [-11,4,-6,3,-3,6,2,6,4,10,1,8,-4,8,-7,5], o,s)
	elif charge > 0.25:
		pixel(c, flash, o.x - 11, o.y - 19, 1, 2)
		pixel(c, PINK, o.x + 7, o.y - 17)

func draw(c,t:float,warn:float,rage:bool,rear=false) -> void:
	var lift = smoothstep(0.0, 1.0, clampf(warn, 0.0, 1.0))
	var pulse = 0.5 + 0.5 * sin(t * (8.0 if rage else 3.0))
	var quartz_light = LILAC.lerp(PINK, lift * 0.7)
	spire(c, 18,-53,0.84,0.88,0.49,quartz_light)
	spire(c,-22,-56,0.77,0.87,-0.46,quartz_light)
	spire(c, 5,-58,1.10,1.0,0.13,quartz_light)
	spire(c,-11,-58,0.69,0.78,-0.29,quartz_light)

	boot(c, -1)
	boot(c, 1)
	poly(c, INK, [-19,-60,-10,-66,10,-66,19,-60,24,-47,26,-26,21,-16,12,-9,-12,-9,-21,-16,-26,-26,-24,-47])
	poly(c, SHADE, [-18,-57,-9,-63,9,-63,18,-57,22,-46,24,-27,19,-18,11,-12,-11,-12,-19,-18,-24,-27,-22,-46])
	poly(c, SLATE, [-22,-43,-14,-48,-9,-42,-12,-32,-22,-28,-24,-30])
	poly(c, SLATE, [22,-43,14,-48,9,-42,12,-32,22,-28,24,-30])
	poly(c, DEEP, [-22,-26,-12,-29,0,-24,12,-29,22,-26,17,-17,10,-12,-10,-12,-17,-17])
	stroke(c, EDGE, [-22,-26,-15,-23,-10,-19,-4,-18])
	stroke(c, EDGE, [22,-26,15,-23,10,-19,4,-18])
	poly(c, SLATE, [-10,-18,0,-21,10,-18,7,-12,0,-10,-7,-12])
	stroke(c, GOLD, [-8,-17,0,-19,8,-17], 2)
	pixel(c, INK,-3,-16,6,4)
	pixel(c, GOLD,-1,-16,2,3)
	shoulder(c, -1)
	shoulder(c, 1)

	poly(c, INK, [-15,-58,-11,-65,0,-70,11,-65,15,-58,12,-47,7,-43,-7,-43,-12,-47])
	poly(c, SLATE, [-12,-58,-9,-63,0,-67,9,-63,12,-58,9,-49,5,-46,-5,-46,-9,-49])
	poly(c, EDGE, [-11,-59,-8,-63,0,-67,8,-63,10,-61,0,-64,-7,-61])
	poly(c, SHADE, [-10,-54,0,-51,10,-54,8,-49,4,-46,-4,-46,-8,-49])
	poly(c, INK, [-10,-58,-6,-60,6,-60,10,-58,7,-54,-7,-54])
	pixel(c,FIRE,-7,-58,14,2)
	pixel(c,HOT.lerp(FIRE,0.22 * pulse),-4,-58,8)
	pixel(c,GOLD,-3,-49,6)
	pixel(c,DEEP,-1,-48,2,2)

	poly(c, INK, [-15,-39,-10,-45,10,-45,15,-39,14,-29,7,-22,-7,-22,-14,-29])
	poly(c, GOLD, [-13,-38,-9,-43,9,-43,13,-38,12,-30,6,-24,-6,-24,-12,-30])
	poly(c, DEEP, [-10,-38,-7,-41,7,-41,10,-38,9,-31,5,-27,-5,-27,-9,-31])
	poly(c, Color("#a8372e"), [-8,-37,-5,-39,5,-39,8,-37,7,-31,4,-28,-4,-28,-7,-31])
	poly(c, FIRE.lerp(HOT,pulse * 0.38), [-6,-36,-3,-38,3,-38,6,-36,5,-31,2,-29,-2,-29,-5,-31])
	pixel(c,HOT,-3,-36,6,3)
	pixel(c,HOT,-1,-33,2,3)
	pixel(c,SILVER,-11,-39,2,2)
	pixel(c,SILVER,9,-39,2,2)

	if rage:
		stroke(c, INK, [-23,-35,-20,-36,-17,-32,-12,-33], 4)
		stroke(c, INK, [12,-36,17,-38,20,-34,24,-33], 4)
		stroke(c, INK, [6,-24,12,-22,10,-17,17,-14], 3)
		stroke(c, FIRE, [-23,-35,-20,-36,-17,-32,-12,-33], 2)
		stroke(c, FIRE, [-17,-32,-18,-28,-15,-25])
		stroke(c, FIRE, [12,-36,17,-38,20,-34,24,-33], 2)
		stroke(c, FIRE, [6,-24,12,-22,10,-17,17,-14], 2)
		pixel(c,HOT,-17,-33,2,2)
		pixel(c,HOT,16,-38,2)
		pixel(c,HOT,10,-18,2)
		for i in range(12):
			var age = fposmod(t * (1.25 + (i % 3) * 0.19) + i * 0.381, 1.0)
			var side = -1.0 if i % 2 == 0 else 1.0
			var x = roundf(side * (8 + (i % 5) * 3 + age * 18))
			var y = roundf(-27 - (i % 4) * 5 - age * (20 + (i % 3) * 7))
			var ember = HOT.lerp(FIRE, age)
			ember.a = 1.0 - age * age
			pixel(c,ember,x,y,1 + i % 2,2 if age < 0.5 else 1)

	if rear:
		poly(c,INK,[-13,-59,0,-67,13,-59,17,-33,0,-19,-17,-33])
		poly(c,SLATE,[-11,-58,0,-64,11,-58,14,-34,0,-22,-14,-34])
		for j in 3:
			poly(c,DEEP,[-12,-53,0,-48,12,-53,11,-47,0,-42,-11,-47],Vector2(0,j*8))
			pixel(c,quartz_light,-2,-47+j*8,4,2)
	for side in [-1.0, 1.0]:
		var x = roundf(side * lerpf(44.0, 38.0, lift))
		var bob = sin(t * 2.8 + side * 0.8) * (1.0 - lift) * 2.0
		var y = roundf(lerpf(-34.0, -78.0, lift) + bob)
		var o = Vector2(x, y)
		var s = Vector2(side, 1)
		poly(c, INK, [-8,17,-5,16,-2,19,-5,23,-8,21], o,s)
		poly(c, SLATE, [-7,18,-5,17,-4,19,-6,21], o,s)
		pixel(c,quartz_light,x + side * 3,y + 18,2)
		fist(c, o, side, lift * (0.76 + 0.24 * pulse), rage)