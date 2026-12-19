extends RefCounted

const FIRE = Vector2(920.0, 660.0)
const SOUP = Vector2(925.0, 563.0)
const CARD = Vector2(910.0, 229.0)
const LANTERN_RIGHT = Vector2(1743.0, 142.0)
const LANTERN_LEFT = Vector2(63.0, 690.0)

const CARD_POINTS = [
	Vector2(-30.0, 14.0),
	Vector2(-28.0, -20.0),
	Vector2(-16.0, 31.0),
	Vector2(-11.0, -36.0),
	Vector2(2.0, 37.0),
	Vector2(11.0, -30.0),
	Vector2(21.0, 20.0),
	Vector2(28.0, -13.0),
	Vector2(36.0, 8.0),
	Vector2(-39.0, -3.0),
	Vector2(29.0, 33.0),
]

const LEAF_STARTS = [
	Vector2(88.0, 126.0),
	Vector2(237.0, -18.0),
	Vector2(342.0, 76.0),
	Vector2(504.0, -14.0),
	Vector2(663.0, -20.0),
	Vector2(1138.0, -18.0),
	Vector2(1310.0, 46.0),
	Vector2(1518.0, -14.0),
	Vector2(1700.0, 114.0),
]

const LEAF_COLORS = [
	Color(0.66, 0.37, 0.18),
	Color(0.75, 0.49, 0.25),
	Color(0.56, 0.26, 0.19),
	Color(0.54, 0.48, 0.25),
	Color(0.74, 0.41, 0.20),
]

var _halo_mesh: ArrayMesh = null


# 在 CanvasItem 的 _draw() 中调用。坐标以 1800 × 810 为基准，t 为秒。
func live(c: CanvasItem, t: float) -> void:
	if _halo_mesh == null:
		_halo_mesh = _make_halo()

	_firelight(c, t)
	_lantern(c, LANTERN_RIGHT, Vector2(56.0, 49.0), 0.6, t)
	_lantern(c, LANTERN_LEFT, Vector2(45.0, 35.0), 2.7, t)
	_card_glow(c, t)
	_leaves(c, t)
	_steam(c, t)
	_embers(c, t)
	_card_stars(c, t)


func _firelight(c: CanvasItem, t: float) -> void:
	var breath = 0.89 + 0.08 * sin(t * 1.71) + 0.045 * sin(t * 3.63 + 0.8)
	var flicker = 0.055 * sin(t * 8.27 + 0.6 * sin(t * 2.1))
	flicker += 0.019 * sin(t * 17.3 + 1.6)
	var heat = breath + flicker
	var bright_spot = FIRE + Vector2(2.6 * sin(t * 2.2), 0.9 * sin(t * 5.1))

	_halo(c, Vector2(925.0, 657.5), Vector2(115.0, 37.5), Color(1.0, 0.58, 0.26), 0.125 * breath)
	_halo(c, bright_spot + Vector2(0.0, -5.0), Vector2(53.0, 25.0), Color(1.0, 0.55, 0.21), 0.135 * heat)
	_halo(c, bright_spot, Vector2(24.0, 11.0), Color(1.0, 0.79, 0.43), 0.115 * heat)


func _lantern(c: CanvasItem, center: Vector2, radius: Vector2, phase: float, t: float) -> void:
	var breath = 0.94 + 0.075 * sin(t * 1.5 + phase)
	breath += 0.030 * sin(t * 4.8 + phase * 2.0) + 0.015 * sin(t * 11.9 + phase)
	var wick = center + Vector2(0.75 * sin(t * 3.7 + phase), 0.0)

	_halo(c, center + Vector2(0.0, 5.0), radius, Color(1.0, 0.63, 0.29), 0.084 * breath)
	_halo(c, wick, radius * Vector2(0.39, 0.44), Color(1.0, 0.77, 0.43), 0.123 * breath)
	_halo(c, wick, Vector2(6.0, 10.0), Color(1.0, 0.89, 0.63), 0.080 * breath)


