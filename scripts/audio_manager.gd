class_name AudioManager
extends Node

const AUDIO_DIR: String = "res://assets/audio/"
const BGM_FILE: String = "bgm_overworld.wav"
const SFX_NAMES: Array[String] = [
	"step",
	"push",
	"goal_lock",
	"ice_slide",
	"warp",
	"gate_open",
	"bump",
	"undo",
	"victory",
	"ui_move",
	"ui_confirm",
	"switch_poke",
	"thunder",
	"flame",
	"vine",
	"water",
	"vault",
	"mega_push",
	"splash",
]
const SFX_POOL_SIZE: int = 8
const DEFAULT_REACTION_PITCH_JITTER: float = 0.04

var bgm_enabled: bool = true
var sfx_enabled: bool = true

var _bgm_stream: AudioStream = null
var _sfx_streams: Dictionary = {}
var _bgm_player: AudioStreamPlayer = null
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_cursor: int = 0
var _initialized: bool = false


func _ready() -> void:
	_ensure_initialized()


func _ensure_initialized() -> void:
	if _initialized:
		return
	_initialized = true

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.name = "BgmPlayer"
	_bgm_player.volume_db = -8.0
	add_child(_bgm_player)

	for i: int in range(SFX_POOL_SIZE):
		var player := AudioStreamPlayer.new()
		player.name = "SfxPlayer_%d" % i
		player.volume_db = -2.0
		add_child(player)
		_sfx_players.append(player)

	_bgm_stream = _load_audio_stream(AUDIO_DIR + BGM_FILE, true)
	if _bgm_stream != null and not (_bgm_stream is AudioStreamWAV):
		_bgm_player.finished.connect(_on_bgm_finished)

	for sfx_key: String in SFX_NAMES:
		var path: String = AUDIO_DIR + "sfx_" + sfx_key + ".wav"
		var stream: AudioStream = _load_audio_stream(path)
		if stream != null:
			_sfx_streams[sfx_key] = stream


func _load_audio_stream(path: String, loop: bool = false) -> AudioStream:
	if ResourceLoader.exists(path) and FileAccess.file_exists(path + ".import"):
		var loaded: Resource = ResourceLoader.load(path)
		if loaded is AudioStream:
			return _prepare_audio_stream(loaded as AudioStream, loop, true)

	var raw_stream: AudioStreamWAV = _load_wav_raw(path, loop)
	if raw_stream != null:
		return raw_stream

	if ResourceLoader.exists(path):
		var fallback_loaded: Resource = ResourceLoader.load(path)
		if fallback_loaded is AudioStream:
			return _prepare_audio_stream(fallback_loaded as AudioStream, loop, true)

	return null


func _prepare_audio_stream(stream: AudioStream, loop: bool, duplicate_if_mutated: bool) -> AudioStream:
	if loop and stream is AudioStreamWAV:
		var wav: AudioStreamWAV = (stream.duplicate() as AudioStreamWAV) if duplicate_if_mutated else (stream as AudioStreamWAV)
		if wav == null:
			wav = stream as AudioStreamWAV
		_enable_wav_loop(wav)
		return wav
	return stream


func _compute_wav_frame_count(wav: AudioStreamWAV) -> int:
	if wav == null:
		return 0
	var channels: int = 2 if wav.stereo else 1
	var bytes_per_sample: int = 0
	if wav.format == AudioStreamWAV.FORMAT_16_BITS:
		bytes_per_sample = 2
	elif wav.format == AudioStreamWAV.FORMAT_8_BITS:
		bytes_per_sample = 1
	if bytes_per_sample > 0 and not wav.data.is_empty():
		return int(wav.data.size() / (bytes_per_sample * channels))
	if wav.mix_rate > 0:
		return int(round(wav.get_length() * float(wav.mix_rate)))
	return 0


