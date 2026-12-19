extends RefCounted

const ROOM: Rect2 = Rect2(21, 54, 561, 191)
const ENTRANCE: Rect2 = Rect2(530, 85, 85, 56)
const OBSTACLES: Array[Rect2] = [
	Rect2(12, 25, 70, 67),
	Rect2(5, 111, 99, 33),
	Rect2(78, 138, 24, 72),
	Rect2(134, 58, 43, 160),
	Rect2(196, 83, 65, 53),
	Rect2(369, 62, 58, 46),
	Rect2(492, 85, 37, 36),
	Rect2(0, 207, 62, 60),
]

const CORNER_OFFSET: float = 0.01
const CONTACT_OFFSET: float = 0.001
const TIME_EPSILON: float = 0.000000000001

var _vertices: Array[Vector2] = []
var _edge_lengths: PackedFloat64Array = PackedFloat64Array()


func legal(p: Vector2) -> bool:
	if not p.is_finite():
		return false
	if p.x < ROOM.position.x or p.x > ENTRANCE.end.x:
		return false
	if p.y < ROOM.position.y or p.y > ROOM.end.y:
		return false
	if p.x > ROOM.end.x and (p.y < ENTRANCE.position.y or p.y > ENTRANCE.end.y):
		return false
	for rect in OBSTACLES:
		if rect.has_point(p):
			return false
	return true


func path(a: Vector2, b: Vector2) -> Array:
	if not legal(a) or not b.is_finite():
		return []
	if legal(b):
		return _find_route(a, b)

	var goal: Vector2 = _nearest_legal(b)
	var reached: Array[Vector2] = [a]
	var route: Array = _find_route(a, goal, reached)
	if not route.is_empty() or a == goal:
		return route

	# 若最近点落在隔断内，改取从起点能到达的最近点。
	return _find_route(a, _nearest_legal(b, reached))


func step(p: Vector2, delta: Vector2) -> Vector2:
	if delta == Vector2.ZERO or not legal(p) or not delta.is_finite():
		return p
	var goal: Vector2 = p + delta
	if not goal.is_finite():
		return p

	var contact: Vector2 = _advance(p, goal)
	if contact == goal or delta.x == 0.0 or delta.y == 0.0:
		return contact

	# 碰撞后分别沿两个轴连续扫掠，取更接近本帧目标的位置。
	var slide_x: Vector2 = _advance(contact, Vector2(goal.x, contact.y))
	var slide_y: Vector2 = _advance(contact, Vector2(contact.x, goal.y))
	if _distance_squared(slide_x, goal) <= _distance_squared(slide_y, goal):
		return slide_x
	return slide_y


func _find_route(a: Vector2, goal: Vector2, reached: Array[Vector2] = []) -> Array:
	if a == goal:
		return []
	if _clear_segment(a, goal):
		return [goal]

	_build_graph()
	var count: int = _vertices.size()
	var costs: PackedFloat64Array = PackedFloat64Array()
	var estimates: PackedFloat64Array = PackedFloat64Array()
	var parents: PackedInt32Array = PackedInt32Array()
	var closed: PackedByteArray = PackedByteArray()
	costs.resize(count)
	costs.fill(INF)
	estimates.resize(count)
	parents.resize(count)
	parents.fill(-1)
	closed.resize(count)

	for i in range(count):
		var vertex: Vector2 = _vertices[i]
		estimates[i] = sqrt(_distance_squared(vertex, goal))
		if _clear_segment(a, vertex):
			costs[i] = sqrt(_distance_squared(a, vertex))

	for iteration in range(count):
		var current: int = -1
		var best_score: float = INF
		for i in range(count):
			var score: float = costs[i] + estimates[i]
			if closed[i] == 0 and score < best_score:
				current = i
				best_score = score
		if current == -1:
			break

		closed[current] = 1
		var vertex: Vector2 = _vertices[current]
		if not reached.is_empty():
			reached.append(vertex)
		if _clear_segment(vertex, goal):
			var points: Array[Vector2] = [goal]
			var index: int = current
			while index != -1:
				points.append(_vertices[index])
				index = parents[index]
			points.reverse()
			return _smooth(a, points)

		var row: int = current * count
		for i in range(count):
			if closed[i] != 0:
				continue
			var next_cost: float = costs[current] + _edge_lengths[row + i]
			if next_cost < costs[i]:
				costs[i] = next_cost
				parents[i] = current

	return []


