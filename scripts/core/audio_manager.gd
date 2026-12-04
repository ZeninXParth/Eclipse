extends Node

## ECLIPSE: Echoes of the Forgotten
## Milestone 6: Audio Subsystem Autoload
## Manages Master/BGM/SFX/Ambience buses, polyphonic SFX playback with pitch jitter,
## imported audio assets, and procedural AudioStreamWAV fallbacks.

const SFX_POOL_SIZE: int = 8
const SAMPLE_RATE: int = 22050

const AUDIO_PATHS := {
	"bgm_horror": "res://resources/audio/background_horror.mp3",
	"impact_hit": "res://resources/audio/impact_hit.mp3",
	"player_footsteps": "res://resources/audio/player_footsteps.mp3",
	"player_death": "res://resources/audio/player_death_scream.mp3",
	"gate_open": "res://resources/audio/gate_opening.mp3",
	"alien_sound": "res://resources/audio/alien_sound.mp3",
	"alien_footsteps": "res://resources/audio/alien_footsteps.mp3",
}

static var instance = null

var _bgm_player: AudioStreamPlayer
var _ambience_player: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_index: int = 0
var _streams: Dictionary = {}
var _connected_players: Dictionary = {}


func _init() -> void:
	instance = self


func _ready() -> void:
	instance = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_audio_buses()
	_setup_players()
	_load_streams()


func _exit_tree() -> void:
	if instance == self:
		instance = null


static func get_instance():
	return instance


func _ensure_audio_buses() -> void:
	for bus_name in ["BGM", "SFX", "Ambience"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			var idx := AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")


func _setup_players() -> void:
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.name = "BGMPlayer"
	_bgm_player.bus = "BGM"
	add_child(_bgm_player)

	_ambience_player = AudioStreamPlayer.new()
	_ambience_player.name = "AmbiencePlayer"
	_ambience_player.bus = "Ambience"
	add_child(_ambience_player)

	_sfx_pool.clear()
	for i in range(SFX_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.name = "SFXPlayer_%d" % i
		p.bus = "SFX"
		add_child(p)
		_sfx_pool.append(p)


func _load_streams() -> void:
	for key in AUDIO_PATHS.keys():
		var path: String = AUDIO_PATHS[key]
		if ResourceLoader.exists(path):
			var stream := load(path)
			if stream:
				_streams[key] = stream

	# Procedural fallback SFX for crisp combat & locomotion feedback
	_streams["jump"] = _generate_tone_wav(240.0, 520.0, 0.11, 0.35)
	_streams["double_jump"] = _generate_tone_wav(360.0, 740.0, 0.13, 0.35)
	_streams["slash"] = _generate_noise_sweep_wav(0.09, 0.38, 1200.0, 260.0)
	_streams["dash"] = _generate_noise_sweep_wav(0.14, 0.30, 800.0, 180.0)
	_streams["pogo"] = _generate_tone_wav(420.0, 880.0, 0.12, 0.40)
	_streams["focus_heal"] = _generate_tone_wav(330.0, 660.0, 0.25, 0.30)
	_streams["land"] = _generate_tone_wav(150.0, 70.0, 0.08, 0.30)
	_streams["ui_click"] = _generate_tone_wav(620.0, 780.0, 0.05, 0.25)


func has_stream(key: String) -> bool:
	return _streams.has(key)


func play_sfx(key: String, pitch_jitter: float = 0.05, volume_db: float = 0.0) -> AudioStreamPlayer:
	if not _streams.has(key) or _sfx_pool.is_empty():
		return null
	var player := _sfx_pool[_sfx_index]
	_sfx_index = (_sfx_index + 1) % _sfx_pool.size()
	player.stream = _streams[key]
	player.volume_db = volume_db
	player.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter) if pitch_jitter > 0.0 else 1.0
	player.play()
	return player


func play_bgm(key: String = "bgm_horror", volume_db: float = -12.0) -> void:
	if not _streams.has(key) or _bgm_player == null:
		return
	if _bgm_player.stream == _streams[key] and _bgm_player.playing:
		return
	_bgm_player.stream = _streams[key]
	_bgm_player.volume_db = volume_db
	_bgm_player.play()


func stop_bgm() -> void:
	if _bgm_player and _bgm_player.playing:
		_bgm_player.stop()


func set_bus_volume_linear(bus_name: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	var clamped := clampf(linear, 0.0, 1.0)
	AudioServer.set_bus_mute(idx, clamped <= 0.001)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(clamped, 0.0001)))


func get_bus_volume_linear(bus_name: String) -> float:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return 1.0
	if AudioServer.is_bus_mute(idx):
		return 0.0
	return clampf(db_to_linear(AudioServer.get_bus_volume_db(idx)), 0.0, 1.0)


func connect_player(player: Node) -> void:
	if player == null:
		return
	var id := player.get_instance_id()
	if _connected_players.has(id):
		return
	_connected_players[id] = true

	if player.has_signal("jumped"):
		player.jumped.connect(func(): play_sfx("jump"))
	if player.has_signal("double_jumped"):
		player.double_jumped.connect(func(): play_sfx("double_jump"))
	if player.has_signal("landed"):
		player.landed.connect(func(): play_sfx("land", 0.08, -4.0))
	if player.has_signal("dashed"):
		player.dashed.connect(func(_dir): play_sfx("dash"))
	if player.has_signal("attack_initiated"):
		player.attack_initiated.connect(func(_dir): play_sfx("slash"))
	if player.has_signal("pogo_bounced"):
		player.pogo_bounced.connect(func(): play_sfx("pogo"))
	if player.has_signal("player_damaged"):
		player.player_damaged.connect(func(_dmg, _hp): play_sfx("impact_hit"))
	if player.has_signal("player_died"):
		player.player_died.connect(func(): play_sfx("player_death", 0.02))
	if player.has_signal("focus_completed"):
		player.focus_completed.connect(func(): play_sfx("focus_heal", 0.02))


func _generate_tone_wav(start_freq: float, end_freq: float, duration: float, amp: float) -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(maxi(count - 1, 1))
		var freq := lerpf(start_freq, end_freq, t)
		var env := (1.0 - t) * minf(t * 15.0, 1.0)
		phase += TAU * freq / float(SAMPLE_RATE)
		var sample := int(clampf(sin(phase) * env * amp, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, sample)

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.data = data
	return wav


func _generate_noise_sweep_wav(duration: float, amp: float, start_cutoff: float, end_cutoff: float) -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	var prev := 0.0
	for i in range(count):
		var t := float(i) / float(maxi(count - 1, 1))
		var cutoff := lerpf(start_cutoff, end_cutoff, t)
		var alpha := clampf(cutoff / float(SAMPLE_RATE), 0.02, 0.95)
		var white := randf_range(-1.0, 1.0)
		prev = prev + alpha * (white - prev)
		var env := (1.0 - t) * minf(t * 18.0, 1.0)
		var sample := int(clampf(prev * env * amp * 2.2, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, sample)

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.data = data
	return wav