func _card_glow(c: CanvasItem, t: float) -> void:
	var breath = 0.86 + 0.12 * sin(t * 1.18 + 1.4) + 0.06 * sin(t * 2.06)
	_halo(c, CARD, Vector2(54.0, 49.0), Color(0.55, 0.65, 1.0), 0.065 * breath)
	_halo(c, CARD + Vector2(1.0, -2.0), Vector2(25.0, 29.0), Color(0.75, 0.76, 1.0), 0.056 * breath)


func _card_stars(c: CanvasItem, t: float) -> void:
	for i in range(CARD_POINTS.size()):
		var key = 1301 + i * 37
		var period = lerpf(2.30, 5.40, _sample(key, 0))
		var clock = t / period + _sample(key + 1, 0)
		var cycle = floori(clock)
		var span = lerpf(0.14, 0.34, _sample(key + 2, cycle))
		var u = (clock - float(cycle)) / span
		if u >= 1.0:
			continue

		var peak = smoothstep(0.0, 0.24, u) * (1.0 - smoothstep(0.29, 1.0, u))
		var strength = peak * lerpf(0.28, 0.81, _sample(key + 3, cycle))
		var phase = TAU * _sample(key + 4, 0)
		var offset: Vector2 = CARD_POINTS[i]
		var drift = Vector2(2.7 * sin(t * 0.96 + phase), 2.1 * cos(t * 0.77 + phase))
		var point = CARD + offset + drift + offset.normalized() * (u * 3.0)
		var cool = Color(0.68, 0.80, 1.0)
		var warm = Color(1.0, 0.87, 0.65)
		var tint = cool.lerp(warm, pow(_sample(key + 5, 0), 2.4))

		_halo(c, point, Vector2(4.8, 4.8), tint, 0.25 * strength)
		c.draw_circle(point, lerpf(0.60, 1.18, peak), _ink(tint, strength))

		var rays = smoothstep(0.43, 0.76, strength)
		if rays > 0.0:
			var arm = lerpf(1.4, 3.6, rays)
			var ray_ink = _ink(tint, rays * 0.42)
			c.draw_line(point + Vector2(-arm * 0.72, 0.0), point + Vector2(arm * 0.72, 0.0), ray_ink, 1.0, true)
			c.draw_line(point + Vector2(0.0, -arm), point + Vector2(0.0, arm * 0.86), ray_ink, 1.0, true)


func _steam(c: CanvasItem, t: float) -> void:
	_halo(c, SOUP, Vector2(22.0, 5.0), Color(1.0, 0.81, 0.58), 0.042 + 0.010 * sin(t * 1.9))

	for i in range(6):
		var key = 2309 + i * 41
		var period = lerpf(3.0, 4.9, _sample(key, 0))
		var clock = t / period + _sample(key + 1, 0)
		var cycle = floori(clock)
		var span = lerpf(0.69, 0.91, _sample(key + 2, cycle))
		var u = (clock - float(cycle)) / span
		if u >= 1.0:
			continue

		var opacity = smoothstep(0.0, 0.17, u) * (1.0 - smoothstep(0.61, 1.0, u))
		opacity *= lerpf(0.10, 0.18, _sample(key + 3, cycle))
		if opacity < 0.002:
			continue

		var origin = SOUP + Vector2(lerpf(-15.0, 15.0, _sample(key + 4, cycle)), lerpf(-1.4, 2.0, _sample(key + 5, cycle)))
		var phase = TAU * _sample(key + 6, cycle) + t * 0.71
		var height = lerpf(38.0, 61.0, _sample(key + 7, cycle))
		var curl = lerpf(5.0, 11.0, _sample(key + 8, cycle))
		var tail = maxf(0.0, u - lerpf(0.31, 0.49, _sample(key + 9, cycle)))
		var breeze = 6.0 + 4.2 * sin(t * 0.58 + 0.3)
		var points = PackedVector2Array()
		var fringe = PackedColorArray()
		var thread = PackedColorArray()

		for j in range(13):
			var s = float(j) / 12.0
			var age = lerpf(tail, u, s)
			var rise = height * age * (0.72 + 0.28 * age)
			var sway = curl * (sin(phase + age * 5.7) - sin(phase)) * age
			sway += 2.7 * age * sin(phase * 1.61 + age * 10.3)
			points.append(origin + Vector2(breeze * age + sway, -rise))
			var edge = sin(PI * s)
			var density = opacity * edge * edge * lerpf(1.0, 0.56, age)
			var tint = Color(1.0, 0.88, 0.72).lerp(Color(0.83, 0.86, 0.94), age)
			fringe.append(_ink(tint, density * 0.34))
			thread.append(_ink(tint, density * 0.75))

		c.draw_polyline_colors(points, fringe, lerpf(3.2, 5.2, u), true)
		c.draw_polyline_colors(points, thread, lerpf(1.25, 1.85, u), true)


