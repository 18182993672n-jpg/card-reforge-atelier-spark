extends Node2D
## 战斗与制卡像素 VFX 播放器 + 飘字跳伤 + 打击顿帧与镜头微震 (接入 pixelfx 反预乘图集)

const MANIFEST_PATH := "res://assets/vfx/vfx_manifest.json"

var _manifest: Dictionary = {}
var _textures: Dictionary = {}
var _active_fx: Array[Dictionary] = []
var _floating_texts: Array[Dictionary] = []
var _shake_strength: float = 0.0
var _shake_decay: float = 18.0
var _hitstop_timer: float = 0.0
var target_camera: Camera2D = null
var _base_cam_offset: Vector2 = Vector2.ZERO


func _ready() -> void:
	load_manifest()


func load_manifest() -> void:
	_manifest.clear()
	_textures.clear()
	if not FileAccess.file_exists(MANIFEST_PATH):
		return
	var f := FileAccess.open(MANIFEST_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) == TYPE_DICTIONARY:
		_manifest = parsed.get("effects", {})


func play_vfx(effect_key: String, world_pos: Vector2, scale_factor: float = 1.6, tint: Color = Color.WHITE) -> void:
	if not _manifest.has(effect_key):
		_spawn_fallback_burst(world_pos, tint)
		return
	var meta: Dictionary = _manifest[effect_key]
	var sheet_path := str(meta.get("sheet", ""))
	if sheet_path == "" or not ResourceLoader.exists(sheet_path):
		_spawn_fallback_burst(world_pos, tint)
		return

	var tex: Texture2D = _textures.get(sheet_path, null)
	if tex == null:
		tex = load(sheet_path)
		if tex == null:
			_spawn_fallback_burst(world_pos, tint)
			return
		_textures[sheet_path] = tex

	var spr := Sprite2D.new()
	spr.texture = tex
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.hframes = maxi(1, int(meta.get("cols", 1)))
	spr.vframes = maxi(1, int(meta.get("rows", 1)))
	spr.frame = 0
	var fw := maxi(16, int(meta.get("frame_w", 64)))
	var fh := maxi(16, int(meta.get("frame_h", 64)))
	var norm_scale := (72.0 * scale_factor) / float(maxi(fw, fh))
	spr.position = world_pos
	spr.scale = Vector2(norm_scale, norm_scale)
	spr.modulate = tint
	spr.z_index = 40
	if bool(meta.get("additive", false)):
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		spr.material = mat
	add_child(spr)

	_active_fx.append({
		"sprite": spr,
		"total_frames": maxi(1, int(meta.get("frames", spr.hframes * spr.vframes))),
		"fps": maxf(4.0, float(meta.get("fps", 14.0))),
		"elapsed": 0.0
	})


func _spawn_fallback_burst(world_pos: Vector2, tint: Color) -> void:
	var burst := ColorRect.new()
	burst.size = Vector2(18, 18)
	burst.position = world_pos - Vector2(9, 9)
	burst.color = tint
	burst.z_index = 40
	add_child(burst)
	_active_fx.append({
		"fallback": burst,
		"elapsed": 0.0,
		"duration": 0.22
	})


func spawn_floating_text(world_pos: Vector2, text: String, color: Color = Color.WHITE, font_size: int = 16) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.position = world_pos + Vector2(randf_range(-16.0, 16.0), -26.0)
	lbl.z_index = 50
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.04))
	lbl.add_theme_constant_override("outline_size", 4)
	add_child(lbl)
	_floating_texts.append({
		"label": lbl,
		"elapsed": 0.0,
		"duration": 0.78,
		"vel_y": -46.0
	})


func trigger_shake(strength: float = 6.0) -> void:
	_shake_strength = maxf(_shake_strength, strength)


func trigger_hitstop(duration: float = 0.035) -> void:
	_hitstop_timer = maxf(_hitstop_timer, duration)


func is_in_hitstop() -> bool:
	return _hitstop_timer > 0.0


func _process(delta: float) -> void:
	if _hitstop_timer > 0.0:
		_hitstop_timer = maxf(0.0, _hitstop_timer - delta)

	# 镜头微震
	if target_camera != null:
		if _shake_strength > 0.15:
			target_camera.offset = _base_cam_offset + Vector2(
				randf_range(-_shake_strength, _shake_strength),
				randf_range(-_shake_strength, _shake_strength)
			)
			_shake_strength = maxf(0.0, _shake_strength - _shake_decay * delta)
		else:
			target_camera.offset = _base_cam_offset

	# 精灵图动画推进
	var done_fx: Array[int] = []
	for i in range(_active_fx.size()):
		var item: Dictionary = _active_fx[i]
		item["elapsed"] = float(item["elapsed"]) + delta
		if item.has("fallback"):
			var rect: ColorRect = item["fallback"]
			var ratio := float(item["elapsed"]) / float(item["duration"])
			if ratio >= 1.0:
				rect.queue_free()
				done_fx.append(i)
			else:
				rect.modulate.a = 1.0 - ratio
				rect.scale = Vector2.ONE * (1.0 + ratio * 0.8)
		else:
			var spr: Sprite2D = item["sprite"]
			var frame_idx := int(floor(float(item["elapsed"]) * float(item["fps"])))
			var total := int(item["total_frames"])
			if frame_idx >= total:
				spr.queue_free()
				done_fx.append(i)
			else:
				spr.frame = mini(frame_idx, spr.hframes * spr.vframes - 1)
	done_fx.reverse()
	for idx in done_fx:
		_active_fx.remove_at(idx)

	# 飘字跳伤推进
	var done_txt: Array[int] = []
	for i in range(_floating_texts.size()):
		var ft: Dictionary = _floating_texts[i]
		ft["elapsed"] = float(ft["elapsed"]) + delta
		var lbl: Label = ft["label"]
		var t := float(ft["elapsed"]) / float(ft["duration"])
		if t >= 1.0:
			lbl.queue_free()
			done_txt.append(i)
		else:
			lbl.position.y += float(ft["vel_y"]) * delta
			ft["vel_y"] = float(ft["vel_y"]) * 0.94
			lbl.modulate.a = clampf(1.4 - t * 1.4, 0.0, 1.0)
	done_txt.reverse()
	for idx in done_txt:
		_floating_texts.remove_at(idx)
