extends RefCounted

@warning_ignore("unused_parameter")
static func paint(c, theme: String, world_seed: int, boxes: Array):
	var rng = RandomNumberGenerator.new()
	rng.seed = world_seed
	var stone = []
	match theme:
		"forest":
			stone = [Color("203937"), Color("243e3a"), Color("2b433b"), Color("355047")]
		"mine":
			stone = [Color("2a2d40"), Color("303247"), Color("34364b"), Color("404159")]
		"boss":
			stone = [Color("3b242f"), Color("432733"), Color("492c39"), Color("56343f")]
		_:
			return

	for span in [Vector2i(19, 42), Vector2i(68, 116), Vector2i(142, 189), Vector2i(259, 304), Vector2i(330, 378), Vector2i(404, 429)]:
		for y in range(32, 39, 8):
			var x = span.x
			while x <= span.y:
				var width = mini(span.y - x + 1, rng.randi_range(8, 16))
				_rect(c, x, y, width, 7, stone[rng.randi_range(0, 2)])
				if width >= 4:
					_rect(c, x + 1, y, width - 2, 1, stone[3])
				x += width + 1
		var center = rng.randi_range(span.x + 11, span.y - 11)
		match theme:
			"forest":
				_ivy(c, center, rng)
			"mine":
				_crystals(c, center, rng)
			"boss":
				_pennant(c, center, rng)

static func _rect(c, x: int, y: int, width: int, height: int, tint: Color):
	c.draw_rect(Rect2(x, y, width, height), tint)

static func _ivy(c, center: int, rng: RandomNumberGenerator):
	var stem = Color("51724b")
	var leaf = Color("426c50")
	var tip = Color("76905c")
	for offset in [-6, 0, 6]:
		var x = center + offset
		var length = rng.randi_range(12, 21)
		if offset == 0:
			length += 5
		var side = 1 if rng.randi_range(0, 1) == 0 else -1
		for step in range(length):
			var y = 32 + step
			if step % 4 == 0:
				var next_x = center + offset + rng.randi_range(-1, 1)
				_rect(c, mini(x, next_x), y, absi(x - next_x) + 1, 1, stem)
				x = next_x
			else:
				_rect(c, x, y, 1, 1, stem)
			if step % 4 == 2:
				var edge = mini(x, x + side * 3)
				_rect(c, edge, y, 4, 1, leaf)
				_rect(c, edge + 1, y + 1, 2, 1, tip)
				if rng.randi_range(0, 4) == 0 or (offset == 0 and step == 10):
					var bud = x + side * 3
					_rect(c, bud - 1, y, 3, 1, Color("bd9956"))
					_rect(c, bud, y - 1, 1, 3, Color("dcc178"))
				side *= -1

static func _crystals(c, center: int, rng: RandomNumberGenerator):
	for offset in [-6, 6, 0]:
		var x = center + offset
		var y = rng.randi_range(34, 37)
		var length = rng.randi_range(10, 15)
		if offset == 0:
			length += 7
		_rect(c, x - 1, 32, 3, y - 31, Color("53456a"))
		_rect(c, x - 5, y + 2, 11, length - 1, Color(0.55, 0.30, 0.83, 0.12))
		for row in range(length):
			var inset = maxi(0, 3 - mini(row + 1, length - row))
			var left = x - 3 + inset
			var width = 7 - inset * 2
			_rect(c, left, y + row, width, 1, Color("5d4a83"))
			_rect(c, left + 1, y + row, width - 2, 1, Color("8c67b2"))
			if row < length - 3:
				_rect(c, x, y + row, 2, 1, Color("aa80cb"))
		_rect(c, x + 1, y + 4, 1, 3, Color("cfaddf"))

static func _pennant(c, x: int, rng: RandomNumberGenerator):
	var gold = Color("b28a54")
	var thread = Color("d4a96c")
	var shade = Color("57263f")
	var cloth = Color("77354d")
	var drop = rng.randi_range(22, 26)
	_rect(c, x - 6, 32, 2, 5, shade)
	_rect(c, x + 5, 32, 2, 5, shade)
	_rect(c, x - 10, 35, 21, 1, gold)
	_rect(c, x - 8, 36, 17, drop - 4, shade)
	_rect(c, x - 6, 36, 12, drop - 4, cloth)
	for side in [-1, 1]:
		var seam = x + side * 7
		_rect(c, seam, 37, 1, drop - 4, gold)
		_rect(c, mini(seam, x + side * 3), 32 + drop, 5, 2, shade)
		_rect(c, seam, 33 + drop, 1, 2, gold)
	for row in range(-3, 4):
		var reach = 3 - absi(row)
		_rect(c, x - reach, 45 + row, 1, 1, gold)
		_rect(c, x + reach, 45 + row, 1, 1, thread)
	_rect(c, x, 43, 1, 5, thread)
	_rect(c, x - 1, 45, 3, 1, thread)
	_rect(c, x - 1, 51, 3, 1, gold)