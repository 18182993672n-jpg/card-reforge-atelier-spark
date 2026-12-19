class_name DungeonGenerator
extends RefCounted
## S04 确定性 Seed 随机房间图生成器、BFS 连通校验与存档往返序列化 (Godot 4.3 无头可测)

const GENERATOR_VERSION := 1

const DIRS := {
	"N": Vector2i(0, -1),
	"S": Vector2i(0, 1),
	"E": Vector2i(1, 0),
	"W": Vector2i(-1, 0)
}

const OPPOSITE := {
	"N": "S",
	"S": "N",
	"E": "W",
	"W": "E"
}


static func generate_dungeon(map_seed: int, config: Dictionary = {}) -> Dictionary:
	var target_rooms := maxi(4, int(config.get("room_count", 6)))
	var branch_rate := clampf(float(config.get("branch_rate", 0.35)), 0.0, 0.75)

	# 确定性重试 8 次，避免局部死胡同导致少房或提前兜底
	for attempt in range(8):
		var rng := RandomNumberGenerator.new()
		rng.seed = map_seed + attempt * 7919
		var candidate := _try_build_graph(map_seed, target_rooms, branch_rate, rng)
		if verify_reachability(candidate, target_rooms):
			return candidate

	return _build_safe_fallback(map_seed, target_rooms)


static func _try_build_graph(map_seed: int, target_rooms: int, branch_rate: float, rng: RandomNumberGenerator) -> Dictionary:
	# branch_rate == 0 时全员主干无支路；>0 时按比例分配支路房数
	var desired_branches := 0 if branch_rate <= 0.0 else clampi(int(round(float(target_rooms - 2) * branch_rate)), 1, target_rooms - 3)
	var main_length := target_rooms - desired_branches

	var rooms_by_coord: Dictionary = {}
	var main_path: Array[Vector2i] = []

	var cur := Vector2i(0, 0)
	_create_room(rooms_by_coord, cur, "start")
	main_path.append(cur)

	var steps := 0
	while main_path.size() < main_length and steps < 120:
		steps += 1
		var dir_keys := ["N", "S", "E", "W"]
		_shuffle_array(dir_keys, rng)
		var moved := false
		for d in dir_keys:
			var nxt: Vector2i = cur + DIRS[d]
			if not rooms_by_coord.has(nxt):
				_create_room(rooms_by_coord, nxt, "combat")
				_connect_rooms(rooms_by_coord, cur, nxt, d)
				cur = nxt
				main_path.append(cur)
				moved = true
				break
		if not moved:
			break

	if main_path.size() < main_length:
		return {"rooms": {}, "start_coord": Vector2i.ZERO, "exit_coord": Vector2i.ZERO}

	var exit_coord: Vector2i = main_path[main_path.size() - 1]
	rooms_by_coord[exit_coord]["type"] = "exit"

	# 追加支路房（禁止挂在终点后方）
	var branch_steps := 0
	while rooms_by_coord.size() < target_rooms and branch_steps < 160:
		branch_steps += 1
		var candidates: Array = rooms_by_coord.keys()
		var base_coord: Vector2i = candidates[rng.randi_range(0, candidates.size() - 1)]
		if base_coord == exit_coord:
			continue
		var dir_keys := ["N", "S", "E", "W"]
		_shuffle_array(dir_keys, rng)
		for d in dir_keys:
			var nxt: Vector2i = base_coord + DIRS[d]
			if not rooms_by_coord.has(nxt):
				var rtype := "reward" if rng.randf() < 0.65 else "event"
				_create_room(rooms_by_coord, nxt, rtype)
				_connect_rooms(rooms_by_coord, base_coord, nxt, d)
				break

	# 保证至少 1 个奖励房
	var has_reward := false
	for r in rooms_by_coord.values():
		if str(r["type"]) == "reward":
			has_reward = true
			break
	if not has_reward and main_path.size() >= 3:
		rooms_by_coord[main_path[main_path.size() - 2]]["type"] = "reward"

	for coord in rooms_by_coord.keys():
		var room: Dictionary = rooms_by_coord[coord]
		var doors: Array = room["doors"]
		doors.sort()
		room["template_id"] = "%s_%s" % [str(room["type"]), "".join(doors)]

	return {
		"seed": map_seed,
		"generator_version": GENERATOR_VERSION,
		"target_room_count": target_rooms,
		"start_coord": Vector2i(0, 0),
		"exit_coord": exit_coord,
		"rooms": rooms_by_coord,
		"is_fallback": false
	}


