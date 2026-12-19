extends RefCounted

const ROOM = Rect2(16, 32, 416, 208)
const LANES = [
	Rect2(192, 32, 65, 32), Rect2(192, 208, 65, 32),
	Rect2(16, 104, 32, 65), Rect2(400, 104, 32, 65)
]

func _clear(area: Rect2, occupied: Array) -> bool:
	if not ROOM.encloses(area):
		return false
	for lane in LANES:
		if area.intersects(lane):
			return false
	for box in occupied:
		if area.intersects(box):
			return false
	return true

func paint(c, theme: String, world_seed: int, boxes: Array) -> void:
	var rng = RandomNumberGenerator.new()
	rng.seed = world_seed
	var floor_color = Color("#35464e")
	var colors = [Color("#4f6258"), Color("#78876d"), Color("#a38b60")]
	var shapes = [
		[".22....", "..12...", "..111..", "....22.", ".....1."],
		["..2....", ".222...", "..212..", "...1...", "..1...."],
		[".33....", "..33.3.", "...1.33", "......1"]
	]
	if theme == "mine":
		floor_color = Color("#353a56")
		colors = [Color("#514a68"), Color("#716287"), Color("#9582a6")]
		shapes = [
			["..1....", ".123...", ".221...", "..11.2."],
			["....2..", ".1.231.", ".2.11.."]
		]
	elif theme == "boss":
		floor_color = Color("#483342")
		colors = [Color("#62404a"), Color("#87504e"), Color("#a76255")]
		shapes = [
			[".32....", "..21...", "....23.", ".....1."],
			["..2....", ".31..2.", "....31."]
		]

	var occupied = boxes.duplicate()
	for box in boxes:
		var width = clampi(floori(box.size.x) - 2, 1, 11)
		var left = floori(box.get_center().x - width * 0.5)
		var bottom = ceili(box.end.y)
		for step in range(3):
			var strip = Rect2(left + step, bottom + step, width - step * 2, 1)
			if strip.size.x > 0 and _clear(strip, occupied):
				c.draw_rect(strip, floor_color.darkened(0.20 - step * 0.05))
				occupied.append(strip)

	for cluster in range(14):
		var shape = shapes[rng.randi_range(0, shapes.size() - 1)]
		var flip = rng.randi_range(0, 1) == 1
		for attempt in range(160):
			var point = Vector2(rng.randi_range(18, 423), rng.randi_range(34, 233))
			if cluster < 7 and attempt < 28 and not boxes.is_empty():
				var box = boxes[rng.randi_range(0, boxes.size() - 1)]
				point.x = rng.randi_range(floori(box.position.x) - 7, ceili(box.end.x) + 1)
				point.y = ceili(box.end.y) + rng.randi_range(1, 12)
			else:
				match rng.randi_range(0, 3):
					0: point.x = rng.randi_range(18, 35)
					1: point.x = rng.randi_range(406, 423)
					2: point.y = rng.randi_range(34, 49)
					3: point.y = rng.randi_range(218, 233)
			var area = Rect2(point, Vector2(7, shape.size()))
			if not _clear(area, occupied):
				continue
			for y in range(shape.size()):
				for x in range(7):
					var pixel = shape[y].substr(x, 1)
					if pixel != ".":
						var offset = Vector2(6 - x if flip else x, y)
						c.draw_rect(Rect2(point + offset, Vector2.ONE), colors[pixel.to_int() - 1])
			occupied.append(area.grow(3))
			break