func _enable_wav_loop(wav: AudioStreamWAV) -> void:
	var total_frames: int = _compute_wav_frame_count(wav)
	if total_frames > 0:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = total_frames
	else:
		wav.loop_mode = AudioStreamWAV.LOOP_DISABLED


func _load_wav_raw(path: String, loop: bool = false) -> AudioStreamWAV:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		var abs_path: String = ProjectSettings.globalize_path(path)
		file = FileAccess.open(abs_path, FileAccess.READ)
	if file == null:
		return null

	var bytes: PackedByteArray = file.get_buffer(file.get_length())
	file.close()

	if bytes.size() < 44:
		return null

	var riff_tag: String = bytes.slice(0, 4).get_string_from_ascii()
	var wave_tag: String = bytes.slice(8, 12).get_string_from_ascii()
	if riff_tag != "RIFF" or wave_tag != "WAVE":
		return null

	var audio_format: int = 1
	var channels: int = 1
	var sample_rate: int = 44100
	var bits_per_sample: int = 16
	var pcm_data: PackedByteArray = PackedByteArray()

	var offset: int = 12
	while offset + 8 <= bytes.size():
		var chunk_id: String = bytes.slice(offset, offset + 4).get_string_from_ascii()
		var chunk_size: int = bytes.decode_u32(offset + 4)
		var data_start: int = offset + 8
		var data_end: int = mini(data_start + chunk_size, bytes.size())

		if chunk_id == "fmt " and chunk_size >= 16 and data_start + 16 <= bytes.size():
			audio_format = bytes.decode_u16(data_start)
			channels = bytes.decode_u16(data_start + 2)
			sample_rate = bytes.decode_u32(data_start + 4)
			bits_per_sample = bytes.decode_u16(data_start + 14)
		elif chunk_id == "data":
			pcm_data = bytes.slice(data_start, data_end)
			break

		var padded_size: int = chunk_size + (chunk_size % 2)
		offset = data_start + padded_size

	if audio_format != 1 or pcm_data.is_empty():
		return null

	var wav := AudioStreamWAV.new()
	wav.mix_rate = sample_rate
	wav.stereo = channels == 2
	if bits_per_sample == 16:
		wav.format = AudioStreamWAV.FORMAT_16_BITS
	elif bits_per_sample == 8:
		wav.format = AudioStreamWAV.FORMAT_8_BITS
	else:
		return null
	wav.data = pcm_data
	if loop:
		_enable_wav_loop(wav)
	else:
		wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
	return wav


func _on_bgm_finished() -> void:
	if _bgm_stream is AudioStreamWAV:
		return
	if bgm_enabled and _bgm_player != null and _bgm_stream != null:
		_bgm_player.play()


func play_bgm() -> void:
	_ensure_initialized()
	if not bgm_enabled or _bgm_stream == null or _bgm_player == null:
		return
	if not _bgm_player.is_inside_tree():
		return
	if _bgm_player.stream != _bgm_stream:
		_bgm_player.stream = _bgm_stream
	if not _bgm_player.playing:
		_bgm_player.play()


func stop_bgm() -> void:
	if _bgm_player != null and _bgm_player.playing:
		_bgm_player.stop()


func set_bgm_enabled(v: bool) -> void:
	bgm_enabled = v
	if bgm_enabled:
		play_bgm()
	else:
		stop_bgm()


func set_sfx_enabled(v: bool) -> void:
	sfx_enabled = v
	if not sfx_enabled:
		for player: AudioStreamPlayer in _sfx_players:
			if player.playing:
				player.stop()


