extends RefCounted


func pose(kind:String,part:String,t:float,walk:bool,attack:float,side:bool)->Vector3:
	var strength = clampf(attack, 0.0, 1.0)
	var windup = smoothstep(0.0, 0.27, strength) * (1.0 - smoothstep(0.27, 0.68, strength))
	var strike = smoothstep(0.27, 1.0, strength)
	var beast = kind in ["stag", "wolf", "mole", "spider"]
	var pace = 2.2 if beast else 1.85
	if kind == "spider":
		pace = 2.85
	elif kind.begins_with("guest"):
		pace += float(kind.substr(5).to_int()) * 0.035

	var phase = t * TAU * pace
	var gait = 1.0 - 0.82 * strength if walk else 0.0
	var mirror = -1.0 if part.ends_with("_r") else 1.0
	var step_cycle = sin(phase) * mirror
	var breath = sin(t * TAU * 0.7)
	var bob = 0.22 * breath * (1.0 - gait)
	bob -= 0.6 * (1.0 - cos(2.0 * phase)) * gait
	bob += 0.85 * windup - 0.25 * strike

	if part == "body":
		var travel = 1.5 * windup - 2.6 * strike
		var tilt = 0.018 * sin(phase) * gait + 0.055 * windup - 0.07 * strike
		if kind == "bat":
			bob += 1.35 * sin(t * TAU * 4.8)
		elif kind == "slime" or kind == "shroom":
			bob -= 0.65 * sin(phase) * gait
		elif kind == "snake":
			tilt += 0.035 * sin(phase) * gait
		return Vector3(travel, bob, tilt)

	if part in ["foot_l", "foot_r", "paw_l", "paw_r"]:
		var stride = 3.4 if side else 2.15
		var swing = maxf(0.0, -cos(phase) * mirror)
		var lift = swing * swing * gait * (0.85 if beast else 1.1)
		return Vector3(stride * step_cycle * gait, -bob - lift, -0.09 * swing * gait)

	if part == "arm_l" or part == "arm_r":
		var reach = 0.9 if part == "arm_l" else 0.4
		return Vector3(0.0, 0.0, 0.27 * step_cycle * gait + 0.025 * breath - 0.32 * windup + reach * strike)

	if part == "plume":
		var flutter = 0.075 * sin(t * TAU * 4.4) + 0.035 * sin(t * TAU * 7.1)
		return Vector3(0.0, 0.0, flutter + 0.12 * sin(phase - 0.8) * gait - 0.15 * strike)

	if part == "wing_l" or part == "wing_r":
		var flap = sin(t * TAU * 4.8 - 0.45)
		var spread = 0.72 if side else 0.93
		return Vector3(0.0, 0.0, mirror * (spread * flap * (1.0 - 0.42 * strength) - 0.25 * windup + 0.35 * strike))

	if part == "crown_l" or part == "crown_r":
		return Vector3(0.0, 0.0, mirror * 0.02 * breath + 0.035 * sin(phase - 0.6) * gait + 0.04 * strike)

	if part == "leaf":
		return Vector3(0.0, 0.0, 0.07 * breath + 0.15 * sin(phase - 1.05) * gait - 0.1 * strike)

	return Vector3.ZERO