extends Node
## Plays one-shot effects and looping music through dedicated players.

const SFX_POOL_SIZE: int = 8
const SFX_PATHS: Dictionary = {
	"ui_click": "res://assets/audio/ui_click.wav",
	"ui_open": "res://assets/audio/ui_open.wav",
	"forge_roll": "res://assets/audio/forge_roll.wav",
	"forge_jackpot": "res://assets/audio/forge_jackpot.wav",
	"forge_break": "res://assets/audio/forge_break.wav",
	"coin_sell": "res://assets/audio/coin_sell.wav",
	"attack_shoot": "res://assets/audio/attack_shoot.wav",
	"hit_normal": "res://assets/audio/hit_normal.wav",
	"hit_crit": "res://assets/audio/hit_crit.wav",
	"status_fire": "res://assets/audio/status_fire.wav",
	"status_ice": "res://assets/audio/status_ice.wav",
	"status_shock": "res://assets/audio/status_shock.wav",
	"status_poison": "res://assets/audio/status_poison.wav",
	"explosion": "res://assets/audio/explosion.wav",
	"dash": "res://assets/audio/dash.wav",
	"chest_open": "res://assets/audio/chest_open.wav",
	"victory": "res://assets/audio/victory.wav",
	"defeat": "res://assets/audio/defeat.wav",
}
const BGM_PATHS: Dictionary = {
	"shop": "res://assets/audio/bgm_shop.wav",
	"dungeon": "res://assets/audio/bgm_dungeon.wav",
}

var _sfx_streams: Dictionary = {}
var _bgm_streams: Dictionary = {}
var bgm_player: AudioStreamPlayer
var _sfx_players: Array[AudioStreamPlayer] = []
var _next_sfx_player: int = 0
var _pitch_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _bgm_track: String = ""
var _muted: bool = false


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return

	_pitch_rng.randomize()
	for key in SFX_PATHS.keys():
		var path: String = str(SFX_PATHS[key])
		if ResourceLoader.exists(path):
			_sfx_streams[key] = load(path)
	for key in BGM_PATHS.keys():
		var path: String = str(BGM_PATHS[key])
		if ResourceLoader.exists(path):
			_bgm_streams[key] = load(path)

	bgm_player = AudioStreamPlayer.new()
	bgm_player.name = "BGM"
	bgm_player.volume_db = -10.0
	add_child(bgm_player)

	for index in range(SFX_POOL_SIZE):
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.name = "SFX%d" % index
		add_child(player)
		_sfx_players.append(player)


func play_sfx(key: String, pitch_jitter: float = 0.06, volume_db: float = -4.0) -> void:
	if _muted or _sfx_players.is_empty():
		return

	var stream: AudioStreamWAV = _sfx_streams.get(key) as AudioStreamWAV
	if stream == null:
		return

	# Prefer an idle voice. During bursts, reuse the next voice in rotation.
	var selected: int = _next_sfx_player
	for offset in range(SFX_POOL_SIZE):
		var index: int = (_next_sfx_player + offset) % SFX_POOL_SIZE
		if not _sfx_players[index].playing:
			selected = index
			break

	var player: AudioStreamPlayer = _sfx_players[selected]
	player.stop()
	player.stream = stream
	var jitter: float = clampf(pitch_jitter, 0.0, 0.95)
	player.pitch_scale = _pitch_rng.randf_range(1.0 - jitter, 1.0 + jitter)
	player.volume_db = volume_db
	player.play()
	_next_sfx_player = (selected + 1) % SFX_POOL_SIZE


func play_bgm(track_key: String) -> void:
	if bgm_player == null:
		return

	var soundtrack_key: String = "shop" if track_key == "title" else track_key
	if soundtrack_key == _bgm_track:
		return

	var source: AudioStreamWAV = _bgm_streams.get(soundtrack_key) as AudioStreamWAV
	if source == null:
		return

	var stream: AudioStreamWAV = source.duplicate() as AudioStreamWAV
	stream.loop_begin = 0
	stream.loop_end = roundi(stream.get_length() * float(stream.mix_rate))
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	bgm_player.stream = stream
	_bgm_track = soundtrack_key
	bgm_player.play()
	bgm_player.stream_paused = _muted


func stop_bgm() -> void:
	_bgm_track = ""
	if bgm_player != null:
		bgm_player.stop()
		bgm_player.stream = null


func set_muted(muted: bool) -> void:
	_muted = muted
	if bgm_player != null:
		bgm_player.stream_paused = muted
	if muted:
		for player in _sfx_players:
			player.stop()


func is_muted() -> bool:
	return _muted
