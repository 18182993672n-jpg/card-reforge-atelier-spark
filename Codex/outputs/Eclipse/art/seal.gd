extends RefCounted

const BRASS = "a57042"
const GOLD = "ffdb94"
const INK = "100e1e"
const ENAMEL = ["ffd178", "78f4e7", "dda4ff"]

func draw(c, choices: Array, t: float) -> void:
	rect(c, 0, 0, 1800, 810, "080817dc")
	for side in [-1, 1]:
		var x = 900 + side * 293
		c.draw_line(Vector2(x - 142, 99), Vector2(x + 142, 99), Color(BRASS), 2)
		c.draw_line(Vector2(x - 112, 105), Vector2(x + 112, 105), Color("513650"), 2)
		diamond(c, Vector2(x, 99), 10, 6, GOLD)
		diamond(c, Vector2(x + side * 131, 99), 5, 4, BRASS)
	c.label(540, 98, 720, "星印祭坛", 52, Color(GOLD), 1)
	for i in range(3):
		var x = 255 + 440 * i
		var y = 170
		var accent = ENAMEL[i]
		var origin = Vector2(x + 205, y + 154)
		plate(c, Vector2(x, y + 9), 410, 470, 22, "070611b8")
		plate(c, Vector2(x, y), 410, 470, 22, BRASS)
		plate(c, Vector2(x + 3, y + 3), 404, 464, 20, INK)
		plate(c, Vector2(x + 9, y + 9), 392, 452, 16, "694455")
		plate(c, Vector2(x + 11, y + 11), 388, 448, 15, "1d172b")
		for dx in [25, 385]:
			for dy in [25, 445]:
				diamond(c, Vector2(x + dx, y + dy), 8, 8, BRASS)
				rect(c, x + dx - 2, y + dy - 3, 3, 3, GOLD)
		for radius in [119, 111, 97]:
			c.draw_arc(origin, radius, 0, TAU, 64, Color(accent, 0.16), 2)
		for j in range(24):
			var axis = Vector2.from_angle(TAU * j / 24.0)
			var length_px = 5 if j % 3 == 0 else 2
			c.draw_line(origin + axis * 114, origin + axis * (114 + length_px), Color(accent, 0.5), 2)
		for j in range(11):
			var angle = j * 2.39996 + i * 0.37
			var point = (origin + Vector2.from_angle(angle) * (91 + (j * 31) % 53)).round()
			var light = sin(t * 3.4 + j * 1.7)
			var ray = 2 + int(maxf(light, 0.0) * 6)
			diamond(c, point, ray, ray + 2, accent if light > 0.2 else "614662")
			if light > 0.76:
				rect(c, point.x - 1, point.y - 1, 2, 2, "fff6df")
		match i:
			0: winged_card(c, origin)
			1: shield(c, origin)
			2:
				boot(c, origin + Vector2(-39, -20), "794cc7", "ba82f9")
				boot(c, origin + Vector2(33, 24), "ab66e3", "e4b0ff")
		rect(c, x + 42, y + 275, 326, 2, "654655")
		diamond(c, Vector2(x + 205, y + 276), 13, 5, accent)
		var choice: Dictionary = choices[i]
		c.label(x + 20, y + 313, 370, str(choice["name"]), 36, Color(GOLD), 1)
		c.label(x + 20, y + 355, 370, str(choice["desc"]), 23, Color("f1dbce"), 1)
		c.label(x + 20, y + 389, 370, str(choice["tip"]), 20, Color(accent), 1)
		plate(c, Vector2(x + 181, y + 414), 48, 34, 6, BRASS)
		plate(c, Vector2(x + 183, y + 416), 44, 30, 5, INK)
		c.label(x + 181, y + 431, 48, str(i + 1), 21, Color(GOLD), 1)
		c.hit(x, y, 410, 470, "seal", i)
	for x in [657, 1143]:
		diamond(c, Vector2(x, 705), 24, 2, BRASS)
		diamond(c, Vector2(x, 705), 6, 6, GOLD)
	c.label(670, 705, 460, "三选一 · 仅本次远征生效", 24, Color("e7c9b5"), 1)

func hotkey(event: InputEvent) -> int:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode >= KEY_1 and event.keycode <= KEY_3:
			return event.keycode - KEY_1
		if event.keycode >= KEY_KP_1 and event.keycode <= KEY_KP_3:
			return event.keycode - KEY_KP_1
	return -1

