extends Node
## Centralized audio manager for engine synthesis, vehicle SFX, ambient sound, and menu music.

var _music_player: AudioStreamPlayer
var _ambient_player: AudioStreamPlayer
var _engine_idle_player: AudioStreamPlayer
var _engine_accel_player: AudioStreamPlayer
var _engine_oneshot_player: AudioStreamPlayer
var _horn_player: AudioStreamPlayer
var _brake_player: AudioStreamPlayer
var _sfx_player: AudioStreamPlayer
var _indicator_player: AudioStreamPlayer

var _streams: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_streams()
	_setup_players()
	apply_volumes()

func _load_streams() -> void:
	var files := {
		"engine_start": ["res://assets/audio/engine_start.wav", false],
		"engine_idle": ["res://assets/audio/engine_idle.wav", true],
		"engine_accel": ["res://assets/audio/engine_accel.wav", true],
		"engine_stop": ["res://assets/audio/engine_stop.wav", false],
		"gear_shift": ["res://assets/audio/gear_shift.wav", false],
		"horn": ["res://assets/audio/horn.wav", true],
		"indicator": ["res://assets/audio/indicator.wav", false],
		"brake": ["res://assets/audio/brake_screech.wav", true],
		"collision": ["res://assets/audio/collision.wav", false],
		"ambient": ["res://assets/audio/city_ambient.wav", true],
		"menu_music": ["res://assets/audio/menu_music.wav", true]
	}
	for k in files.keys():
		var path: String = files[k][0]
		var should_loop: bool = files[k][1]
		if ResourceLoader.exists(path):
			var stream = load(path)
			if stream is AudioStreamWAV and should_loop:
				stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
				stream.loop_begin = 0
				stream.loop_end = int(stream.get_length() * stream.mix_rate)
			_streams[k] = stream

func _make_player(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p

func _setup_players() -> void:
	_music_player = _make_player("Music")
	_ambient_player = _make_player("SFX")
	_engine_idle_player = _make_player("Engine")
	_engine_accel_player = _make_player("Engine")
	_engine_oneshot_player = _make_player("Engine")
	_horn_player = _make_player("SFX")
	_brake_player = _make_player("SFX")
	_sfx_player = _make_player("SFX")
	_indicator_player = _make_player("SFX")

func apply_volumes() -> void:
	var sfx_v := clampf(float(SaveManager.data["settings"].get("sound_volume", 0.85)), 0.0, 1.0)
	var mus_v := clampf(float(SaveManager.data["settings"].get("music_volume", 0.55)), 0.0, 1.0)
	var sfx_idx := AudioServer.get_bus_index("SFX")
	var mus_idx := AudioServer.get_bus_index("Music")
	if sfx_idx >= 0:
		AudioServer.set_bus_volume_db(sfx_idx, linear_to_db(maxf(sfx_v, 0.0001)))
		AudioServer.set_bus_mute(sfx_idx, sfx_v <= 0.01)
	if mus_idx >= 0:
		AudioServer.set_bus_volume_db(mus_idx, linear_to_db(maxf(mus_v, 0.0001)))
		AudioServer.set_bus_mute(mus_idx, mus_v <= 0.01)

func play_menu_music() -> void:
	if _streams.has("menu_music") and not _music_player.playing:
		_music_player.stream = _streams["menu_music"]
		_music_player.volume_db = -4.0
		_music_player.play()

func stop_music() -> void:
	if _music_player.playing:
		_music_player.stop()

func start_ambient() -> void:
	if _streams.has("ambient") and not _ambient_player.playing:
		_ambient_player.stream = _streams["ambient"]
		_ambient_player.volume_db = -10.0
		_ambient_player.play()

func play_engine_start() -> void:
	if _streams.has("engine_start"):
		_engine_oneshot_player.stream = _streams["engine_start"]
		_engine_oneshot_player.play()

func play_engine_stop() -> void:
	_engine_idle_player.stop()
	_engine_accel_player.stop()
	if _streams.has("engine_stop"):
		_engine_oneshot_player.stream = _streams["engine_stop"]
		_engine_oneshot_player.play()

func update_engine_sound(running: bool, rpm_norm: float, throttle: float) -> void:
	if not running:
		if _engine_idle_player.playing:
			_engine_idle_player.stop()
		if _engine_accel_player.playing:
			_engine_accel_player.stop()
		return
	if _streams.has("engine_idle") and not _engine_idle_player.playing:
		_engine_idle_player.stream = _streams["engine_idle"]
		_engine_idle_player.play()
	if _streams.has("engine_accel") and not _engine_accel_player.playing:
		_engine_accel_player.stream = _streams["engine_accel"]
		_engine_accel_player.play()

	var r := clampf(rpm_norm, 0.0, 1.0)
	_engine_idle_player.pitch_scale = lerpf(0.95, 1.45, r)
	_engine_idle_player.volume_db = lerpf(-4.0, -14.0, r)
	_engine_accel_player.pitch_scale = lerpf(0.75, 1.85, r)
	_engine_accel_player.volume_db = lerpf(-24.0, -2.0 + throttle * 3.0, r)

func play_gear_shift() -> void:
	if _streams.has("gear_shift"):
		_sfx_player.stream = _streams["gear_shift"]
		_sfx_player.play()

func play_collision() -> void:
	if _streams.has("collision"):
		_sfx_player.stream = _streams["collision"]
		_sfx_player.play()

func play_indicator_tick() -> void:
	if _streams.has("indicator"):
		_indicator_player.stream = _streams["indicator"]
		_indicator_player.play()

func set_horn(active: bool) -> void:
	if active:
		if _streams.has("horn") and not _horn_player.playing:
			_horn_player.stream = _streams["horn"]
			_horn_player.volume_db = -3.0
			_horn_player.play()
	else:
		if _horn_player.playing:
			_horn_player.stop()

func set_brake_screech(active: bool) -> void:
	if active:
		if _streams.has("brake") and not _brake_player.playing:
			_brake_player.stream = _streams["brake"]
			_brake_player.volume_db = -8.0
			_brake_player.play()
	else:
		if _brake_player.playing:
			_brake_player.stop()

func stop_all_sfx() -> void:
	for p in [_ambient_player, _engine_idle_player, _engine_accel_player, _engine_oneshot_player, _horn_player, _brake_player, _sfx_player, _indicator_player]:
		if p and p.playing:
			p.stop()