static func verify_reachability(dungeon: Dictionary, expected_room_count: int = -1) -> bool:
	var rooms: Dictionary = dungeon.get("rooms", {})
	var start_coord: Vector2i = dungeon.get("start_coord", Vector2i.ZERO)
	var exit_coord: Vector2i = dungeon.get("exit_coord", Vector2i.ZERO)
	if rooms.is_empty() or not rooms.has(start_coord) or not rooms.has(exit_coord):
		return false
	if start_coord == exit_coord:
		return false
	if expected_room_count > 0 and not bool(dungeon.get("is_fallback", false)):
		if rooms.size() != expected_room_count:
			return false

	var start_cnt := 0
	var exit_cnt := 0
	var reward_cnt := 0
	for coord in rooms.keys():
		var room: Dictionary = rooms[coord]
		var t := str(room.get("type", ""))
		if t == "start":
			start_cnt += 1
		elif t == "exit":
			exit_cnt += 1
		elif t == "reward":
			reward_cnt += 1
		for d in room.get("doors", []):
			if not DIRS.has(d):
				return false
			var neighbor: Vector2i = coord + DIRS[d]
			if not rooms.has(neighbor):
				return false
			var opp: String = OPPOSITE[d]
			if not (opp in rooms[neighbor].get("doors", [])):
				return false

	if start_cnt != 1 or exit_cnt != 1:
		return false
	if rooms.size() >= 4 and reward_cnt < 1:
		return false

	var visited: Dictionary = {}
	var queue: Array[Vector2i] = [start_coord]
	visited[start_coord] = true
	while not queue.is_empty():
		var cur: Vector2i = queue.pop_front()
		var room: Dictionary = rooms[cur]
		for d in room.get("doors", []):
			var nxt: Vector2i = cur + DIRS[d]
			if not visited.has(nxt):
				visited[nxt] = true
				queue.append(nxt)

	return visited.size() == rooms.size() and visited.has(exit_coord)


static func serialize_dungeon(dungeon: Dictionary) -> Dictionary:
	var start_c: Vector2i = dungeon.get("start_coord", Vector2i.ZERO)
	var exit_c: Vector2i = dungeon.get("exit_coord", Vector2i.ZERO)
	var room_records: Array[Dictionary] = []
	for coord in dungeon.get("rooms", {}).keys():
		var r: Dictionary = dungeon["rooms"][coord]
		var c: Vector2i = coord
		room_records.append({
			"coord": [c.x, c.y],
			"type": str(r.get("type", "combat")),
			"doors": r.get("doors", []).duplicate(),
			"cleared": bool(r.get("cleared", false)),
			"template_id": str(r.get("template_id", ""))
		})
	return {
		"seed": int(dungeon.get("seed", 0)),
		"generator_version": int(dungeon.get("generator_version", GENERATOR_VERSION)),
		"target_room_count": int(dungeon.get("target_room_count", room_records.size())),
		"start_coord": [start_c.x, start_c.y],
		"exit_coord": [exit_c.x, exit_c.y],
		"is_fallback": bool(dungeon.get("is_fallback", false)),
		"rooms": room_records
	}


static func deserialize_dungeon(data: Dictionary) -> Dictionary:
	var sc: Array = data.get("start_coord", [0, 0])
	var ec: Array = data.get("exit_coord", [0, 0])
	var rooms: Dictionary = {}
	for raw in data.get("rooms", []):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var ca: Array = raw.get("coord", [0, 0])
		var v := Vector2i(int(ca[0]), int(ca[1]))
		rooms[v] = {
			"coord": v,
			"type": str(raw.get("type", "combat")),
			"doors": raw.get("doors", []).duplicate(),
			"cleared": bool(raw.get("cleared", false)),
			"template_id": str(raw.get("template_id", ""))
		}
	return {
		"seed": int(data.get("seed", 0)),
		"generator_version": int(data.get("generator_version", GENERATOR_VERSION)),
		"target_room_count": int(data.get("target_room_count", rooms.size())),
		"start_coord": Vector2i(int(sc[0]), int(sc[1])),
		"exit_coord": Vector2i(int(ec[0]), int(ec[1])),
		"is_fallback": bool(data.get("is_fallback", false)),
		"rooms": rooms
	}


static func _create_room(rooms_by_coord: Dictionary, coord: Vector2i, rtype: String) -> void:
	rooms_by_coord[coord] = {
		"coord": coord,
		"type": rtype,
		"doors": [],
		"cleared": rtype == "start",
		"template_id": ""
	}


static func _connect_rooms(rooms_by_coord: Dictionary, a: Vector2i, b: Vector2i, dir_ab: String) -> void:
	var opp: String = OPPOSITE[dir_ab]
	if not (dir_ab in rooms_by_coord[a]["doors"]):
		rooms_by_coord[a]["doors"].append(dir_ab)
	if not (opp in rooms_by_coord[b]["doors"]):
		rooms_by_coord[b]["doors"].append(opp)


static func _shuffle_array(arr: Array, rng: RandomNumberGenerator) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp


static func _build_safe_fallback(map_seed: int, target_rooms: int) -> Dictionary:
	var count := maxi(4, target_rooms)
	var rooms: Dictionary = {}
	for i in range(count):
		var coord := Vector2i(i, 0)
		var rtype := "combat"
		if i == 0:
			rtype = "start"
		elif i == count - 1:
			rtype = "exit"
		elif i == count - 2:
			rtype = "reward"
		_create_room(rooms, coord, rtype)
		if i > 0:
			_connect_rooms(rooms, Vector2i(i - 1, 0), coord, "E")
	for coord in rooms.keys():
		var doors: Array = rooms[coord]["doors"]
		doors.sort()
		rooms[coord]["template_id"] = "%s_%s" % [str(rooms[coord]["type"]), "".join(doors)]
	return {
		"seed": map_seed,
		"generator_version": GENERATOR_VERSION,
		"target_room_count": count,
		"start_coord": Vector2i(0, 0),
		"exit_coord": Vector2i(count - 1, 0),
		"rooms": rooms,
		"is_fallback": true
	}