func winged_card(c, o: Vector2) -> void:
	for side in [-1, 1]:
		poly(c,o,BRASS,[25,-12,56,-40,112,-59,101,-27,82,-13,97,-15,77,13,62,18,70,20,48,43,26,43],side)
		poly(c,o,GOLD,[33,-8,60,-34,103,-51,88,-29,57,-13,91,-23,73,-4,53,7,79,2,61,21,39,29],side)
		poly(c,o,"fff2bc",[58,-31,100,-48,78,-35,52,-23],side)
		poly(c,o,"d38a49",[38,12,64,6,56,19,38,25],side)
	poly(c,o,"552f35",[-39,-73,36,-62,58,-39,38,71,20,84,-54,71,-67,53,-49,-62])
	poly(c,o,"f2b762",[-37,-66,32,-56,51,-37,32,67,18,77,-49,65,-60,51,-43,-56])
	poly(c,o,"fff1b6",[-40,-60,31,-50,41,-40,-36,-51,-52,50,-56,39])
	poly(c,o,"813c59",[-31,-47,31,-39,38,-29,23,58,14,66,-42,56,-48,46])
	poly(c,o,"46233f",[-25,-40,24,-33,31,-25,18,53,10,59,-36,50,-41,42])
	poly(c,o,GOLD,[5,-31,10,-4,31,7,8,13,-6,37,-10,13,-31,3,-6,-4])
	diamond(c,o + Vector2(-1,5),7,9,"fff9d8")
	diamond(c,o + Vector2(21,-26),3,5,GOLD)
	diamond(c,o + Vector2(-30,43),3,5,GOLD)

func shield(c, o: Vector2) -> void:
	poly(c,o,"16313c",[-75,-65,-49,-68,-36,-79,0,-92,36,-79,49,-68,75,-65,70,19,54,53,24,77,0,92,-24,77,-54,53,-70,19])
	poly(c,o,"57c4b8",[-68,-59,-45,-61,-33,-73,0,-85,33,-73,45,-61,68,-59,63,17,48,48,0,85,-48,48,-63,17])
	poly(c,o,"1e6276",[-56,-49,-30,-59,0,-74,30,-59,56,-49,51,15,37,41,0,73,-37,41,-51,15])
	poly(c,o,"298c96",[0,-70,0,69,-34,39,-47,13,-52,-46])
	poly(c,o,"c3fff0",[-67,-58,-45,-60,-32,-72,0,-84,34,-72,44,-62,0,-78,-30,-65,-43,-54,-60,-52,-58,7])
	for side in [-1, 1]:
		poly(c,o,"8ae9db",[11,-34,29,-20,42,-21,36,-6,22,-5,32,5,18,27,11,30,20,6,8,-9],side)
		diamond(c,o + Vector2(side * 53,-46),5,5,GOLD)
	diamond(c,o,15,32,"123d56")
	diamond(c,o,10,24,"70f4df")
	poly(c,o,"e8fff3",[0,-24,0,7,-10,0])
	diamond(c,o + Vector2(0,55),5,8,GOLD)

func boot(c, o: Vector2, body: String, shine: String) -> void:
	poly(c,o,"2c1847",[-41,-64,34,-64,38,-49,17,9,25,20,59,25,72,39,70,59,49,68,-29,68,-45,55,-44,18,-30,-32,-44,-46])
	poly(c,o,body,[-36,-57,28,-57,31,-48,10,10,21,27,56,32,64,41,63,54,46,61,-26,61,-38,51,-37,19,-23,-33,-37,-47])
	poly(c,o,shine,[-36,-55,28,-55,24,-41,-25,-41,-36,-46])
	poly(c,o,"603a96",[-24,-35,-10,-34,-25,29,-16,42,17,46,31,42,61,44,60,53,43,59,-25,59,-35,49,-34,23])
	poly(c,o,"f6d9ff",[6,-35,-18,-3,-4,-3,-17,29,16,-9,1,-9,15,-35])
	poly(c,o,shine,[23,30,55,35,61,41,41,38,27,41,12,28])
	for x in [-25, -4, 17]:
		diamond(c,o + Vector2(x,-49),3,3,GOLD)

func plate(c, o: Vector2, w: int, h: int, cut: int, tint: String) -> void:
	poly(c,o,tint,[cut,0,w-cut,0,w,cut,w,h-cut,w-cut,h,cut,h,0,h-cut,0,cut])

func diamond(c, o: Vector2, w: int, h: int, tint: String) -> void:
	poly(c,o,tint,[0,-h,w,0,0,h,-w,0])

func poly(c, o: Vector2, tint: String, coords: Array, side: int = 1) -> void:
	var points = PackedVector2Array()
	for j in range(0, coords.size(), 2):
		points.append(o + Vector2(coords[j] * side, coords[j + 1]))
	c.draw_colored_polygon(points, Color(tint))

func rect(c, x: float, y: float, w: float, h: float, tint: String) -> void:
	c.draw_rect(Rect2(x, y, w, h), Color(tint))