func _build_graph() -> void:
	if not _vertices.is_empty():
		return

	# 缓存障碍外角与入口内角之间的可见边。
	_vertices.append(Vector2(ROOM.end.x, ENTRANCE.position.y))
	_vertices.append(Vector2(ROOM.end.x, ENTRANCE.end.y))
	for rect in OBSTACLES:
		var left: float = rect.position.x - CORNER_OFFSET
		var right: float = rect.end.x + CORNER_OFFSET
		var top: float = rect.position.y - CORNER_OFFSET
		var bottom: float = rect.end.y + CORNER_OFFSET
		var corners: Array[Vector2] = [
			Vector2(left, top),
			Vector2(right, top),
			Vector2(left, bottom),
			Vector2(right, bottom),
		]
		for corner in corners:
			if legal(corner):
				_vertices.append(corner)

	var count: int = _vertices.size()
	_edge_lengths.resize(count * count)
	_edge_lengths.fill(INF)
	for i in range(count):
		for j in range(i + 1, count):
			var from: Vector2 = _vertices[i]
			var to: Vector2 = _vertices[j]
			if _clear_segment(from, to):
				var length: float = sqrt(_distance_squared(from, to))
				_edge_lengths[i * count + j] = length
				_edge_lengths[j * count + i] = length


func _smooth(a: Vector2, points: Array[Vector2]) -> Array[Vector2]:
	var result: Array[Vector2] = []
	var anchor: Vector2 = a
	var next: int = 0
	while next < points.size():
		var farthest: int = points.size() - 1
		while farthest > next and not _clear_segment(anchor, points[farthest]):
			farthest -= 1
		anchor = points[farthest]
		if anchor != a or not result.is_empty():
			result.append(anchor)
		next = farthest + 1
	return result


func _nearest_legal(target: Vector2, origins: Array[Vector2] = []) -> Vector2:
	# 最近点的每个坐标是目标坐标或一条边上的合法坐标。
	var xs: Array[float] = [
		clampf(target.x, ROOM.position.x, ENTRANCE.end.x),
		ROOM.position.x,
		ROOM.end.x,
		ENTRANCE.end.x,
	]
	var ys: Array[float] = [
		clampf(target.y, ROOM.position.y, ROOM.end.y),
		ROOM.position.y,
		ENTRANCE.position.y,
		ENTRANCE.end.y,
		ROOM.end.y,
	]
	for rect in OBSTACLES:
		if rect.position.x > ROOM.position.x:
			xs.append(_previous_coordinate(rect.position.x))
		if rect.position.y > ROOM.position.y:
			ys.append(_previous_coordinate(rect.position.y))
		xs.append(rect.end.x)
		ys.append(rect.end.y)

	var best: Vector2 = Vector2.INF
	var best_distance: float = INF
	if not origins.is_empty():
		best = origins[0]
		best_distance = _distance_squared(target, best)

	for x in xs:
		for y in ys:
			var candidate: Vector2 = Vector2(x, y)
			var distance: float = _distance_squared(target, candidate)
			if distance >= best_distance or not legal(candidate):
				continue
			if not origins.is_empty() and not _visible_from_any(candidate, origins):
				continue
			best = candidate
			best_distance = distance
	return best


func _previous_coordinate(value: float) -> float:
	# Rect2 包含左边和上边，取这些正坐标之前的相邻浮点值。
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(4)
	bytes.encode_float(0, value)
	bytes.encode_u32(0, bytes.decode_u32(0) - 1)
	return bytes.decode_float(0)


func _visible_from_any(p: Vector2, origins: Array[Vector2]) -> bool:
	for origin in origins:
		if _clear_segment(origin, p):
			return true
	return false