func play_sfx(sfx_name: String, pitch_jitter: float = 0.0) -> void:
	_ensure_initialized()
	if not sfx_enabled or _sfx_players.is_empty():
		return

	var key: String = sfx_name
	if not _sfx_streams.has(key) and key.begins_with("sfx_"):
		key = key.substr(4)
	if not _sfx_streams.has(key):
		return

	var stream: AudioStream = _sfx_streams[key] as AudioStream
	if stream == null:
		return

	var chosen: AudioStreamPlayer = null
	for player: AudioStreamPlayer in _sfx_players:
		if not player.playing:
			chosen = player
			break
	if chosen == null:
		chosen = _sfx_players[_sfx_cursor]
		_sfx_cursor = (_sfx_cursor + 1) % _sfx_players.size()

	if not chosen.is_inside_tree():
		return
	chosen.stream = stream
	if pitch_jitter > 0.0:
		chosen.pitch_scale = maxf(0.1, 1.0 + randf_range(-pitch_jitter, pitch_jitter))
	else:
		chosen.pitch_scale = 1.0
	chosen.play()


func has_sfx(sfx_name: String) -> bool:
	_ensure_initialized()
	var key: String = sfx_name
	if not _sfx_streams.has(key) and key.begins_with("sfx_"):
		key = key.substr(4)
	return _sfx_streams.has(key)


func _map_reaction_tag_to_sfx(tag: String) -> Dictionary:
	if tag.begins_with("electric_"):
		return {"sfx": "thunder", "priority": 100}
	match tag:
		"thorn_chain_burn", "brazier_lit", "ignited_torch", "fire_brake_ice", "ice_melts_to_water":
			return {"sfx": "flame", "priority": 90}
		"berry_pp_refill":
			return {"sfx": "goal_lock", "priority": 84}
		"glaceon_ice_beam":
			return {"sfx": "ice_slide", "priority": 82}
		"squirtle_cool_lava", "ice_cools_lava", "squirtle_extinguish", "squirtle_puddle":
			return {"sfx": "water", "priority": 80}
		"gengar_shadow_phase":
			return {"sfx": "warp", "priority": 78}
		"mew_telekinetic_swap":
			return {"sfx": "warp", "priority": 77}
		"lucario_aura_push":
			return {"sfx": "mega_push", "priority": 76}
		"wood_bridge", "ice_bridge":
			return {"sfx": "splash", "priority": 75}
		"thin_ice_crack":
			return {"sfx": "splash", "priority": 74}
		"vine_pull_teammate":
			return {"sfx": "vine", "priority": 66}
		"vine_pull":
			return {"sfx": "vine", "priority": 65}
		"eevee_vault_teammate":
			return {"sfx": "vault", "priority": 62}
		"eevee_vault":
			return {"sfx": "vault", "priority": 60}
		"ledge_hop":
			return {"sfx": "vault", "priority": 58}
		"phase_gate_sync":
			return {"sfx": "gate_open", "priority": 55}
		"teammate_plate":
			return {"sfx": "gate_open", "priority": 52}
		"prism_refraction":
			return {"sfx": "warp", "priority": 50}
		"teammate_bumper":
			return {"sfx": "bump", "priority": 48}
		"squirtle_surf":
			return {"sfx": "splash", "priority": 40}
		"wind_metal_shield":
			return {"sfx": "bump", "priority": 20}
	if tag.begins_with("machop_"):
		return {"sfx": "mega_push", "priority": 70}
	return {}


func get_reaction_sfx_name(reactions: Array) -> String:
	var best_sfx: String = ""
	var best_priority: int = -1
	for tag_var: Variant in reactions:
		var tag: String = str(tag_var).strip_edges()
		if tag.is_empty():
			continue
		var entry: Dictionary = _map_reaction_tag_to_sfx(tag)
		if entry.is_empty():
			continue
		var prio: int = int(entry.get("priority", -1))
		if prio > best_priority:
			best_priority = prio
			best_sfx = str(entry.get("sfx", ""))
	return best_sfx


func play_reaction_sfx(reactions: Array, pitch_jitter: float = DEFAULT_REACTION_PITCH_JITTER) -> void:
	if reactions.is_empty():
		return
	var sfx_key: String = get_reaction_sfx_name(reactions)
	if sfx_key.is_empty():
		return
	play_sfx(sfx_key, pitch_jitter)