func _embers(c: CanvasItem, t: float) -> void:
	for i in range(21):
		var key = 3701 + i * 53
		var period = lerpf(2.8, 5.8, _sample(key, 0))
		var clock = t / period + _sample(key + 1, 0)
		var cycle = floori(clock)
		var age = (clock - float(cycle)) * period
		var life = lerpf(0.70, 2.05, _sample(key + 2, cycle))
		if age >= life:
			continue

		var u = age / life
		var origin = FIRE + Vector2(lerpf(-14.0, 14.0, _sample(key + 3, cycle)), lerpf(-6.0, 3.0, _sample(key + 4, cycle)))
		var phase = TAU * _sample(key + 5, cycle)
		var velocity = Vector2(lerpf(-17.0, 22.0, _sample(key + 6, cycle)), lerpf(22.0, 51.0, _sample(key + 7, cycle)))
		velocity.x += 3.4 * sin((t - age) * 0.87)
		var curl = lerpf(2.0, 7.4, _sample(key + 8, cycle))
		var size = lerpf(0.66, 1.60, pow(_sample(key + 9, cycle), 1.6))
		var point = _ember_position(origin, velocity, curl, phase, age)

		var strength = smoothstep(0.0, 0.10, u) * (1.0 - smoothstep(0.26, 1.0, u))
		strength *= lerpf(0.41, 0.95, _sample(key + 10, cycle))
		strength *= 0.87 + 0.13 * sin(age * 19.0 + phase)
		var hot = Color(1.0, 0.89, 0.54)
		var cool = Color(1.0, 0.38, 0.13)
		var tint = hot.lerp(cool, smoothstep(0.10, 0.94, u))
		var radius = size * lerpf(1.0, 0.57, u)

		if size > 1.0 and age > 0.07:
			var far_point = _ember_position(origin, velocity, curl, phase, age - 0.068)
			var near_point = _ember_position(origin, velocity, curl, phase, age - 0.027)
			var tail = PackedVector2Array([far_point, near_point, point])
			var colors = PackedColorArray([_ink(cool, 0.0), _ink(tint, strength * 0.30), _ink(tint, strength * 0.60)])
			c.draw_polyline_colors(tail, colors, 1.0, true)

		_halo(c, point, Vector2(4.3, 4.9) * size, tint, strength * 0.18)
		c.draw_circle(point, radius, _ink(tint, strength))


func _ember_position(origin: Vector2, velocity: Vector2, curl: float, phase: float, age: float) -> Vector2:
	var turbulence = 1.0 - exp(-age * 3.4)
	var eddy = sin(age * 7.5 + phase) - sin(phase)
	var flutter = sin(age * 15.7 + phase * 1.43) - sin(phase * 1.43)
	var x = velocity.x * age + turbulence * (eddy * curl + flutter * 1.4)
	var y = -velocity.y * age - 8.0 * (1.0 - exp(-age * 5.0))
	y += 2.3 * turbulence * sin(age * 8.1 + phase)
	return origin + Vector2(x, y)


