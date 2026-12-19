extends Node
## S08 存档与备份安全原子写入子系统 (Autoload: SaveManager)

const DEFAULT_SAVE_PATH := "user://save_v1.json"
const SAVE_VERSION := 1

var save_path: String = DEFAULT_SAVE_PATH
var _dirty: bool = false


func mark_dirty() -> void:
	_dirty = true


func is_dirty() -> bool:
	return _dirty


func build_save_payload() -> Dictionary:
	return {
		"save_version": SAVE_VERSION,
		"saved_at_unix": int(Time.get_unix_time_from_system()),
		"economy": EconomyManager.serialize(),
		"inventory": InventoryManager.serialize(),
		"shop": ShopManager.serialize(),
		"forge": CardForgeSystem.serialize()
	}


func save_game(custom_path: String = "") -> bool:
	var target_path := custom_path if custom_path != "" else save_path
	var tmp_path := target_path + ".tmp"
	var bak_path := target_path + ".bak"
	var payload := build_save_payload()
	var json_str := JSON.stringify(payload, "\t")
	if json_str.is_empty():
		return false

	# 1. 写入临时文件并校验无 I/O 错误
	var f := FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		push_error("[SaveManager] 无法写入临时存档: %s" % tmp_path)
		return false
	f.store_string(json_str)
	f.flush()
	var write_err := f.get_error()
	f.close()
	if write_err != OK:
		push_error("[SaveManager] 临时存档写入出错, err=%d" % write_err)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))
		return false

	var abs_tmp := ProjectSettings.globalize_path(tmp_path)
	var abs_target := ProjectSettings.globalize_path(target_path)
	var abs_bak := ProjectSettings.globalize_path(bak_path)

	# 2. 安全替换：先将现有主档移至 .bak，替换失败则立刻恢复 .bak，绝不丢旧档
	var had_existing := FileAccess.file_exists(target_path)
	if had_existing:
		if FileAccess.file_exists(bak_path):
			DirAccess.remove_absolute(abs_bak)
		var bak_err := DirAccess.rename_absolute(abs_target, abs_bak)
		if bak_err != OK:
			push_error("[SaveManager] 备份旧存档失败, err=%d" % bak_err)
			DirAccess.remove_absolute(abs_tmp)
			return false

	var rename_err := DirAccess.rename_absolute(abs_tmp, abs_target)
	if rename_err != OK:
		push_error("[SaveManager] 替换主存档失败, err=%d，尝试恢复备份" % rename_err)
		if had_existing and FileAccess.file_exists(bak_path):
			DirAccess.rename_absolute(abs_bak, abs_target)
		return false

	_dirty = false
	return true


func load_game(custom_path: String = "") -> bool:
	var target_path := custom_path if custom_path != "" else save_path
	var parsed := _read_and_validate_save(target_path)
	if parsed.is_empty():
		var bak_path := target_path + ".bak"
		parsed = _read_and_validate_save(bak_path)
		if parsed.is_empty():
			return false
		push_warning("[SaveManager] 主存档缺失或损坏，已从备份档恢复: %s" % bak_path)

	EconomyManager.deserialize(parsed["economy"])
	InventoryManager.deserialize(parsed["inventory"])
	ShopManager.deserialize(parsed["shop"])
	CardForgeSystem.deserialize(parsed["forge"])
	_dirty = false
	return true


func _read_and_validate_save(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var text := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	if int(parsed.get("save_version", 0)) != SAVE_VERSION:
		return {}
	for req_key in ["economy", "inventory", "shop", "forge"]:
		if not parsed.has(req_key) or typeof(parsed[req_key]) != TYPE_DICTIONARY:
			return {}
	return parsed


func delete_save(custom_path: String = "") -> void:
	var target_path := custom_path if custom_path != "" else save_path
	for p in [target_path, target_path + ".tmp", target_path + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