func _advance(from: Vector2, to: Vector2) -> Vector2:
	if from == to:
		return from

	var time: float = _segment_limit(from, to)
	if time == 1.0 and legal(to):
		return to
	if time <= 0.0:
		return from

	var contact: Vector2 = _point_at(from, to, time)
	if legal(contact) and _clear_segment(from, contact):
		return contact

	var span: float = maxf(absf(to.x - from.x), absf(to.y - from.y))
	var inset_time: float = maxf(0.0, time - CONTACT_OFFSET / span)
	var inset: Vector2 = _point_at(from, to, inset_time)
	if legal(inset) and _clear_segment(from, inset):
		return inset

	# 浅角度接触时，插值舍入有可能把点压到障碍边上。
	var low: float = 0.0
	var high: float = time
	var safe: Vector2 = from
	for iteration in range(24):
		var middle: float = (low + high) * 0.5
		var candidate: Vector2 = _point_at(from, to, middle)
		if legal(candidate) and _clear_segment(from, candidate):
			low = middle
			safe = candidate
		else:
			high = middle
	return safe


func _clear_segment(from: Vector2, to: Vector2) -> bool:
	return _segment_limit(from, to) == 1.0


func _segment_limit(from: Vector2, to: Vector2) -> float:
	var dx: float = to.x - from.x
	var dy: float = to.y - from.y
	var limit: float = _wall_limit(from, to, dx, dy)
	var low_x: float = minf(from.x, to.x)
	var high_x: float = maxf(from.x, to.x)
	var low_y: float = minf(from.y, to.y)
	var high_y: float = maxf(from.y, to.y)

	for rect in OBSTACLES:
		if limit == 0.0:
			break
		if high_x < rect.position.x or low_x >= rect.end.x:
			continue
		if high_y < rect.position.y or low_y >= rect.end.y:
			continue

		var enter: float = 0.0
		var leave: float = limit
		if dx != 0.0:
			var tx1: float = (rect.position.x - from.x) / dx
			var tx2: float = (rect.end.x - from.x) / dx
			enter = maxf(enter, minf(tx1, tx2))
			leave = minf(leave, maxf(tx1, tx2))
		if dy != 0.0:
			var ty1: float = (rect.position.y - from.y) / dy
			var ty2: float = (rect.end.y - from.y) / dy
			enter = maxf(enter, minf(ty1, ty2))
			leave = minf(leave, maxf(ty1, ty2))

		# 线段中途恰好擦过矩形角也按碰撞处理。
		if leave > 0.0 and enter <= leave + TIME_EPSILON:
			limit = minf(limit, enter)

	return limit


func _wall_limit(from: Vector2, to: Vector2, dx: float, dy: float) -> float:
	var limit: float = 1.0
	if to.x < ROOM.position.x:
		limit = minf(limit, (ROOM.position.x - from.x) / dx)
	elif to.x > ENTRANCE.end.x:
		limit = minf(limit, (ENTRANCE.end.x - from.x) / dx)
	if to.y < ROOM.position.y:
		limit = minf(limit, (ROOM.position.y - from.y) / dy)
	elif to.y > ROOM.end.y:
		limit = minf(limit, (ROOM.end.y - from.y) / dy)

	var room_right: float = ROOM.end.x
	if from.x <= room_right and to.x <= room_right:
		return limit

	# 只有在线段位于主厅右侧的时段，才检查入口的上下边界。
	var first: float = 0.0
	var last: float = limit
	if from.x <= room_right:
		first = (room_right - from.x) / dx
	elif to.x <= room_right:
		last = minf(last, (room_right - from.x) / dx)
	if first >= last:
		return limit

	var top: float = ENTRANCE.position.y
	var bottom: float = ENTRANCE.end.y
	if dy > 0.0:
		if (top - from.y) / dy > first:
			return first
		var exit_bottom: float = (bottom - from.y) / dy
		if exit_bottom < last:
			return maxf(first, exit_bottom)
	elif dy < 0.0:
		if (bottom - from.y) / dy > first:
			return first
		var exit_top: float = (top - from.y) / dy
		if exit_top < last:
			return maxf(first, exit_top)
	elif from.y < top or from.y > bottom:
		return first
	return limit


func _point_at(from: Vector2, to: Vector2, time: float) -> Vector2:
	return Vector2(
		from.x + (to.x - from.x) * time,
		from.y + (to.y - from.y) * time
	)


func _distance_squared(a: Vector2, b: Vector2) -> float:
	var dx: float = a.x - b.x
	var dy: float = a.y - b.y
	return dx * dx + dy * dy