func _leaves(c: CanvasItem, t: float) -> void:
	for i in range(LEAF_STARTS.size()):
		var key = 5303 + i * 59
		var period = lerpf(24.0, 36.0, _sample(key, 0))
		var clock = t / period + _sample(key + 1, 0)
		var cycle = floori(clock)
		var span = lerpf(0.72, 0.95, _sample(key + 2, cycle))
		var u = (clock - float(cycle)) / span
		if u >= 1.0:
			continue

		var visibility = smoothstep(0.0, 0.13, u) * (1.0 - smoothstep(0.79, 1.0, u))
		visibility *= lerpf(0.47, 0.76, _sample(key + 3, cycle))
		var age = u * span * period
		var phase = TAU * _sample(key + 4, cycle)
		var sway = age * lerpf(0.38, 0.78, _sample(key + 5, cycle)) + phase
		var fall = lerpf(420.0, 626.0, _sample(key + 6, cycle))
		var drift = lerpf(-38.0, 47.0, _sample(key + 7, cycle))
		var origin: Vector2 = LEAF_STARTS[i]
		origin.x += lerpf(-14.0, 14.0, _sample(key + 8, cycle))
		var point = origin + Vector2(
			drift * u + 15.0 * (sin(sway) - sin(phase)) + 5.0 * sin(t * 0.37 + float(i)),
			fall * u + 4.0 * (sin(sway * 0.72) - sin(phase * 0.72))
		)

		var angle = 0.58 + 0.80 * sin(sway) + 0.28 * sin(sway * 1.61 + phase)
		var roll = cos(age * lerpf(0.65, 1.43, _sample(key + 9, cycle)) + phase)
		var size = lerpf(3.15, 6.1, _sample(key + 10, cycle))
		var axis = Vector2(cos(angle), sin(angle))
		var side = Vector2(-axis.y, axis.x)
		var width = size * (0.15 + 0.34 * absf(roll))
		var base = point - axis * size
		var tip = point + axis * size
		var upper = point + axis * size * 0.19 + side * width
		var lower = point - axis * size * 0.20 - side * width * 0.78
		var tint: Color = LEAF_COLORS[i % LEAF_COLORS.size()]
		var sun = tint.lerp(Color(0.91, 0.61, 0.34), 0.24 + 0.15 * roll)
		var shade = tint.lerp(Color(0.29, 0.17, 0.16), 0.25 + 0.13 * roll)

		c.draw_colored_polygon(PackedVector2Array([base, upper, tip]), _ink(sun, visibility))
		c.draw_colored_polygon(PackedVector2Array([base, tip, lower]), _ink(shade, visibility))
		if size > 4.6:
			c.draw_line(base + axis * 0.9, tip - axis * 1.1, _ink(sun, visibility * 0.33), 1.0, true)


func _halo(c: CanvasItem, center: Vector2, radius: Vector2, tint: Color, opacity: float) -> void:
	var placement = Transform2D(Vector2(radius.x, 0.0), Vector2(0.0, radius.y), center)
	c.draw_mesh(_halo_mesh, null, placement, _ink(tint, opacity))


func _make_halo() -> ArrayMesh:
	var sides = 32
	var radii = [0.22, 0.46, 0.72, 1.0]
	var weights = [0.78, 0.37, 0.10, 0.0]
	var vertices = PackedVector2Array([Vector2.ZERO])
	var colors = PackedColorArray([Color.WHITE])
	var indices = PackedInt32Array()

	for ring in range(radii.size()):
		var start = vertices.size()
		for side in range(sides):
			var angle = TAU * float(side) / float(sides)
			vertices.append(Vector2(cos(angle), sin(angle)) * radii[ring])
			colors.append(Color(1.0, 1.0, 1.0, weights[ring]))

		for side in range(sides):
			var a = start + side
			var b = start + (side + 1) % sides
			if ring == 0:
				indices.append_array(PackedInt32Array([0, a, b]))
			else:
				var inner_a = a - sides
				var inner_b = b - sides
				indices.append_array(PackedInt32Array([inner_a, a, b, inner_a, b, inner_b]))

	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices

	var mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _sample(key: int, cycle: int) -> float:
	var value = sin(float(key) * 127.1 + float(cycle) * 311.7) * 43758.5453
	return value - floor(value)


func _ink(tint: Color, opacity: float) -> Color:
	return Color(tint.r, tint.g, tint.b, opacity)