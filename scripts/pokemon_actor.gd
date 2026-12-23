class_name PokemonActor
extends Node2D

## Full 8-direction PMDCollab sprite animator with smooth diagonal turning,
## exact 60Hz AnimData frame timing, dynamic emotes, auras, and pixel dust VFX.

enum Dir8 {
	DOWN = 0,
	DOWN_RIGHT = 1,
	RIGHT = 2,
	UP_RIGHT = 3,
	UP = 4,
	UP_LEFT = 5,
	LEFT = 6,
	DOWN_LEFT = 7,
}

const DIR8_NAMES_ZH: Array[String] = [
	"正面 (南)",
	"右前 (东南)",
	"右侧 (东)",
	"右后 (东北)",
	"背面 (北)",
	"左后 (西北)",
	"左侧 (西)",
	"左前 (西南)",
]

const ROSTER_PATH: String = "res://data/pokemon_roster.json"
const SHADOW_TEX_PATH: String = "assets/tiles/shadow_small.png"
const FRAME_TICK: float = 1.0 / 60.0

const ALL_ACTIONS: Array[String] = [
	"idle",
	"walk",
	"push",
	"charge",
	"bump",
	"victory",
	"rotate",
	"skill",
	"sleep",
	"wake",
	"eat",
	"pose",
	"leap",
	"swing",
	"double",
	"pull",
]

const ACTION_ALIASES: Dictionary = {
	"idle": "idle",
	"walk": "walk",
	"push": "push",
	"attack": "push",
	"charge": "charge",
	"bump": "bump",
	"hurt": "bump",
	"victory": "victory",
	"hop": "victory",
	"rotate": "rotate",
	"slide": "slide",
	"skill": "skill",
	"shoot": "skill",
	"strike": "skill",
	"cast": "skill",
	"sleep": "sleep",
	"eventsleep": "sleep",
	"nap": "sleep",
	"doze": "sleep",
	"wake": "wake",
	"wakeup": "wake",
	"wake_up": "wake",
	"eat": "eat",
	"berry": "eat",
	"pose": "pose",
	"hero": "pose",
	"leap": "leap",
	"leapforth": "leap",
	"leap_forth": "leap",
	"vault": "leap",
	"jump": "leap",
	"swing": "swing",
	"spin": "swing",
	"double": "double",
	"combo": "double",
	"pull": "pull",
	"vine": "pull",
	"tug": "pull",
}

const ACTION_TO_SHEET: Dictionary = {
	"idle": "Idle",
	"walk": "Walk",
	"push": "Attack",
	"charge": "Charge",
	"bump": "Hurt",
	"victory": "Hop",
	"rotate": "Rotate",
	"slide": "Charge",
	"skill": "Skill",
	"sleep": "Sleep",
	"wake": "Wake",
	"eat": "Eat",
	"pose": "Pose",
	"leap": "LeapForth",
	"swing": "Swing",
	"double": "Double",
	"pull": "Pull",
}

const ACTION_DEFAULT_LOOP: Dictionary = {
	"idle": true,
	"walk": true,
	"push": false,
	"charge": true,
	"bump": false,
	"victory": true,
	"rotate": true,
	"slide": true,
	"skill": false,
	"sleep": true,
	"wake": false,
	"eat": false,
	"pose": true,
	"leap": false,
	"swing": false,
	"double": false,
	"pull": false,
}

const ACTION_BASE_SPEED: Dictionary = {
	"idle": 1.0,
	"walk": 1.0,
	"push": 1.6,
	"charge": 1.0,
	"bump": 1.0,
	"victory": 1.0,
	"rotate": 1.0,
	"slide": 0.9,
	"skill": 1.15,
	"sleep": 0.85,
	"wake": 1.15,
	"eat": 1.1,
	"pose": 0.95,
	"leap": 1.25,
	"swing": 1.2,
	"double": 1.25,
	"pull": 1.2,
}

static var _roster_cache: Array = []
static var _roster_by_id: Dictionary = {}
static var _tex_cache: Dictionary = {}

# Actor state
var _pokemon_id: String = "0025"
var _pokemon_info: Dictionary = {}
var _accent_color: Color = Color(0.96, 0.77, 0.16, 1.0)
var _pixel_scale: float = 2.0

var _current_dir8: int = Dir8.DOWN
var _target_dir8: int = Dir8.DOWN
var _turn_queue: Array[int] = []
var _turn_timer: float = 0.0
var _turn_step_time: float = 0.04

var _current_action: String = "idle"
var _active_sheet_name: String = "Idle"
var _active_anim_data: Dictionary = {}
var _active_sheet_tex: Texture2D = null
var _durations: Array[int] = [10]
var _frame_width: int = 32
var _frame_height: int = 40
var _frame_cols: int = 1
var _frame_rows: int = 8
var _hit_frame: int = -1
var _frame_index: int = 0
var _frame_elapsed: float = 0.0
var _looping: bool = true
var _speed_scale: float = 1.0
var _action_elapsed: float = 0.0
var _bump_recoil_timer: float = 0.0
var _push_burst_fired: bool = false
var _is_surfing: bool = false
var _surf_time: float = 0.0
var _terrain_tile: String = "."
var _terrain_wind_dir: Vector2i = Vector2i.ZERO
var _water_mat: ShaderMaterial = null

# Organic idle personality & parked squad teammate mode
var idle_personality_enabled: bool = false
var is_parked_teammate: bool = false
var _parked_slot_index: int = -1
var _idle_personality_timer: float = 0.0
var _idle_next_trigger: float = 14.0
var _auto_idle_anim: bool = false
var _auto_pose_timer: float = 0.0

const _WATER_SUBMERGE_SHADER_CODE: String = """
shader_type canvas_item;
uniform float submerge = 0.0;
uniform float water_line_y = 2.0;
uniform float wave_time = 0.0;
varying vec2 v_local_px;

void vertex() {
	v_local_px = VERTEX;
}

void fragment() {
	vec4 col = texture(TEXTURE, UV) * COLOR;
	if (submerge > 0.5 && col.a > 0.05) {
		float wave = sin(v_local_px.x * 0.52 + wave_time * 5.4) * 1.15;
		float wl = water_line_y + wave;
		if (v_local_px.y > wl + 1.35) {
			vec3 deep = mix(col.rgb * 0.42, vec3(0.08, 0.46, 0.82), 0.72);
			float depth_fade = clamp(0.46 - (v_local_px.y - (wl + 1.35)) * 0.055, 0.14, 0.46);
			col = vec4(deep, col.a * depth_fade);
		} else if (v_local_px.y >= wl - 0.85) {
			col = vec4(mix(col.rgb, vec3(0.90, 0.99, 1.0), 0.80), col.a);
		}
	}
	COLOR = col;
}
"""

# Visual child nodes
var _nodes_ready: bool = false
var _dust_layer: _DustPuffLayer = null
var _terrain_back_layer: _ActorTerrainBackLayer = null
var _shadow_sprite: Sprite2D = null
var _main_sprite: Sprite2D = null
var _atlas_tex: AtlasTexture = null
var _fx_overlay: _ActorFxOverlay = null


# =============================================================================
# STATIC HELPERS (ROSTER, TEXTURE LOADER, DIRECTION MATH)
# =============================================================================

static func load_roster() -> Array:
	if not _roster_cache.is_empty():
		return _roster_cache

	var json_text: String = ""
	if FileAccess.file_exists(ROSTER_PATH):
		var f: FileAccess = FileAccess.open(ROSTER_PATH, FileAccess.READ)
		if f != null:
			json_text = f.get_as_text()
			f.close()
	else:
		var abs_path: String = ProjectSettings.globalize_path(ROSTER_PATH)
		if FileAccess.file_exists(abs_path):
			var f2: FileAccess = FileAccess.open(abs_path, FileAccess.READ)
			if f2 != null:
				json_text = f2.get_as_text()
				f2.close()

	if json_text.is_empty():
		push_warning("PokemonActor: Failed to read roster at %s" % ROSTER_PATH)
		return _roster_cache

	var parsed: Variant = JSON.parse_string(json_text)
	if parsed is Dictionary:
		var raw_list: Variant = (parsed as Dictionary).get("pokemon", [])
		if raw_list is Array:
			_roster_cache = raw_list as Array
			_roster_by_id.clear()
			for entry in _roster_cache:
				if entry is Dictionary:
					var pid: String = str((entry as Dictionary).get("id", ""))
					if not pid.is_empty():
						_roster_by_id[pid] = entry
	return _roster_cache


static func get_pokemon_info(pokemon_id: String) -> Dictionary:
	load_roster()
	if _roster_by_id.has(pokemon_id):
		return _roster_by_id[pokemon_id] as Dictionary
	if not _roster_cache.is_empty() and _roster_cache[0] is Dictionary:
		return _roster_cache[0] as Dictionary
	return {}


static func get_pokemon_skill_info(pokemon_id: String) -> Dictionary:
	var info: Dictionary = get_pokemon_info(pokemon_id)
	return {
		"skill_name_zh": str(info.get("skill_name_zh", "")),
		"skill_short_zh": str(info.get("skill_short_zh", "")),
		"skill_desc_zh": str(info.get("skill_desc_zh", "")),
		"type": str(info.get("type", "")),
		"accent": str(info.get("accent", "#F5C428")),
	}


static func load_tex(rel_path: String) -> Texture2D:
	if rel_path.is_empty():
		return null

	var normalized: String = rel_path.replace("\\", "/")
	var res_path: String = normalized
	if not res_path.begins_with("res://") and not res_path.begins_with("user://"):
		if res_path.begins_with("/"):
			res_path = "res://" + res_path.trim_prefix("/")
		else:
			res_path = "res://" + res_path

	if _tex_cache.has(res_path):
		return _tex_cache[res_path] as Texture2D

	# 1. Try Godot's ResourceLoader when imported resource exists.
	if ResourceLoader.exists(res_path):
		var loaded: Resource = ResourceLoader.load(res_path)
		if loaded is Texture2D:
			_tex_cache[res_path] = loaded
			return loaded as Texture2D

	# 2. Fallback to direct Image.load_from_file for crisp unimported PNGs.
	var abs_path: String = ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var img: Image = Image.load_from_file(abs_path)
		if img != null and not img.is_empty():
			var tex: ImageTexture = ImageTexture.create_from_image(img)
			_tex_cache[res_path] = tex
			return tex

	# 3. Last fallback: try raw path directly if caller passed an absolute path.
	if FileAccess.file_exists(normalized):
		var img2: Image = Image.load_from_file(normalized)
		if img2 != null and not img2.is_empty():
			var tex2: ImageTexture = ImageTexture.create_from_image(img2)
			_tex_cache[res_path] = tex2
			return tex2

	return null


static func get_portrait_texture(pokemon_id: String, emotion: String = "Normal") -> Texture2D:
	var info: Dictionary = get_pokemon_info(pokemon_id)
	var portraits: Variant = info.get("portraits", {})
	if portraits is Dictionary:
		var pdict: Dictionary = portraits as Dictionary
		var entry: Variant = pdict.get(emotion, pdict.get("Normal", null))
		if entry is Dictionary:
			var file_path: String = str((entry as Dictionary).get("file", ""))
			if not file_path.is_empty():
				var tex: Texture2D = load_tex(file_path)
				if tex != null:
					return tex
	var fallback_path: String = "assets/pokemon/%s/portrait/%s.png" % [pokemon_id, emotion]
	var fallback_tex: Texture2D = load_tex(fallback_path)
	if fallback_tex != null:
		return fallback_tex
	if emotion != "Normal":
		return load_tex("assets/pokemon/%s/portrait/Normal.png" % pokemon_id)
	return null


static func cardinal_to_dir8(dir_vec: Vector2i) -> int:
	var sx: int = clampi(dir_vec.x, -1, 1)
	var sy: int = clampi(dir_vec.y, -1, 1)
	if sx == 0 and sy > 0:
		return Dir8.DOWN
	if sx > 0 and sy > 0:
		return Dir8.DOWN_RIGHT
	if sx > 0 and sy == 0:
		return Dir8.RIGHT
	if sx > 0 and sy < 0:
		return Dir8.UP_RIGHT
	if sx == 0 and sy < 0:
		return Dir8.UP
	if sx < 0 and sy < 0:
		return Dir8.UP_LEFT
	if sx < 0 and sy == 0:
		return Dir8.LEFT
	if sx < 0 and sy > 0:
		return Dir8.DOWN_LEFT
	return Dir8.DOWN


static func dir8_to_vec(dir8: int) -> Vector2:
	match posmod(dir8, 8):
		Dir8.DOWN:
			return Vector2(0.0, 1.0)
		Dir8.DOWN_RIGHT:
			return Vector2(1.0, 1.0).normalized()
		Dir8.RIGHT:
			return Vector2(1.0, 0.0)
		Dir8.UP_RIGHT:
			return Vector2(1.0, -1.0).normalized()
		Dir8.UP:
			return Vector2(0.0, -1.0)
		Dir8.UP_LEFT:
			return Vector2(-1.0, -1.0).normalized()
		Dir8.LEFT:
			return Vector2(-1.0, 0.0)
		Dir8.DOWN_LEFT:
			return Vector2(-1.0, 1.0).normalized()
	return Vector2(0.0, 1.0)


# =============================================================================
# LIFECYCLE & SETUP
# =============================================================================

func _ready() -> void:
	_ensure_nodes()
	if _pokemon_info.is_empty():
		setup(_pokemon_id, _pixel_scale)


func _ensure_nodes() -> void:
	if _nodes_ready:
		return
	_nodes_ready = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	_dust_layer = _DustPuffLayer.new()
	_dust_layer.name = "DustLayer"
	_dust_layer.z_index = -3
	_dust_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_dust_layer)

	_shadow_sprite = Sprite2D.new()
	_shadow_sprite.name = "ShadowSprite"
	_shadow_sprite.centered = true
	_shadow_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_shadow_sprite.z_index = -2
	_shadow_sprite.modulate = Color(0.06, 0.07, 0.14, 0.56)
	var shadow_tex: Texture2D = load_tex(SHADOW_TEX_PATH)
	if shadow_tex != null:
		_shadow_sprite.texture = shadow_tex
	add_child(_shadow_sprite)

	_terrain_back_layer = _ActorTerrainBackLayer.new()
	_terrain_back_layer.name = "TerrainBackLayer"
	_terrain_back_layer.z_index = -1
	_terrain_back_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_terrain_back_layer)

	_atlas_tex = AtlasTexture.new()
	_atlas_tex.filter_clip = true

	var water_shader := Shader.new()
	water_shader.code = _WATER_SUBMERGE_SHADER_CODE
	_water_mat = ShaderMaterial.new()
	_water_mat.shader = water_shader
	_water_mat.set_shader_parameter("submerge", 0.0)
	_water_mat.set_shader_parameter("water_line_y", 2.0)
	_water_mat.set_shader_parameter("wave_time", 0.0)

	_main_sprite = Sprite2D.new()
	_main_sprite.name = "MainSprite"
	_main_sprite.centered = true
	_main_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_main_sprite.z_index = 0
	_main_sprite.texture = _atlas_tex
	_main_sprite.material = _water_mat
	add_child(_main_sprite)

	_fx_overlay = _ActorFxOverlay.new()
	_fx_overlay.name = "FxOverlay"
	_fx_overlay.z_index = 2
	_fx_overlay.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_fx_overlay)


func setup(pokemon_id: String, pixel_scale: float = 2.0) -> void:
	_ensure_nodes()
	_pixel_scale = maxf(0.25, pixel_scale)

	var info: Dictionary = get_pokemon_info(pokemon_id)
	if info.is_empty():
		_pokemon_id = pokemon_id
		_pokemon_info = {}
		_accent_color = Color(0.96, 0.77, 0.16, 1.0)
	else:
		_pokemon_info = info
		_pokemon_id = str(info.get("id", pokemon_id))
		var accent_hex: String = str(info.get("accent", "#F5C428"))
		_accent_color = Color.from_string(accent_hex, Color(0.96, 0.77, 0.16, 1.0))

	_main_sprite.scale = Vector2(_pixel_scale, _pixel_scale)
	var shadow_size: float = float(_pokemon_info.get("ShadowSize", 1))
	var shadow_mul: float = (0.72 + shadow_size * 0.16) * (_pixel_scale * 0.5)
	_shadow_sprite.scale = Vector2(shadow_mul, shadow_mul * 0.85)
	_shadow_sprite.position = Vector2(0.0, 9.0 * _pixel_scale)
	if _terrain_back_layer != null:
		_terrain_back_layer.set_actor_info(_pokemon_id, _pixel_scale, _accent_color)
		_terrain_back_layer.set_parked_state(is_parked_teammate, _parked_slot_index)
	_fx_overlay.set_visual_scale(_pixel_scale, _accent_color)
	_fx_overlay.set_pokemon_id(_pokemon_id)
	_fx_overlay.set_parked_badge(is_parked_teammate, _parked_slot_index)
	_fx_overlay.set_sleeping(_current_action == "sleep")
	_reset_idle_personality_timer()

	_load_action_sheet(_current_action)
	_update_atlas_region()


# =============================================================================
# PUBLIC CONTROLS & QUERIES
# =============================================================================

func set_facing_dir8(dir8: int, smooth_turn: bool = true) -> void:
	var target: int = posmod(dir8, 8)
	var changed: bool = (target != _target_dir8 or target != _current_dir8)
	_target_dir8 = target

	if changed and idle_personality_enabled and not is_parked_teammate:
		notify_player_activity()

	if not smooth_turn or target == _current_dir8:
		_turn_queue.clear()
		_turn_timer = 0.0
		_current_dir8 = target
		_update_atlas_region()
		return

	var cw_steps: int = posmod(target - _current_dir8, 8)
	var ccw_steps: int = posmod(_current_dir8 - target, 8)
	var step_dir: int = 1 if cw_steps <= ccw_steps else -1
	var total_steps: int = mini(cw_steps, ccw_steps)

	_turn_queue.clear()
	var cursor: int = _current_dir8
	for _i in range(total_steps):
		cursor = posmod(cursor + step_dir, 8)
		_turn_queue.append(cursor)

	if total_steps == 1:
		# Single 45-degree step: snap immediately for crisp diagonal feedback.
		_current_dir8 = _turn_queue.pop_front()
		_turn_timer = 0.0
		_update_atlas_region()
	else:
		# 90-degree (2 steps): show intermediate diagonal immediately for 0.04s.
		# 135-degree (3 steps): 0.03s per intermediate step.
		# 180-degree (4 steps): sweeps 3 intermediate angles in ~0.09s total.
		if total_steps == 2:
			_turn_step_time = 0.04
		elif total_steps == 3:
			_turn_step_time = 0.03
		else:
			_turn_step_time = 0.03
		_current_dir8 = _turn_queue.pop_front()
		_turn_timer = _turn_step_time
		_update_atlas_region()


func set_facing_cardinal(dir_vec: Vector2i, smooth_turn: bool = true) -> void:
	set_facing_dir8(cardinal_to_dir8(dir_vec), smooth_turn)


func play_action(action_name: String, loop_override: int = -1, speed_scale: float = 1.0) -> void:
	_play_action_internal(action_name, loop_override, speed_scale, false)


func _play_action_internal(action_name: String, loop_override: int, speed_scale: float, is_auto_idle: bool) -> void:
	_ensure_nodes()
	var key: String = action_name.strip_edges().to_lower()
	var normalized: String = str(ACTION_ALIASES.get(key, "idle"))

	if not is_auto_idle:
		_reset_idle_personality_timer()
	else:
		_auto_idle_anim = true

	_current_action = normalized
	_action_elapsed = 0.0
	_frame_index = 0
	_frame_elapsed = 0.0
	_push_burst_fired = false

	var base_speed: float = float(ACTION_BASE_SPEED.get(normalized, 1.0))
	if normalized in ["push", "skill", "leap", "swing", "double", "pull"] and loop_override == 1:
		# Showcase mode: play action animations at natural crisp speed so every frame shines.
		base_speed = 1.0
	_speed_scale = maxf(0.1, speed_scale) * base_speed

	if loop_override == 1:
		_looping = true
	elif loop_override == 0:
		_looping = false
	else:
		_looping = bool(ACTION_DEFAULT_LOOP.get(normalized, true))

	_load_action_sheet(normalized)
	_update_atlas_region()

	# Trigger signature action FX & pose nuances.
	_fx_overlay.set_continuous_mode("", Vector2.ZERO)
	_fx_overlay.set_sleeping(normalized == "sleep")
	if normalized != "bump":
		_bump_recoil_timer = 0.0
		_main_sprite.modulate = Color.WHITE

	if normalized == "bump":
		_bump_recoil_timer = 0.24
		show_emote("bump")
	elif normalized == "push":
		_fx_overlay.trigger_push_ring(dir8_to_vec(_target_dir8))
		_push_burst_fired = true
	elif normalized == "victory":
		show_emote("victory")
	elif normalized == "eat" and not _looping:
		show_emote("berry")
	elif normalized == "slide":
		_fx_overlay.set_continuous_mode("slide", dir8_to_vec(_target_dir8))
	elif normalized == "charge":
		_fx_overlay.set_continuous_mode("charge", dir8_to_vec(_target_dir8))

	if _terrain_back_layer != null:
		_terrain_back_layer.set_motion_state(_current_action, dir8_to_vec(_current_dir8))


func _reset_idle_personality_timer() -> void:
	_idle_personality_timer = 0.0
	_auto_idle_anim = false
	_auto_pose_timer = 0.0
	if is_parked_teammate:
		_idle_next_trigger = randf_range(6.0, 9.0)
	else:
		_idle_next_trigger = randf_range(13.0, 15.5)


func set_parked_mode(parked: bool, slot_index: int = -1) -> void:
	_ensure_nodes()
	var was_parked: bool = is_parked_teammate
	is_parked_teammate = parked
	_parked_slot_index = slot_index if parked else -1

	if _terrain_back_layer != null:
		_terrain_back_layer.set_parked_state(is_parked_teammate, _parked_slot_index)
	if _fx_overlay != null:
		_fx_overlay.set_parked_badge(is_parked_teammate, _parked_slot_index)

	if was_parked and not parked:
		if _current_action == "sleep":
			wake_up()
		else:
			_reset_idle_personality_timer()
	elif not was_parked and parked:
		_reset_idle_personality_timer()


func wake_up() -> void:
	_ensure_nodes()
	var was_sleeping: bool = (_current_action == "sleep")
	var was_auto_pose: bool = (_auto_idle_anim and _current_action == "pose")
	_reset_idle_personality_timer()
	if was_sleeping:
		_play_action_internal("wake", 0, 1.0, false)
	elif was_auto_pose:
		_play_action_internal("idle", -1, 1.0, false)


func notify_player_activity() -> void:
	if _auto_idle_anim and (_current_action == "sleep" or _current_action == "pose"):
		_play_action_internal("idle", -1, 1.0, false)
	else:
		_idle_personality_timer = 0.0


func reset_transient_fx() -> void:
	_ensure_nodes()
	_turn_queue.clear()
	_turn_timer = 0.0
	_current_dir8 = _target_dir8
	_bump_recoil_timer = 0.0
	_main_sprite.modulate = Color.WHITE
	_main_sprite.rotation = 0.0
	if _fx_overlay != null:
		_fx_overlay.clear_all()
		_fx_overlay.set_sleeping(_current_action == "sleep")
	_update_atlas_region()


func get_current_dir8() -> int:
	return _current_dir8


func get_target_dir8() -> int:
	return _target_dir8


func get_current_action() -> String:
	return _current_action


func get_pokemon_id() -> String:
	return _pokemon_id


func is_parked() -> bool:
	return is_parked_teammate


func get_parked_slot_index() -> int:
	return _parked_slot_index


func get_active_sheet_name() -> String:
	return _active_sheet_name


func get_active_sheet_texture() -> Texture2D:
	return _active_sheet_tex


func get_active_atlas_region() -> Rect2:
	if _atlas_tex == null:
		return Rect2()
	return _atlas_tex.region


func get_frame_rows() -> int:
	return _frame_rows


func get_frame_cols() -> int:
	return _frame_cols


func show_emote(emote_type: String) -> void:
	_ensure_nodes()
	if _fx_overlay != null:
		_fx_overlay.show_emote(emote_type)


func set_surfing(surfing: bool) -> void:
	_ensure_nodes()
	_is_surfing = surfing
	if surfing:
		_terrain_tile = "W"
		_terrain_wind_dir = Vector2i.ZERO
	elif _terrain_tile == "W":
		_terrain_tile = "."
	_sync_terrain_layers()


func set_terrain_context(tile_char: String, wind_dir: Vector2i = Vector2i.ZERO) -> void:
	_ensure_nodes()
	var clean_tile: String = tile_char if not tile_char.is_empty() else "."
	_terrain_tile = clean_tile
	_terrain_wind_dir = wind_dir
	_is_surfing = (clean_tile == "W")
	_sync_terrain_layers()


func _sync_terrain_layers() -> void:
	if _water_mat != null:
		_water_mat.set_shader_parameter("submerge", 1.0 if _is_surfing else 0.0)
	if _terrain_back_layer != null:
		_terrain_back_layer.set_terrain(_terrain_tile, _terrain_wind_dir, _current_action)
	if _fx_overlay != null:
		_fx_overlay.set_surfing(_is_surfing)
		_fx_overlay.set_terrain(_terrain_tile, _terrain_wind_dir)


func is_surfing() -> bool:
	return _is_surfing


func trigger_skill_aura(element_color: Color = Color(1.0, 0.85, 0.3, 1.0)) -> void:
	_ensure_nodes()
	if _fx_overlay != null:
		_fx_overlay.trigger_skill_aura(element_color)


func spawn_dust(dir_vec: Vector2i, heavy: bool = false) -> void:
	_ensure_nodes()
	if _dust_layer == null:
		return
	var move_dir: Vector2 = Vector2(dir_vec)
	if move_dir.length_squared() < 0.01:
		move_dir = dir8_to_vec(_current_dir8)
	else:
		move_dir = move_dir.normalized()

	var is_frost: bool = (_current_action == "slide")
	_dust_layer.spawn_puffs(-move_dir, heavy, _pixel_scale, is_frost)


# =============================================================================
# PROCESS LOOP (SMOOTH TURNING, EXACT 60HZ ANIMATION, MICRO POSE POLISH)
# =============================================================================

func _process(delta: float) -> void:
	if not _nodes_ready:
		return

	# 1. Advance smooth 8-direction turning queue.
	if not _turn_queue.is_empty():
		_turn_timer -= delta
		while _turn_timer <= 0.0 and not _turn_queue.is_empty():
			_current_dir8 = _turn_queue.pop_front()
			_update_atlas_region()
			if not _turn_queue.is_empty():
				_turn_timer += _turn_step_time
			else:
				_turn_timer = 0.0

	# 2. Advance exact AnimData.xml frame durations (1 unit = 1/60s).
	_action_elapsed += delta
	_surf_time += delta
	if not _durations.is_empty():
		_frame_elapsed += delta * _speed_scale
		var guard: int = 0
		while guard < 16:
			guard += 1
			var idx: int = clampi(_frame_index, 0, _durations.size() - 1)
			var frame_ticks: int = maxi(1, _durations[idx])
			var frame_dur: float = float(frame_ticks) * FRAME_TICK
			if _frame_elapsed < frame_dur:
				break
			_frame_elapsed -= frame_dur
			_frame_index += 1

			# Trigger push shockwave on HitFrame if defined and looping in showcase.
			if _current_action == "push" and _hit_frame >= 0 and _frame_index == _hit_frame:
				if not _push_burst_fired or _looping:
					_fx_overlay.trigger_push_ring(dir8_to_vec(_current_dir8))
					_push_burst_fired = true
			elif _current_action == "skill" and _looping and _hit_frame >= 0 and _frame_index == _hit_frame:
				_fx_overlay.trigger_skill_aura(_accent_color)

			if _frame_index >= _durations.size():
				if _looping:
					_frame_index = 0
					_push_burst_fired = false
				else:
					play_action("idle", -1, 1.0)
					break
		_update_atlas_region()

	# 2.5. Lively organic idle personality (active & parked gameplay actors).
	if idle_personality_enabled and not _is_surfing:
		if _current_action == "idle":
			_idle_personality_timer += delta
			if _idle_personality_timer >= _idle_next_trigger:
				if is_parked_teammate:
					_play_action_internal("sleep", 1, 1.0, true)
				else:
					if randf() < 0.60:
						_play_action_internal("pose", 1, 1.0, true)
						_auto_pose_timer = randf_range(2.6, 3.8)
					else:
						_play_action_internal("sleep", 1, 1.0, true)
		elif _auto_idle_anim and _current_action == "pose":
			_auto_pose_timer -= delta
			if _auto_pose_timer <= 0.0:
				_play_action_internal("idle", -1, 1.0, false)

	# 3. Micro pose offsets, shadow squash, and action tint polish.
	_update_pose_effects(delta)


func _update_pose_effects(delta: float) -> void:
	var base_offset: Vector2 = Vector2(0.0, -3.0 * _pixel_scale)
	var sprite_rot: float = 0.0
	var sprite_mod: Color = Color.WHITE
	var shadow_scale_mul: float = 1.0

	if _current_action == "push":
		var fcount: float = maxf(1.0, float(_durations.size()))
		var progress: float = clampf(float(_frame_index) / fcount, 0.0, 1.0)
		var lunge: float = sin(progress * PI) * 4.5 * _pixel_scale
		base_offset += dir8_to_vec(_current_dir8) * lunge
		shadow_scale_mul = 1.0 + sin(progress * PI) * 0.08
	elif _current_action == "skill":
		var fcount_s: float = maxf(1.0, float(_durations.size()))
		var progress_s: float = clampf(float(_frame_index) / fcount_s, 0.0, 1.0)
		var pulse_s: float = sin(progress_s * PI)
		base_offset += dir8_to_vec(_current_dir8) * (pulse_s * 2.5 * _pixel_scale)
		sprite_mod = Color.WHITE.lerp(_accent_color.lightened(0.55), pulse_s * 0.25)
		shadow_scale_mul = 1.0 + pulse_s * 0.10
	elif _current_action == "bump" or _bump_recoil_timer > 0.0:
		_bump_recoil_timer = maxf(0.0, _bump_recoil_timer - delta)
		var t: float = _bump_recoil_timer / 0.24
		var recoil: float = sin(t * PI) * 5.0 * _pixel_scale
		base_offset -= dir8_to_vec(_current_dir8) * recoil
		var shake_x: float = sin(_action_elapsed * 65.0) * 1.5 * _pixel_scale * t
		base_offset.x += shake_x
		sprite_mod = Color.WHITE.lerp(Color(1.0, 0.72, 0.72, 1.0), t * 0.65)
	elif _current_action == "charge":
		base_offset.x += sin(_action_elapsed * 55.0) * 0.8 * _pixel_scale
		shadow_scale_mul = 1.04 + sin(_action_elapsed * 14.0) * 0.06
		_fx_overlay.set_continuous_mode("charge", dir8_to_vec(_current_dir8))
	elif _current_action == "slide":
		var vec: Vector2 = dir8_to_vec(_current_dir8)
		sprite_rot = vec.x * 0.075
		base_offset.y -= 1.0 * _pixel_scale
		_fx_overlay.set_continuous_mode("slide", vec)
	elif _current_action == "victory":
		var fcount2: float = maxf(1.0, float(_durations.size()))
		var hp: float = clampf(float(_frame_index) / fcount2, 0.0, 1.0)
		shadow_scale_mul = 1.0 - sin(hp * PI) * 0.26
	elif _current_action == "sleep":
		var breath: float = sin(_action_elapsed * 2.4)
		base_offset.y += (1.8 + breath * 0.45) * _pixel_scale
		shadow_scale_mul = 1.05 + breath * 0.04
	elif _current_action == "wake":
		var fcount_w: float = maxf(1.0, float(_durations.size()))
		var wp: float = clampf(float(_frame_index) / fcount_w, 0.0, 1.0)
		var startle: float = sin(minf(1.0, wp * 2.2) * PI)
		base_offset.y -= startle * 2.8 * _pixel_scale
		shadow_scale_mul = 1.0 - startle * 0.14
	elif _current_action == "eat":
		var munch: float = absf(sin(_action_elapsed * 12.0))
		base_offset.y += munch * 0.9 * _pixel_scale
		shadow_scale_mul = 1.0 + munch * 0.04
	elif _current_action == "pose":
		var glow_p: float = 0.5 + 0.5 * sin(_action_elapsed * 4.5)
		base_offset.y -= (0.6 + glow_p * 0.4) * _pixel_scale
		shadow_scale_mul = 1.02 + glow_p * 0.05
	elif _current_action == "leap":
		var fcount_l: float = maxf(1.0, float(_durations.size()))
		var lp: float = clampf(float(_frame_index) / fcount_l, 0.0, 1.0)
		var arc: float = sin(lp * PI)
		base_offset.y -= arc * 5.0 * _pixel_scale
		base_offset += dir8_to_vec(_current_dir8) * (arc * 3.0 * _pixel_scale)
		shadow_scale_mul = 1.0 - arc * 0.28
	elif _current_action == "swing":
		var fcount_sw: float = maxf(1.0, float(_durations.size()))
		var swp: float = clampf(float(_frame_index) / fcount_sw, 0.0, 1.0)
		var sw_pulse: float = sin(swp * PI)
		base_offset += dir8_to_vec(_current_dir8) * (sw_pulse * 2.6 * _pixel_scale)
		shadow_scale_mul = 1.0 + sw_pulse * 0.08
	elif _current_action == "double":
		var fcount_db: float = maxf(1.0, float(_durations.size()))
		var dbp: float = clampf(float(_frame_index) / fcount_db, 0.0, 1.0)
		var db_pulse: float = absf(sin(dbp * TAU))
		base_offset += dir8_to_vec(_current_dir8) * (db_pulse * 2.8 * _pixel_scale)
		shadow_scale_mul = 1.0 + db_pulse * 0.08
	elif _current_action == "pull":
		var fcount_pl: float = maxf(1.0, float(_durations.size()))
		var plp: float = clampf(float(_frame_index) / fcount_pl, 0.0, 1.0)
		var tug: float = sin(plp * PI)
		base_offset -= dir8_to_vec(_current_dir8) * (tug * 3.0 * _pixel_scale)
		shadow_scale_mul = 1.0 + tug * 0.06

	if _is_surfing:
		# Squirtle half-submerged in water with gentle buoyant bobbing and crisp waterline shader
		base_offset.y += (3.8 + sin(_surf_time * 4.4) * 1.25) * _pixel_scale
		_shadow_sprite.visible = false
		if _water_mat != null:
			_water_mat.set_shader_parameter("submerge", 1.0)
			_water_mat.set_shader_parameter("water_line_y", float(_frame_height) * 0.065)
			_water_mat.set_shader_parameter("wave_time", _surf_time)
	else:
		_shadow_sprite.visible = true
		_shadow_sprite.modulate = Color(0.06, 0.07, 0.14, 0.56)
		if _water_mat != null:
			_water_mat.set_shader_parameter("submerge", 0.0)
		if _terrain_tile == "=":
			# Subtle floating wood-bridge bobbing
			base_offset.y += sin(_surf_time * 3.1) * 0.65 * _pixel_scale
		elif _terrain_wind_dir != Vector2i.ZERO and _pokemon_id != "0066":
			# Light tilt in strong wind (Machop stands rock-steady!)
			sprite_rot += float(_terrain_wind_dir.x) * 0.055
		# Mew gentle psychic hovering bob
		if _pokemon_id == "0151" and _current_action != "sleep":
			var hover_wave: float = sin(_surf_time * 3.2)
			base_offset.y += (-2.2 + hover_wave * 1.45) * _pixel_scale
			shadow_scale_mul *= (0.84 - hover_wave * 0.08)

	if is_parked_teammate:
		sprite_mod = sprite_mod * Color(0.86, 0.88, 0.94, 1.0)

	if _terrain_back_layer != null:
		_terrain_back_layer.set_motion_state(_current_action, dir8_to_vec(_current_dir8))

	_main_sprite.position = base_offset
	_main_sprite.rotation = sprite_rot
	_main_sprite.modulate = sprite_mod

	var shadow_size: float = float(_pokemon_info.get("ShadowSize", 1))
	var base_s: float = (0.72 + shadow_size * 0.16) * (_pixel_scale * 0.5)
	_shadow_sprite.scale = Vector2(base_s * shadow_scale_mul, base_s * 0.85 * shadow_scale_mul)


# =============================================================================
# SHEET LOADING & ATLAS SLICING
# =============================================================================

func _load_action_sheet(action_name: String) -> void:
	var sheet_name: String = str(ACTION_TO_SHEET.get(action_name, "Idle"))
	var anims_var: Variant = _pokemon_info.get("animations", {})
	var anims: Dictionary = anims_var if anims_var is Dictionary else {}
	var data_var: Variant = null
	var resolved_sheet: String = sheet_name

	if sheet_name == "Skill":
		for candidate in ["Skill", "Shoot", "Strike", "Attack", "Idle", "Walk"]:
			if anims.has(candidate) and anims[candidate] is Dictionary:
				resolved_sheet = candidate
				data_var = anims[candidate]
				break
	elif sheet_name == "Sleep":
		for candidate in ["Sleep", "EventSleep", "Idle", "Walk"]:
			if anims.has(candidate) and anims[candidate] is Dictionary:
				resolved_sheet = candidate
				data_var = anims[candidate]
				break
	else:
		if anims.has(sheet_name) and anims[sheet_name] is Dictionary:
			data_var = anims[sheet_name]
		elif anims.has("Idle") and anims["Idle"] is Dictionary:
			resolved_sheet = "Idle"
			data_var = anims["Idle"]
		elif anims.has("Walk") and anims["Walk"] is Dictionary:
			resolved_sheet = "Walk"
			data_var = anims["Walk"]

	_active_sheet_name = resolved_sheet
	_active_anim_data = data_var if data_var is Dictionary else {}

	var file_path: String = str(_active_anim_data.get("file", ""))
	if file_path.is_empty():
		file_path = "assets/pokemon/%s/%s-Anim.png" % [_pokemon_id, resolved_sheet]

	_active_sheet_tex = load_tex(file_path)
	if _active_sheet_tex == null and sheet_name == "Skill":
		for fallback_sheet in ["Shoot", "Strike", "Attack", "Idle"]:
			_active_sheet_tex = load_tex("assets/pokemon/%s/%s-Anim.png" % [_pokemon_id, fallback_sheet])
			if _active_sheet_tex != null:
				break
	elif _active_sheet_tex == null and sheet_name == "Sleep":
		for fallback_sheet in ["EventSleep", "Idle"]:
			_active_sheet_tex = load_tex("assets/pokemon/%s/%s-Anim.png" % [_pokemon_id, fallback_sheet])
			if _active_sheet_tex != null:
				break
	elif _active_sheet_tex == null and resolved_sheet != "Idle":
		_active_sheet_tex = load_tex("assets/pokemon/%s/Idle-Anim.png" % _pokemon_id)

	_frame_width = maxi(1, int(_active_anim_data.get("FrameWidth", 32)))
	_frame_height = maxi(1, int(_active_anim_data.get("FrameHeight", 40)))
	_frame_cols = maxi(1, int(_active_anim_data.get("cols", 1)))
	_frame_rows = maxi(1, int(_active_anim_data.get("rows", 8)))

	if _active_sheet_tex != null:
		var tex_w: int = maxi(1, _active_sheet_tex.get_width())
		var tex_h: int = maxi(1, _active_sheet_tex.get_height())
		var tex_cols: int = maxi(1, int(floor(float(tex_w) / float(_frame_width))))
		var tex_rows: int = maxi(1, int(floor(float(tex_h) / float(_frame_height))))
		_frame_cols = mini(_frame_cols, tex_cols)
		_frame_rows = mini(_frame_rows, tex_rows)

	var hit_var: Variant = _active_anim_data.get("HitFrame", null)
	_hit_frame = int(hit_var) if hit_var != null else -1

	_durations.clear()
	var raw_durs: Variant = _active_anim_data.get("Durations", [])
	if raw_durs is Array:
		for d in (raw_durs as Array):
			_durations.append(maxi(1, int(d)))
	if _durations.is_empty():
		for _i in range(_frame_cols):
			_durations.append(8)

	if _atlas_tex != null:
		_atlas_tex.atlas = _active_sheet_tex


func _update_atlas_region() -> void:
	if _atlas_tex == null or _active_sheet_tex == null:
		return

	var col: int = clampi(_frame_index, 0, maxi(0, _frame_cols - 1))
	var row: int = 0 if _frame_rows <= 1 else posmod(_current_dir8, _frame_rows)

	var tex_w: int = _active_sheet_tex.get_width()
	var tex_h: int = _active_sheet_tex.get_height()
	var rw: int = mini(_frame_width, tex_w)
	var rh: int = mini(_frame_height, tex_h)
	var rx: int = clampi(col * _frame_width, 0, maxi(0, tex_w - rw))
	var ry: int = clampi(row * _frame_height, 0, maxi(0, tex_h - rh))

	_atlas_tex.region = Rect2(rx, ry, rw, rh)


# =============================================================================
# INNER CLASS: DUST & FROST PIXEL PUFF LAYER
# =============================================================================

class _DustPuffLayer extends Node2D:
	var _puffs: Array[Dictionary] = []

	func spawn_puffs(back_dir: Vector2, heavy: bool, p_scale: float, is_frost: bool) -> void:
		var count: int = 6 if heavy else 3
		var perp: Vector2 = Vector2(-back_dir.y, back_dir.x)
		for i in range(count):
			var spread: float = randf_range(-10.0, 10.0) * (1.2 if heavy else 0.8)
			var start_pos: Vector2 = back_dir * randf_range(6.0, 13.0) * p_scale * 0.5 + perp * spread + Vector2(0.0, 6.0 * p_scale)
			var vel: Vector2 = (back_dir * randf_range(22.0, 52.0) + perp * randf_range(-24.0, 24.0) + Vector2(0.0, -randf_range(8.0, 22.0))) * (p_scale * 0.5)
			var col: Color
			if is_frost:
				col = Color(0.72, 0.94, 1.0, 0.92) if (i % 2 == 0) else Color(0.92, 0.98, 1.0, 0.88)
			else:
				col = Color(0.96, 0.91, 0.78, 0.88) if (i % 2 == 0) else Color(0.84, 0.77, 0.64, 0.80)
			_puffs.append({
				"pos": start_pos,
				"vel": vel,
				"age": 0.0,
				"life": randf_range(0.24, 0.40) if heavy else randf_range(0.20, 0.32),
				"size": randf_range(4.0, 7.5) * (p_scale * 0.5) * (1.25 if heavy else 1.0),
				"color": col,
				"frost": is_frost,
			})
		queue_redraw()

	func _process(delta: float) -> void:
		if _puffs.is_empty():
			return
		var i: int = _puffs.size() - 1
		while i >= 0:
			var p: Dictionary = _puffs[i]
			p["age"] = float(p["age"]) + delta
			if float(p["age"]) >= float(p["life"]):
				_puffs.remove_at(i)
			else:
				p["pos"] = (p["pos"] as Vector2) + (p["vel"] as Vector2) * delta
				p["vel"] = (p["vel"] as Vector2) * pow(0.08, delta)
			i -= 1
		queue_redraw()

	func _draw() -> void:
		for p in _puffs:
			var t: float = clampf(float(p["age"]) / maxf(0.01, float(p["life"])), 0.0, 1.0)
			var alpha: float = (1.0 - t) * (1.0 - t)
			var sz: float = float(p["size"]) * (1.0 + t * 0.45)
			var col: Color = p["color"] as Color
			col.a *= alpha
			var pos: Vector2 = p["pos"] as Vector2
			if bool(p["frost"]):
				# Crisp diamond ice crystal
				var pts: PackedVector2Array = PackedVector2Array([
					pos + Vector2(0.0, -sz),
					pos + Vector2(sz, 0.0),
					pos + Vector2(0.0, sz),
					pos + Vector2(-sz, 0.0),
				])
				draw_colored_polygon(pts, col)
			else:
				# Crisp pixel-rounded dust square
				var r: Rect2 = Rect2(pos - Vector2(sz * 0.5, sz * 0.5), Vector2(sz, sz))
				draw_rect(r, col, true)


# =============================================================================
# INNER CLASS: BACK-LAYER TERRAIN & SPECIES GROUND PATCHES (z = -1)
# =============================================================================

class _ActorTerrainBackLayer extends Node2D:
	var _pokemon_id: String = "0025"
	var _scale: float = 2.0
	var _accent: Color = Color(0.96, 0.77, 0.16, 1.0)
	var _tile: String = "."
	var _wind_dir: Vector2i = Vector2i.ZERO
	var _action: String = "idle"
	var _facing_vec: Vector2 = Vector2.DOWN
	var _time: float = 0.0
	var _is_parked: bool = false
	var _parked_slot: int = -1

	func set_actor_info(pid: String, p_scale: float, accent: Color) -> void:
		_pokemon_id = pid
		_scale = p_scale
		_accent = accent
		queue_redraw()

	func set_parked_state(parked: bool, slot_index: int) -> void:
		_is_parked = parked
		_parked_slot = slot_index
		queue_redraw()

	func set_terrain(tile_char: String, wind_dir: Vector2i, action_name: String) -> void:
		_tile = tile_char
		_wind_dir = wind_dir
		_action = action_name
		queue_redraw()

	func set_motion_state(action_name: String, facing_vec: Vector2) -> void:
		_action = action_name
		if facing_vec.length_squared() > 0.01:
			_facing_vec = facing_vec.normalized()

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

	func _draw() -> void:
		var s: float = _scale * 0.5
		var foot: Vector2 = Vector2(0.0, 14.0 * s)

		# 1. Terrain-specific under-body pixel patches
		match _tile:
			"W":
				_draw_water_basin_patch(foot, s)
			"I":
				_draw_ice_patch(foot, s)
			"=":
				_draw_bridge_ripples(foot, s)
			"^", "v", "<", ">":
				_draw_wind_back_patch(foot, s)
			"p":
				_draw_plate_patch(foot, s)
			"1", "2":
				_draw_warp_patch(foot, s, Color(0.72, 0.36, 1.0), Color(0.32, 0.90, 1.0))
			"3", "4":
				_draw_warp_patch(foot, s, Color(0.24, 0.92, 0.58), Color(1.0, 0.86, 0.28))

		# 2. Species-specific ecological ground patch (skip on deep water where surf basin dominates)
		if _tile != "W":
			_draw_species_patch(foot, s)
			if _is_parked:
				_draw_parked_dim_ring(foot, s)

	func _draw_parked_dim_ring(foot: Vector2, s: float) -> void:
		var pulse: float = 0.5 + 0.5 * sin(_time * 2.4)
		draw_set_transform(foot + Vector2(0.0, 2.2 * s), 0.0, Vector2(1.0, 0.46))
		draw_circle(Vector2.ZERO, 15.0 * s, Color(0.08, 0.10, 0.18, 0.24))
		# Subtle segmented ring distinguishing parked teammate from active leader
		var ring_col: Color = Color(_accent.r, _accent.g, _accent.b, 0.30 + pulse * 0.12)
		var seg_count: int = 6
		for k in range(seg_count):
			var a0: float = float(k) * (TAU / float(seg_count)) + _time * 0.35
			var a1: float = a0 + (TAU / float(seg_count)) * 0.58
			draw_arc(Vector2.ZERO, 15.5 * s, a0, a1, 8, ring_col, 1.8 * s)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _draw_water_basin_patch(foot: Vector2, s: float) -> void:
		var wl_pos: Vector2 = Vector2(0.0, 10.5 * s)
		var bob: float = sin(_time * 4.4) * 1.2 * s
		# Deep submerged water ring & expanding concentric ripples behind Squirtle
		draw_set_transform(wl_pos + Vector2(0.0, bob * 0.35), 0.0, Vector2(1.0, 0.50))
		draw_circle(Vector2.ZERO, 17.5 * s, Color(0.05, 0.30, 0.62, 0.52))
		draw_circle(Vector2.ZERO, 14.5 * s, Color(0.14, 0.56, 0.92, 0.42))
		for idx in range(2):
			var phase: float = fmod(_time * 1.25 + float(idx) * 0.5, 1.0)
			var rad: float = (13.0 + phase * 15.0) * s
			var alpha: float = (1.0 - phase) * (1.0 - phase) * 0.85
			draw_arc(Vector2.ZERO, rad, 0.0, TAU, 24, Color(0.68, 0.94, 1.0, alpha), (2.4 - phase * 1.1) * s)
		# Crisp pixel foam collar around the back of the submerged silhouette
		draw_arc(Vector2.ZERO, 14.0 * s, PI * 1.05, PI * 1.95, 14, Color(0.92, 0.99, 1.0, 0.82), 2.6 * s)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# Trailing V-shaped surf wake when swimming/moving
		if _action == "walk" or _action == "push" or _action == "slide":
			var back: Vector2 = -_facing_vec
			var perp: Vector2 = Vector2(-back.y, back.x)
			for side in [-1.0, 1.0]:
				var w0: Vector2 = wl_pos + perp * (side * 8.0 * s)
				var w1: Vector2 = wl_pos + back * (16.0 * s) + perp * (side * 16.0 * s)
				draw_line(w0, w1, Color(0.88, 0.98, 1.0, 0.72), 2.4 * s)

	func _draw_ice_patch(foot: Vector2, s: float) -> void:
		var pulse: float = 0.5 + 0.5 * sin(_time * 5.0)
		draw_set_transform(foot + Vector2(0.0, 2.5 * s), 0.0, Vector2(1.0, 0.48))
		draw_circle(Vector2.ZERO, 16.5 * s, Color(0.72, 0.95, 1.0, 0.24 + pulse * 0.08))
		draw_arc(Vector2.ZERO, 16.5 * s, 0.0, TAU, 20, Color(0.88, 0.99, 1.0, 0.58), 1.8 * s)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# Tiny sparkling frost crystals around feet
		for k in range(3):
			var ang: float = _time * 1.6 + float(k) * (TAU / 3.0)
			var p: Vector2 = foot + Vector2(cos(ang) * 14.0 * s, sin(ang) * 5.0 * s)
			var sz: float = (2.4 + 0.8 * sin(_time * 8.0 + float(k))) * s
			draw_rect(Rect2(p - Vector2(sz * 0.5, sz * 0.5), Vector2(sz, sz)), Color(0.92, 0.99, 1.0, 0.78), true)
		# Charmander on Ice: warm orange melt ring beneath feet!
		if _pokemon_id == "0004":
			draw_set_transform(foot + Vector2(0.0, 2.0 * s), 0.0, Vector2(1.0, 0.48))
			draw_circle(Vector2.ZERO, (13.0 + pulse * 2.5) * s, Color(1.0, 0.52, 0.14, 0.30))
			draw_arc(Vector2.ZERO, (14.5 + pulse * 2.0) * s, 0.0, TAU, 20, Color(1.0, 0.78, 0.32, 0.65), 2.0 * s)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _draw_bridge_ripples(foot: Vector2, s: float) -> void:
		var phase: float = fmod(_time * 1.1, 1.0)
		var alpha: float = (1.0 - phase) * 0.55
		for side in [-1.0, 1.0]:
			var bx: float = side * (17.0 + phase * 6.0) * s
			draw_line(
				foot + Vector2(bx, -3.0 * s),
				foot + Vector2(bx, 5.0 * s),
				Color(0.55, 0.88, 1.0, alpha),
				2.0 * s
			)

	func _draw_wind_back_patch(foot: Vector2, s: float) -> void:
		var wv: Vector2 = Vector2(_wind_dir)
		if wv.length_squared() < 0.01:
			wv = Vector2.RIGHT
		var perp: Vector2 = Vector2(-wv.y, wv.x)
		# Streaming wind ribbons passing behind actor
		for k in range(3):
			var ph: float = fmod(_time * 3.4 + float(k) * 0.33, 1.0)
			var base_p: Vector2 = Vector2(0.0, 2.0 * s) + perp * (float(k - 1) * 9.0 * s) + wv * ((ph - 0.5) * 30.0 * s)
			draw_line(base_p - wv * 9.0 * s, base_p + wv * 9.0 * s, Color(0.80, 0.99, 0.95, sin(ph * PI) * 0.62), 2.0 * s)
		# Machop in wind: rock-steady crimson-gold martial stance anchor ring
		if _pokemon_id == "0066":
			var pulse: float = 0.5 + 0.5 * sin(_time * 8.0)
			draw_set_transform(foot + Vector2(0.0, 2.0 * s), 0.0, Vector2(1.0, 0.48))
			draw_arc(Vector2.ZERO, (15.5 + pulse * 1.5) * s, 0.0, TAU, 20, Color(1.0, 0.54, 0.22, 0.72), 2.6 * s)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _draw_plate_patch(foot: Vector2, s: float) -> void:
		var pulse: float = 0.5 + 0.5 * sin(_time * 6.5)
		draw_set_transform(foot + Vector2(0.0, 2.0 * s), 0.0, Vector2(1.0, 0.48))
		draw_arc(Vector2.ZERO, (15.0 + pulse * 3.0) * s, 0.0, TAU, 20, Color(1.0, 0.78, 0.24, 0.55 + pulse * 0.25), 2.2 * s)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _draw_warp_patch(foot: Vector2, s: float, c1: Color, c2: Color) -> void:
		draw_set_transform(foot + Vector2(0.0, 2.0 * s), 0.0, Vector2(1.0, 0.50))
		var ang: float = _time * 3.6
		draw_arc(Vector2.ZERO, 17.0 * s, ang, ang + TAU * 0.65, 20, Color(c1.r, c1.g, c1.b, 0.78), 2.4 * s)
		draw_arc(Vector2.ZERO, 12.0 * s, -ang * 1.3, -ang * 1.3 + TAU * 0.60, 16, Color(c2.r, c2.g, c2.b, 0.72), 2.0 * s)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _draw_species_patch(foot: Vector2, s: float) -> void:
		var p: float = 0.5 + 0.5 * sin(_time * 4.2)
		match _pokemon_id:
			"0025": # Pikachu: crisp electric ground sparklets
				for k in range(2):
					var ph: float = fmod(_time * 2.1 + float(k) * 0.5, 1.0)
					if ph < 0.45:
						var ang: float = float(k) * PI + sin(_time * 5.0) * 0.7
						var sp: Vector2 = foot + Vector2(cos(ang) * 14.0 * s, sin(ang) * 4.5 * s - ph * 8.0 * s)
						var a_sp: float = sin((ph / 0.45) * PI) * 0.85
						draw_line(sp + Vector2(-2.2 * s, -1.5 * s), sp + Vector2(2.2 * s, 1.5 * s), Color(1.0, 0.94, 0.30, a_sp), 1.8 * s)
						draw_line(sp + Vector2(2.2 * s, -1.5 * s), sp + Vector2(-2.2 * s, 1.5 * s), Color(0.55, 0.92, 1.0, a_sp * 0.8), 1.4 * s)
			"0004": # Charmander: warm orange tail-flame ground glow + tiny floating ember
				draw_set_transform(foot + Vector2(0.0, 2.0 * s), 0.0, Vector2(1.0, 0.46))
				draw_circle(Vector2.ZERO, (11.5 + p * 2.0) * s, Color(1.0, 0.46, 0.14, 0.17 + p * 0.08))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				var e_ph: float = fmod(_time * 1.8, 1.0)
				var ep: Vector2 = foot + Vector2(sin(_time * 4.0) * 10.0 * s, -e_ph * 14.0 * s)
				var esz: float = (2.6 - e_ph * 1.4) * s
				draw_rect(Rect2(ep - Vector2(esz * 0.5, esz * 0.5), Vector2(esz, esz)), Color(1.0, 0.76, 0.24, (1.0 - e_ph) * 0.78), true)
			"0001": # Bulbasaur: tiny pixel spring-green leaf sprouts & sunlit pollen
				for side in [-1.0, 1.0]:
					var lp: Vector2 = foot + Vector2(side * 12.5 * s, 1.5 * s)
					var sway: float = sin(_time * 3.6 + side) * 1.6 * s
					draw_line(lp, lp + Vector2(side * 2.5 * s + sway, -4.5 * s), Color(0.32, 0.84, 0.44, 0.72), 2.0 * s)
				var pol_ph: float = fmod(_time * 1.3, 1.0)
				var pp: Vector2 = foot + Vector2(cos(_time * 2.4) * 11.0 * s, -pol_ph * 12.0 * s)
				draw_rect(Rect2(pp, Vector2(2.2 * s, 2.2 * s)), Color(0.84, 0.98, 0.56, (1.0 - pol_ph) * 0.72), true)
			"0007": # Squirtle on land: subtle cool aqua droplet sparkle near feet
				var d_ph: float = fmod(_time * 1.5, 1.0)
				var dp: Vector2 = foot + Vector2(sin(_time * 2.8) * 11.0 * s, 1.0 * s - sin(d_ph * PI) * 4.5 * s)
				draw_rect(Rect2(dp, Vector2(2.4 * s, 2.4 * s)), Color(0.55, 0.90, 1.0, sin(d_ph * PI) * 0.68), true)
			"0133": # Eevee: breezy swift gold step-ring & wind wisp
				draw_set_transform(foot + Vector2(0.0, 2.0 * s), 0.0, Vector2(1.0, 0.45))
				var ang_e: float = _time * 2.8
				draw_arc(Vector2.ZERO, 12.5 * s, ang_e, ang_e + PI * 0.75, 12, Color(1.0, 0.88, 0.58, 0.42), 1.6 * s)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			"0066": # Machop: steady martial stance base ring
				draw_set_transform(foot + Vector2(0.0, 2.2 * s), 0.0, Vector2(1.0, 0.46))
				draw_arc(Vector2.ZERO, (13.0 + p * 1.2) * s, 0.0, TAU, 18, Color(0.76, 0.86, 0.94, 0.34 + p * 0.14), 1.8 * s)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			"0094": # Gengar: eerie purple-indigo shadow mist pool with rising dark-violet wisps
				draw_set_transform(foot + Vector2(0.0, 2.2 * s), 0.0, Vector2(1.0, 0.48))
				draw_circle(Vector2.ZERO, (15.5 + p * 1.8) * s, Color(0.14, 0.06, 0.28, 0.44 + p * 0.12))
				draw_circle(Vector2.ZERO, (11.0 + p * 1.2) * s, Color(0.28, 0.10, 0.48, 0.36 + p * 0.10))
				var g_ang: float = _time * 1.9
				draw_arc(Vector2.ZERO, (15.2 + p * 1.2) * s, g_ang, g_ang + TAU * 0.62, 18, Color(0.58, 0.34, 0.92, 0.56 + p * 0.14), 2.0 * s)
				draw_arc(Vector2.ZERO, 10.5 * s, -g_ang * 1.4, -g_ang * 1.4 + TAU * 0.50, 14, Color(0.74, 0.48, 1.0, 0.42), 1.5 * s)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				for k in range(3):
					var w_ph: float = fmod(_time * 1.25 + float(k) * 0.33, 1.0)
					var wx: float = (float(k - 1) * 9.5 + sin(_time * 3.8 + float(k) * 2.1) * 3.2) * s
					var wy: float = (2.0 - w_ph * 18.0) * s
					var wsz: float = (3.4 - w_ph * 1.6) * s
					var wa: float = sin(w_ph * PI) * 0.82
					draw_rect(Rect2(foot + Vector2(wx - wsz * 0.5, wy - wsz * 0.5), Vector2(wsz, wsz)), Color(0.42, 0.18, 0.72, wa), true)
					var core_sz: float = wsz * 0.52
					draw_rect(Rect2(foot + Vector2(wx - core_sz * 0.5, wy - core_sz * 0.5), Vector2(core_sz, core_sz)), Color(0.80, 0.58, 1.0, wa * 0.9), true)
			"0448": # Lucario: pulsing cobalt-cyan Aura sphere energy ring around feet
				var a_pulse: float = 0.5 + 0.5 * sin(_time * 6.4)
				draw_set_transform(foot + Vector2(0.0, 2.2 * s), 0.0, Vector2(1.0, 0.48))
				draw_circle(Vector2.ZERO, (14.5 + a_pulse * 2.0) * s, Color(0.12, 0.40, 0.95, 0.18 + a_pulse * 0.10))
				draw_arc(Vector2.ZERO, (15.0 + a_pulse * 2.0) * s, 0.0, TAU, 24, Color(0.23, 0.58, 1.0, 0.62 + a_pulse * 0.22), 2.1 * s)
				var l_ang: float = _time * 3.4
				draw_arc(Vector2.ZERO, 11.2 * s, l_ang, l_ang + PI * 0.85, 14, Color(0.38, 0.94, 1.0, 0.82), 1.8 * s)
				draw_arc(Vector2.ZERO, 11.2 * s, l_ang + PI, l_ang + PI * 1.85, 14, Color(0.38, 0.94, 1.0, 0.82), 1.8 * s)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				for k in range(2):
					var m_ph: float = fmod(_time * 1.8 + float(k) * 0.5, 1.0)
					var m_ang: float = _time * 3.8 + float(k) * PI
					var mp: Vector2 = foot + Vector2(cos(m_ang) * 14.0 * s, sin(m_ang) * 5.2 * s - m_ph * 11.0 * s)
					var msz: float = (2.8 - m_ph * 1.2) * s
					draw_rect(Rect2(mp - Vector2(msz * 0.5, msz * 0.5), Vector2(msz, msz)), Color(0.48, 0.96, 1.0, sin(m_ph * PI) * 0.88), true)
			"0151": # Mew: soft floating pink psychic halo + subtle pink sparkle dust
				var m_pulse: float = 0.5 + 0.5 * sin(_time * 3.2)
				draw_set_transform(foot + Vector2(0.0, 1.8 * s), 0.0, Vector2(1.0, 0.46))
				draw_circle(Vector2.ZERO, (13.8 + m_pulse * 1.8) * s, Color(0.96, 0.46, 0.74, 0.18 + m_pulse * 0.09))
				var p_ang: float = _time * 2.2
				draw_arc(Vector2.ZERO, (14.4 + m_pulse * 1.4) * s, p_ang, p_ang + TAU * 0.72, 20, Color(0.98, 0.56, 0.82, 0.62), 1.9 * s)
				draw_arc(Vector2.ZERO, 9.8 * s, -p_ang * 1.3, -p_ang * 1.3 + TAU * 0.65, 16, Color(0.96, 0.80, 1.0, 0.54), 1.5 * s)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				for k in range(3):
					var sp_ph: float = fmod(_time * 1.15 + float(k) * 0.33, 1.0)
					var sp_ang: float = _time * 1.8 + float(k) * (TAU / 3.0)
					var sp_p: Vector2 = foot + Vector2(cos(sp_ang) * 13.5 * s, sin(sp_ang) * 4.8 * s - sp_ph * 16.0 * s)
					var sp_a: float = sin(sp_ph * PI) * 0.86
					var sp_sz: float = (2.4 - sp_ph * 0.8) * s
					draw_rect(Rect2(sp_p - Vector2(sp_sz * 0.5, sp_sz * 0.5), Vector2(sp_sz, sp_sz)), Color(1.0, 0.74, 0.90, sp_a), true)
					draw_rect(Rect2(sp_p - Vector2(sp_sz * 0.25, sp_sz * 0.25), Vector2(sp_sz * 0.5, sp_sz * 0.5)), Color(1.0, 0.96, 1.0, sp_a), true)
			"0471": # Glaceon: crystalline hexagonal diamond frost aura + shimmering snow dust
				var g_pulse: float = 0.5 + 0.5 * sin(_time * 4.6)
				draw_set_transform(foot + Vector2(0.0, 2.2 * s), 0.0, Vector2(1.0, 0.48))
				var hex_pts := PackedVector2Array()
				var hex_rad: float = (15.4 + g_pulse * 1.4) * s
				var hex_rot: float = _time * 0.55
				for v in range(6):
					var va: float = hex_rot + float(v) * (TAU / 6.0)
					hex_pts.append(Vector2(cos(va) * hex_rad, sin(va) * hex_rad))
				draw_colored_polygon(hex_pts, Color(0.32, 0.82, 1.0, 0.16 + g_pulse * 0.08))
				for v in range(6):
					var p0: Vector2 = hex_pts[v]
					var p1: Vector2 = hex_pts[(v + 1) % 6]
					draw_line(p0, p1, Color(0.54, 0.92, 1.0, 0.68 + g_pulse * 0.16), 1.9 * s)
					draw_circle(p0, 2.0 * s, Color(0.90, 0.99, 1.0, 0.85))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				for k in range(4):
					var sn_ph: float = fmod(_time * 1.35 + float(k) * 0.25, 1.0)
					var sn_ang: float = _time * 1.4 + float(k) * (TAU * 0.25)
					var sn_p: Vector2 = foot + Vector2(cos(sn_ang) * 14.5 * s, sin(sn_ang) * 5.4 * s - sn_ph * 13.0 * s)
					var sn_sz: float = (2.6 - sn_ph * 1.0) * s
					var sn_a: float = sin(sn_ph * PI) * 0.88
					var d_pts := PackedVector2Array([
						sn_p + Vector2(0.0, -sn_sz),
						sn_p + Vector2(sn_sz, 0.0),
						sn_p + Vector2(0.0, sn_sz),
						sn_p + Vector2(-sn_sz, 0.0),
					])
					var sn_col: Color = Color(0.90, 0.99, 1.0, sn_a) if (k % 2 == 0) else Color(0.42, 0.86, 1.0, sn_a)
					draw_colored_polygon(d_pts, sn_col)


# =============================================================================
# INNER CLASS: AURAS, PUSH SHOCK-RING, FOREGROUND TERRAIN FX & EMOTES (z = 2)
# =============================================================================

class _ActorFxOverlay extends Node2D:
	var _scale: float = 2.0
	var _accent: Color = Color(0.96, 0.77, 0.16, 1.0)
	var _pokemon_id: String = "0025"
	var _time: float = 0.0

	# Continuous mode: "", "charge", "slide"
	var _cont_mode: String = ""
	var _cont_dir: Vector2 = Vector2.DOWN
	var _surfing: bool = false
	var _is_sleeping: bool = false
	var _parked_badge_visible: bool = false
	var _parked_slot_index: int = -1
	var _terrain_tile: String = "."
	var _terrain_wind_dir: Vector2i = Vector2i.ZERO

	# Transient rings (push shock-ring, warp swirl, skill burst)
	var _rings: Array[Dictionary] = []

	# Active floating emote above head
	var _emote: String = ""
	var _emote_timer: float = 0.0
	var _emote_duration: float = 0.75

	func set_visual_scale(p_scale: float, accent: Color) -> void:
		_scale = p_scale
		_accent = accent

	func set_pokemon_id(pid: String) -> void:
		_pokemon_id = pid

	func set_continuous_mode(mode: String, dir_v: Vector2) -> void:
		if _cont_mode != mode:
			_cont_mode = mode
			queue_redraw()
		_cont_dir = dir_v

	func set_surfing(surfing: bool) -> void:
		if _surfing != surfing:
			_surfing = surfing
			queue_redraw()

	func set_sleeping(sleeping: bool) -> void:
		if _is_sleeping != sleeping:
			_is_sleeping = sleeping
			queue_redraw()

	func set_parked_badge(parked: bool, slot_index: int) -> void:
		var show_badge: bool = parked and slot_index >= 0
		if _parked_badge_visible != show_badge or _parked_slot_index != slot_index:
			_parked_badge_visible = show_badge
			_parked_slot_index = slot_index
			queue_redraw()

	func set_terrain(tile_char: String, wind_dir: Vector2i) -> void:
		_terrain_tile = tile_char
		_terrain_wind_dir = wind_dir
		queue_redraw()

	func clear_all() -> void:
		_cont_mode = ""
		_cont_dir = Vector2.ZERO
		_rings.clear()
		_emote = ""
		_emote_timer = 0.0
		queue_redraw()

	func trigger_push_ring(dir_v: Vector2) -> void:
		_rings.append({
			"kind": "push",
			"dir": dir_v,
			"age": 0.0,
			"life": 0.28,
		})
		queue_redraw()

	func trigger_skill_aura(element_color: Color) -> void:
		_rings.append({
			"kind": "skill",
			"dir": Vector2.ZERO,
			"color": element_color,
			"age": 0.0,
			"life": 0.42,
		})
		queue_redraw()

	func show_emote(emote_type: String) -> void:
		var key: String = emote_type.strip_edges().to_lower()
		if key.is_empty() or key == "clear" or key == "none":
			_emote = ""
			_emote_timer = 0.0
			queue_redraw()
			return
		if key == "warp":
			_rings.append({
				"kind": "warp",
				"dir": Vector2.ZERO,
				"age": 0.0,
				"life": 0.42,
			})
			_emote = "warp"
			_emote_duration = 0.55
			_emote_timer = _emote_duration
		elif key == "push":
			trigger_push_ring(_cont_dir)
		elif key in ["skill", "fire", "water", "electric", "vine", "vault", "power", "shadow", "aura", "psychic", "ice", "berry"]:
			_emote = key
			_emote_duration = 0.95 if key == "berry" else 0.80
			_emote_timer = _emote_duration
		else:
			_emote = key
			_emote_duration = 1.4 if (key == "victory" or key == "note" or key == "sparkle") else 0.72
			_emote_timer = _emote_duration
		queue_redraw()

	func _process(delta: float) -> void:
		_time += delta
		var dirty: bool = false

		if not _cont_mode.is_empty() or _surfing or _is_sleeping or _parked_badge_visible or _terrain_tile in ["I", "^", "v", "<", ">", "1", "2", "3", "4"]:
			dirty = true

		if _emote_timer > 0.0:
			_emote_timer = maxf(0.0, _emote_timer - delta)
			if _emote_timer <= 0.0:
				_emote = ""
			dirty = true

		if not _rings.is_empty():
			var i: int = _rings.size() - 1
			while i >= 0:
				var r: Dictionary = _rings[i]
				r["age"] = float(r["age"]) + delta
				if float(r["age"]) >= float(r["life"]):
					_rings.remove_at(i)
				i -= 1
			dirty = true

		if dirty:
			queue_redraw()

	func _draw() -> void:
		var s: float = _scale * 0.5

		# 0. Foreground terrain overlays (in front of the sprite!)
		if _surfing:
			_draw_surf_ripples(s)
		elif _terrain_tile == "I" and _pokemon_id == "0004":
			_draw_charmander_ice_steam(s)
		elif _terrain_tile in ["^", "v", "<", ">"]:
			_draw_wind_front_ribbons(s)
		elif _terrain_tile in ["1", "2", "3", "4"]:
			_draw_warp_front_motes(s)

		# 1. Continuous aura (charge / slide)
		if _cont_mode == "charge":
			var pulse: float = 0.5 + 0.5 * sin(_time * 14.0)
			var aura_col: Color = _accent.lightened(0.2)
			aura_col.a = 0.28 + pulse * 0.26
			draw_arc(Vector2(0.0, 6.0 * s), (20.0 + pulse * 5.0) * s, 0.0, TAU, 24, aura_col, 2.5 * s)
			var inner_col: Color = Color(1.0, 0.97, 0.72, 0.35 + pulse * 0.25)
			draw_arc(Vector2(0.0, 6.0 * s), (13.0 + pulse * 3.0) * s, 0.0, TAU, 20, inner_col, 1.8 * s)
			# Rising charge sparks
			for k in range(4):
				var phase: float = fmod(_time * 2.6 + float(k) * 0.25, 1.0)
				var ang: float = float(k) * (TAU * 0.25) + _time * 2.0
				var sp: Vector2 = Vector2(cos(ang) * 16.0 * s, (10.0 - phase * 28.0) * s)
				var sc: Color = Color(1.0, 0.95, 0.65, (1.0 - phase) * 0.85)
				draw_rect(Rect2(sp - Vector2(2.0 * s, 2.0 * s), Vector2(4.0 * s, 4.0 * s)), sc, true)
		elif _cont_mode == "slide":
			var frost_col: Color = Color(0.62, 0.92, 1.0, 0.55)
			var back: Vector2 = -_cont_dir
			for k in range(3):
				var offset_t: float = fmod(_time * 4.5 + float(k) * 0.33, 1.0)
				var p: Vector2 = back * (8.0 + offset_t * 20.0) * s + Vector2(sin(_time * 9.0 + float(k) * 2.1) * 7.0 * s, 10.0 * s)
				var sz: float = (4.5 - offset_t * 2.5) * s
				var c: Color = frost_col
				c.a = (1.0 - offset_t) * 0.75
				var pts: PackedVector2Array = PackedVector2Array([
					p + Vector2(0.0, -sz),
					p + Vector2(sz, 0.0),
					p + Vector2(0.0, sz),
					p + Vector2(-sz, 0.0),
				])
				draw_colored_polygon(pts, c)

		# 2. Transient shock rings, warp swirls, & skill elemental bursts
		for r in _rings:
			var t: float = clampf(float(r["age"]) / maxf(0.01, float(r["life"])), 0.0, 1.0)
			var kind: String = str(r["kind"])
			if kind == "push":
				var d: Vector2 = r["dir"] as Vector2
				var center: Vector2 = d * (12.0 + t * 10.0) * s
				var rad: float = (10.0 + t * 22.0) * s
				var col: Color = Color(1.0, 0.88, 0.34, (1.0 - t) * 0.9)
				draw_arc(center, rad, 0.0, TAU, 24, col, (3.6 - t * 2.2) * s)
				# Impact speed sparks forward
				for j in range(5):
					var ang: float = d.angle() + (float(j) - 2.0) * 0.42
					var p0: Vector2 = center + Vector2.from_angle(ang) * (rad * 0.75)
					var p1: Vector2 = center + Vector2.from_angle(ang) * (rad * 1.25)
					draw_line(p0, p1, Color(1.0, 0.96, 0.7, (1.0 - t) * 0.85), 2.0 * s)
			elif kind == "warp":
				var rad1: float = (6.0 + t * 30.0) * s
				var rad2: float = (26.0 - t * 18.0) * s
				var col1: Color = Color(0.76, 0.38, 1.0, (1.0 - t) * 0.95)
				var col2: Color = Color(0.42, 0.92, 1.0, (1.0 - t) * 0.85)
				var start_ang: float = _time * 10.0
				draw_arc(Vector2.ZERO, rad1, start_ang, start_ang + TAU * 0.75, 24, col1, 3.0 * s)
				draw_arc(Vector2.ZERO, maxf(2.0, rad2), -start_ang, -start_ang + TAU * 0.75, 20, col2, 2.4 * s)
			elif kind == "skill":
				var base_col: Color = r.get("color", _accent) as Color
				var ease_out: float = 1.0 - pow(1.0 - t, 3.0)
				var light_col: Color = base_col.lightened(0.55)
				if t < 0.35:
					var flash_t: float = 1.0 - (t / 0.35)
					var flash_c: Color = Color(light_col.r, light_col.g, light_col.b, flash_t * 0.36)
					draw_circle(Vector2.ZERO, (15.0 * flash_t + 5.0) * s, flash_c)
				var outer_rad: float = (8.0 + ease_out * 34.0) * s
				var outer_col: Color = Color(base_col.r, base_col.g, base_col.b, (1.0 - t) * 0.95)
				draw_arc(Vector2.ZERO, outer_rad, 0.0, TAU, 32, outer_col, (4.2 - t * 2.8) * s)
				var inner_rad: float = (5.0 + ease_out * 22.0) * s
				var inner_col: Color = Color(light_col.r, light_col.g, light_col.b, (1.0 - t) * 0.85)
				draw_arc(Vector2.ZERO, inner_rad, 0.0, TAU, 24, inner_col, (2.4 - t * 1.4) * s)
				# 8 radial elemental sparks bursting outward
				for k in range(8):
					var ang: float = float(k) * (TAU / 8.0) + t * 0.55
					var dir_u: Vector2 = Vector2.from_angle(ang)
					var dist: float = (10.0 + ease_out * 32.0) * s
					var p0: Vector2 = dir_u * (dist * 0.68)
					var p1: Vector2 = dir_u * (dist * 1.08)
					var ray_col: Color = light_col if (k % 2 == 0) else base_col
					ray_col.a = (1.0 - t) * 0.92
					draw_line(p0, p1, ray_col, (2.4 - t * 1.2) * s)
					_draw_star(p1, (4.8 * (1.0 - t * 0.62)) * s, ray_col)

		# 3. Emotes floating above head
		if not _emote.is_empty() and _emote_timer > 0.0:
			var progress: float = 1.0 - (_emote_timer / maxf(0.01, _emote_duration))
			var fade: float = clampf(_emote_timer / 0.18, 0.0, 1.0)
			var pop: float = minf(1.0, progress * 6.0)
			var anchor: Vector2 = Vector2(0.0, (-30.0 - sin(pop * PI * 0.5) * 8.0) * s)

			if _emote == "bump" or _emote == "!" or _emote == "sweat":
				_draw_bump_emote(anchor, s, fade)
			elif _emote == "victory" or _emote == "note" or _emote == "sparkle" or _emote == "happy":
				_draw_victory_emote(anchor, s, fade)
			elif _emote == "frost":
				_draw_star(anchor, 8.0 * s, Color(0.65, 0.95, 1.0, fade))
			elif _emote == "warp":
				_draw_star(anchor, 9.0 * s, Color(0.84, 0.52, 1.0, fade))
			elif _emote in ["sleep", "zzz"]:
				_draw_sleep_zzz(s)
			elif _emote in ["skill", "fire", "water", "electric", "vine", "vault", "power", "shadow", "aura", "psychic", "ice", "berry"]:
				_draw_skill_emote(_emote, anchor, s, fade)

		# 4. Continuous floating pixel "Zzz" when sleeping
		if _is_sleeping:
			_draw_sleep_zzz(s)

		# 5. Subtle floating key badge for parked squad teammates
		if _parked_badge_visible and _parked_slot_index >= 0:
			_draw_parked_badge(s)

	func _draw_surf_ripples(s: float) -> void:
		# Foreground pixel-art white surf foam collar hugging Squirtle's submerged waterline
		var bob: float = sin(_time * 4.4) * 1.2 * s
		var wl_y: float = 10.5 * s + bob
		# Front curved white foam wave crest across Squirtle's lower body
		for i in range(-4, 5):
			var fx: float = float(i) * 3.4 * s
			var curve_y: float = (1.0 - absf(float(i)) / 5.2) * 3.2 * s
			var wave_off: float = sin(_time * 6.0 + float(i) * 0.95) * 1.3 * s
			var px: float = fx
			var py: float = wl_y + curve_y + wave_off
			var w_sz: float = (4.2 if (absi(i) <= 2) else 3.2) * s
			var h_sz: float = 2.6 * s
			# Aqua shadow band directly beneath white foam
			draw_rect(Rect2(Vector2(px - w_sz * 0.5, py + 1.4 * s), Vector2(w_sz, h_sz)), Color(0.16, 0.68, 0.96, 0.78), true)
			# Crisp white foam crest
			draw_rect(Rect2(Vector2(px - w_sz * 0.5, py - 0.8 * s), Vector2(w_sz, h_sz)), Color(0.94, 0.99, 1.0, 0.94), true)
		# Arcing white splash droplets bouncing off the waterline
		for k in range(5):
			var p_phase: float = fmod(_time * 2.1 + float(k) * 0.20, 1.0)
			var side_x: float = (float(k) - 2.0) * 6.5 * s + sin(_time * 3.0 + float(k)) * 2.5 * s
			var drop_y: float = wl_y + 1.5 * s - sin(p_phase * PI) * 6.8 * s
			var drop_sz: float = (3.0 - p_phase * 1.4) * s
			draw_rect(
				Rect2(Vector2(side_x - drop_sz * 0.5, drop_y - drop_sz * 0.5), Vector2(drop_sz, drop_sz)),
				Color(0.92, 0.99, 1.0, (1.0 - p_phase) * 0.92),
				true
			)

	func _draw_charmander_ice_steam(s: float) -> void:
		# Rising sizzling white pixel steam puffs when fire-type Charmander stands on ice!
		for k in range(4):
			var ph: float = fmod(_time * 1.7 + float(k) * 0.25, 1.0)
			var sx: float = (float(k) - 1.5) * 7.0 * s + sin(_time * 5.0 + float(k) * 1.7) * 3.0 * s
			var sy: float = (13.0 - ph * 18.0) * s
			var rad: float = (2.6 + ph * 2.4) * s
			var alpha: float = sin(ph * PI) * 0.72
			draw_rect(Rect2(Vector2(sx - rad * 0.5, sy - rad * 0.5), Vector2(rad, rad)), Color(0.95, 0.98, 1.0, alpha), true)

	func _draw_wind_front_ribbons(s: float) -> void:
		var wv: Vector2 = Vector2(_terrain_wind_dir)
		if wv.length_squared() < 0.01:
			wv = Vector2.RIGHT
		var perp: Vector2 = Vector2(-wv.y, wv.x)
		for k in range(2):
			var ph: float = fmod(_time * 3.8 + float(k) * 0.5, 1.0)
			var pos: Vector2 = Vector2(0.0, 4.0 * s) + perp * (float(k) * 10.0 - 5.0) * s + wv * ((ph - 0.5) * 28.0 * s)
			var alpha: float = sin(ph * PI) * 0.72
			draw_line(pos - wv * 7.5 * s, pos + wv * 7.5 * s, Color(0.90, 1.0, 0.98, alpha), 1.8 * s)

	func _draw_warp_front_motes(s: float) -> void:
		var c: Color = Color(0.76, 0.58, 1.0) if (_terrain_tile == "1" or _terrain_tile == "2") else Color(0.42, 0.98, 0.68)
		for k in range(3):
			var ph: float = fmod(_time * 1.6 + float(k) * 0.33, 1.0)
			var ang: float = _time * 4.0 + float(k) * (TAU / 3.0)
			var mp: Vector2 = Vector2(cos(ang) * 13.0 * s, (12.0 - ph * 24.0) * s)
			var msz: float = (2.8 - ph * 1.2) * s
			draw_rect(Rect2(mp - Vector2(msz * 0.5, msz * 0.5), Vector2(msz, msz)), Color(c.r, c.g, c.b, sin(ph * PI) * 0.85), true)

	func _draw_emote_badge(anchor: Vector2, s: float, alpha: float, rim_col: Color, inner_col: Color) -> void:
		var outline: Color = Color(0.12, 0.10, 0.16, alpha * 0.95)
		var r_col: Color = Color(rim_col.r, rim_col.g, rim_col.b, alpha * 0.96)
		var i_col: Color = Color(inner_col.r, inner_col.g, inner_col.b, alpha * 0.95)
		draw_circle(anchor, 11.2 * s, outline)
		draw_circle(anchor, 9.6 * s, r_col)
		draw_circle(anchor, 7.6 * s, i_col)

	func _draw_skill_emote(kind: String, anchor: Vector2, s: float, alpha: float) -> void:
		var bob: float = sin(_time * 12.0) * 1.8 * s
		var pos: Vector2 = anchor + Vector2(0.0, bob)
		if kind == "fire":
			_draw_emote_badge(pos, s, alpha, Color(0.94, 0.39, 0.19), Color(1.0, 0.95, 0.88))
			var outer_pts: PackedVector2Array = PackedVector2Array([
				pos + Vector2(0.0, -6.4 * s),
				pos + Vector2(4.4 * s, -0.4 * s),
				pos + Vector2(3.6 * s, 4.6 * s),
				pos + Vector2(0.0, 6.0 * s),
				pos + Vector2(-3.8 * s, 4.4 * s),
				pos + Vector2(-4.4 * s, -0.6 * s),
			])
			draw_colored_polygon(outer_pts, Color(0.95, 0.32, 0.12, alpha))
			var inner_pts: PackedVector2Array = PackedVector2Array([
				pos + Vector2(0.0, -3.2 * s),
				pos + Vector2(2.4 * s, 1.4 * s),
				pos + Vector2(0.0, 4.6 * s),
				pos + Vector2(-2.4 * s, 1.4 * s),
			])
			draw_colored_polygon(inner_pts, Color(1.0, 0.86, 0.24, alpha))
		elif kind == "water":
			_draw_emote_badge(pos, s, alpha, Color(0.22, 0.64, 0.96), Color(0.90, 0.98, 1.0))
			var drop_pts: PackedVector2Array = PackedVector2Array([
				pos + Vector2(0.0, -6.2 * s),
				pos + Vector2(4.4 * s, 0.8 * s),
				pos + Vector2(3.4 * s, 4.6 * s),
				pos + Vector2(0.0, 5.8 * s),
				pos + Vector2(-3.4 * s, 4.6 * s),
				pos + Vector2(-4.4 * s, 0.8 * s),
			])
			draw_colored_polygon(drop_pts, Color(0.16, 0.56, 0.94, alpha))
			draw_circle(pos + Vector2(-1.4 * s, 1.2 * s), 1.4 * s, Color(0.92, 0.99, 1.0, alpha))
		elif kind == "electric":
			_draw_emote_badge(pos, s, alpha, Color(0.96, 0.77, 0.16), Color(0.18, 0.16, 0.24))
			var bolt_pts: PackedVector2Array = PackedVector2Array([
				pos + Vector2(1.4 * s, -6.2 * s),
				pos + Vector2(-4.2 * s, 0.6 * s),
				pos + Vector2(-0.4 * s, 0.6 * s),
				pos + Vector2(-1.6 * s, 6.2 * s),
				pos + Vector2(4.4 * s, -0.8 * s),
				pos + Vector2(0.6 * s, -0.8 * s),
			])
			draw_colored_polygon(bolt_pts, Color(1.0, 0.90, 0.22, alpha))
		elif kind == "vine":
			_draw_emote_badge(pos, s, alpha, Color(0.28, 0.72, 0.41), Color(0.90, 1.0, 0.92))
			var leaf_pts: PackedVector2Array = PackedVector2Array([
				pos + Vector2(-5.0 * s, 4.4 * s),
				pos + Vector2(-4.2 * s, -2.0 * s),
				pos + Vector2(4.8 * s, -5.0 * s),
				pos + Vector2(4.0 * s, 2.0 * s),
			])
			draw_colored_polygon(leaf_pts, Color(0.20, 0.68, 0.34, alpha))
			draw_line(pos + Vector2(-4.2 * s, 3.8 * s), pos + Vector2(3.6 * s, -3.8 * s), Color(0.76, 0.98, 0.62, alpha), 1.6 * s)
		elif kind == "vault":
			_draw_emote_badge(pos, s, alpha, Color(0.78, 0.53, 0.26), Color(1.0, 0.96, 0.88))
			var chev_col: Color = Color(0.86, 0.48, 0.12, alpha)
			# Crisp double upward-leap chevrons
			draw_line(pos + Vector2(-4.2 * s, 0.6 * s), pos + Vector2(0.0, -4.2 * s), chev_col, 2.3 * s)
			draw_line(pos + Vector2(0.0, -4.2 * s), pos + Vector2(4.2 * s, 0.6 * s), chev_col, 2.3 * s)
			draw_line(pos + Vector2(-4.2 * s, 4.6 * s), pos + Vector2(0.0, -0.2 * s), chev_col, 2.1 * s)
			draw_line(pos + Vector2(0.0, -0.2 * s), pos + Vector2(4.2 * s, 4.6 * s), chev_col, 2.1 * s)
		elif kind == "power":
			_draw_emote_badge(pos, s, alpha, Color(0.47, 0.56, 0.61), Color(0.98, 0.94, 0.88))
			_draw_star(pos, 6.2 * s, Color(0.92, 0.34, 0.18, alpha))
			draw_circle(pos, 2.8 * s, Color(1.0, 0.86, 0.28, alpha))
		elif kind == "shadow":
			# Gengar: ghostly dark-violet wisp & mischievous crimson eyes
			_draw_emote_badge(pos, s, alpha, Color(0.56, 0.39, 0.87), Color(0.14, 0.08, 0.24))
			var ghost_pts := PackedVector2Array([
				pos + Vector2(0.0, -5.8 * s),
				pos + Vector2(4.8 * s, -1.6 * s),
				pos + Vector2(5.2 * s, 3.8 * s),
				pos + Vector2(2.6 * s, 5.4 * s),
				pos + Vector2(0.0, 3.6 * s),
				pos + Vector2(-2.6 * s, 5.4 * s),
				pos + Vector2(-5.2 * s, 3.8 * s),
				pos + Vector2(-4.8 * s, -1.6 * s),
			])
			draw_colored_polygon(ghost_pts, Color(0.66, 0.40, 1.0, alpha))
			draw_rect(Rect2(pos + Vector2(-3.2 * s, -1.2 * s), Vector2(2.2 * s, 1.8 * s)), Color(1.0, 0.28, 0.44, alpha), true)
			draw_rect(Rect2(pos + Vector2(1.0 * s, -1.2 * s), Vector2(2.2 * s, 1.8 * s)), Color(1.0, 0.28, 0.44, alpha), true)
		elif kind == "aura":
			# Lucario: cobalt-cyan Aura Sphere orb with orbiting sparks
			_draw_emote_badge(pos, s, alpha, Color(0.23, 0.51, 0.96), Color(0.08, 0.15, 0.32))
			var pulse_a: float = 0.5 + 0.5 * sin(_time * 16.0)
			draw_circle(pos, (5.4 + pulse_a * 0.6) * s, Color(0.18, 0.54, 1.0, alpha * 0.90))
			draw_circle(pos, 3.8 * s, Color(0.42, 0.94, 1.0, alpha))
			draw_circle(pos + Vector2(-1.2 * s, -1.2 * s), 1.4 * s, Color(0.95, 0.99, 1.0, alpha))
			var ang_a: float = _time * 8.0
			draw_arc(pos, 6.2 * s, ang_a, ang_a + PI * 0.75, 10, Color(0.66, 0.96, 1.0, alpha), 1.4 * s)
			draw_arc(pos, 6.2 * s, ang_a + PI, ang_a + PI * 1.75, 10, Color(0.66, 0.96, 1.0, alpha), 1.4 * s)
		elif kind == "psychic":
			# Mew: rose-pink psychic wave rings & telekinetic star core
			_draw_emote_badge(pos, s, alpha, Color(0.96, 0.45, 0.71), Color(1.0, 0.92, 0.97))
			var ang_p: float = _time * 6.5
			draw_arc(pos, 5.6 * s, ang_p, ang_p + TAU * 0.72, 14, Color(0.94, 0.32, 0.68, alpha), 1.7 * s)
			draw_arc(pos, 3.6 * s, -ang_p * 1.4, -ang_p * 1.4 + TAU * 0.68, 12, Color(0.78, 0.42, 0.98, alpha), 1.4 * s)
			_draw_star(pos, 3.8 * s, Color(0.98, 0.42, 0.74, alpha))
			draw_circle(pos, 1.4 * s, Color(1.0, 0.98, 1.0, alpha))
		elif kind == "ice":
			# Glaceon: crisp 6-branch crystalline snowflake
			_draw_emote_badge(pos, s, alpha, Color(0.22, 0.74, 0.97), Color(0.88, 0.98, 1.0))
			var ice_col: Color = Color(0.14, 0.60, 0.92, alpha)
			for k in range(3):
				var ang_i: float = float(k) * (PI / 3.0) + _time * 1.2
				var dv: Vector2 = Vector2.from_angle(ang_i) * 5.6 * s
				draw_line(pos - dv, pos + dv, ice_col, 1.6 * s)
			var core_pts := PackedVector2Array([
				pos + Vector2(0.0, -2.8 * s),
				pos + Vector2(2.8 * s, 0.0),
				pos + Vector2(0.0, 2.8 * s),
				pos + Vector2(-2.8 * s, 0.0),
			])
			draw_colored_polygon(core_pts, Color(0.62, 0.94, 1.0, alpha))
			draw_circle(pos, 1.2 * s, Color(1.0, 1.0, 1.0, alpha))
		elif kind == "berry":
			# +1 PP Leppa Berry icon with green leaves & crisp +1 indicator
			_draw_emote_badge(pos, s, alpha, Color(0.28, 0.78, 0.46), Color(1.0, 0.98, 0.88))
			# Plump crimson-gold berry body
			draw_circle(pos + Vector2(-2.4 * s, 1.4 * s), 3.6 * s, Color(0.92, 0.24, 0.28, alpha))
			draw_circle(pos + Vector2(-2.4 * s, 2.7 * s), 2.1 * s, Color(0.98, 0.76, 0.24, alpha))
			draw_circle(pos + Vector2(-3.6 * s, 0.2 * s), 1.1 * s, Color(1.0, 0.92, 0.90, alpha))
			# Twin bright green leaves on top
			draw_line(pos + Vector2(-2.4 * s, -1.9 * s), pos + Vector2(-5.0 * s, -4.2 * s), Color(0.22, 0.74, 0.34, alpha), 1.8 * s)
			draw_line(pos + Vector2(-2.4 * s, -1.9 * s), pos + Vector2(0.2 * s, -4.2 * s), Color(0.32, 0.84, 0.42, alpha), 1.8 * s)
			# Crisp side-by-side "+1" on right half of badge
			var plus_c: Color = Color(0.14, 0.58, 0.28, alpha)
			draw_line(pos + Vector2(1.2 * s, 0.4 * s), pos + Vector2(3.8 * s, 0.4 * s), plus_c, 1.4 * s)
			draw_line(pos + Vector2(2.5 * s, -0.9 * s), pos + Vector2(2.5 * s, 1.7 * s), plus_c, 1.4 * s)
			_draw_pixel_digit(1, pos + Vector2(4.2 * s, -1.8 * s), 0.92 * s, Color(0.12, 0.50, 0.24, alpha))
		else:
			# Generic "skill" badge tinted with Pokemon's accent color
			_draw_emote_badge(pos, s, alpha, _accent, _accent.lightened(0.78))
			var pulse_sz: float = (5.6 + sin(_time * 16.0) * 1.0) * s
			_draw_star(pos, pulse_sz, Color(_accent.r, _accent.g, _accent.b, alpha))
			draw_circle(pos, 2.0 * s, Color(1.0, 1.0, 1.0, alpha))

	func _draw_sleep_zzz(s: float) -> void:
		# 3 staggered floating pixel-art "Z" glyphs drifting gently up-right
		for k in range(3):
			var ph: float = fmod(_time * 0.58 + float(k) * 0.333, 1.0)
			var fade_in: float = clampf(ph / 0.18, 0.0, 1.0)
			var fade_out: float = clampf((1.0 - ph) / 0.28, 0.0, 1.0)
			var a: float = fade_in * fade_out * 0.95
			if a <= 0.02:
				continue
			var zx: float = (7.0 + ph * 14.0 + sin(_time * 2.6 + float(k) * 2.1) * 2.2) * s
			var zy: float = (-14.0 - ph * 24.0) * s
			var px: float = (1.15 + ph * 0.95) * s
			var fill_col: Color = Color(0.90, 0.96, 1.0, a) if (k % 2 == 0) else Color(0.78, 0.88, 1.0, a)
			var out_col: Color = Color(0.10, 0.13, 0.26, a * 0.92)
			_draw_pixel_z(Vector2(zx, zy), px, fill_col, out_col)

	func _draw_pixel_z(top_left: Vector2, px: float, fill_col: Color, outline_col: Color) -> void:
		var bits: Array[String] = [
			"1111",
			"0010",
			"0100",
			"1000",
			"1111",
		]
		var pad: float = px * 0.55
		for r in range(bits.size()):
			var row_str: String = bits[r]
			for c in range(row_str.length()):
				if row_str[c] == "1":
					var p: Vector2 = top_left + Vector2(float(c) * px, float(r) * px)
					draw_rect(Rect2(p - Vector2(pad, pad), Vector2(px + pad * 2.0, px + pad * 2.0)), outline_col, true)
		for r in range(bits.size()):
			var row_str: String = bits[r]
			for c in range(row_str.length()):
				if row_str[c] == "1":
					var p: Vector2 = top_left + Vector2(float(c) * px, float(r) * px)
					draw_rect(Rect2(p, Vector2(px, px)), fill_col, true)

	func _draw_parked_badge(s: float) -> void:
		var num_val: int = _parked_slot_index + 1
		var num_str: String = str(num_val)
		var bob: float = sin(_time * 2.4) * 1.1 * s
		var anchor: Vector2 = Vector2(-14.5 * s, (-23.0 + bob) * s)
		var px: float = 1.65 * s
		var digit_w: float = 3.0 * px
		var gap: float = 1.0 * px
		var total_w: float = float(num_str.length()) * digit_w + float(maxi(0, num_str.length() - 1)) * gap
		var total_h: float = 5.0 * px
		var pill_w: float = maxf(11.5 * s, total_w + 5.0 * s)
		var pill_h: float = maxf(11.5 * s, total_h + 4.4 * s)
		var outer_r: Rect2 = Rect2(anchor - Vector2(pill_w * 0.5 + 1.2 * s, pill_h * 0.5 + 1.2 * s), Vector2(pill_w + 2.4 * s, pill_h + 2.4 * s))
		var rim_r: Rect2 = Rect2(anchor - Vector2(pill_w * 0.5, pill_h * 0.5), Vector2(pill_w, pill_h))
		var inner_r: Rect2 = Rect2(anchor - Vector2(pill_w * 0.5 - 1.3 * s, pill_h * 0.5 - 1.3 * s), Vector2(pill_w - 2.6 * s, pill_h - 2.6 * s))
		draw_rect(outer_r, Color(0.06, 0.08, 0.14, 0.88), true)
		draw_rect(rim_r, Color(_accent.r, _accent.g, _accent.b, 0.86), true)
		draw_rect(inner_r, Color(0.11, 0.14, 0.24, 0.94), true)
		var start_x: float = anchor.x - total_w * 0.5
		var start_y: float = anchor.y - total_h * 0.5
		for idx in range(num_str.length()):
			var d: int = int(num_str.substr(idx, 1))
			_draw_pixel_digit(d, Vector2(start_x + float(idx) * (digit_w + gap), start_y), px, Color(0.98, 0.96, 0.88, 0.96))

	func _draw_pixel_digit(digit: int, top_left: Vector2, px: float, col: Color) -> void:
		var glyphs: Dictionary = {
			0: ["111", "101", "101", "101", "111"],
			1: ["010", "110", "010", "010", "111"],
			2: ["111", "001", "111", "100", "111"],
			3: ["111", "001", "111", "001", "111"],
			4: ["101", "101", "111", "001", "001"],
			5: ["111", "100", "111", "001", "111"],
			6: ["111", "100", "111", "101", "111"],
			7: ["111", "001", "001", "010", "010"],
			8: ["111", "101", "111", "101", "111"],
			9: ["111", "101", "111", "001", "111"],
		}
		var rows_arr: Variant = glyphs.get(clampi(digit, 0, 9), glyphs[0])
		if rows_arr is Array:
			var arr: Array = rows_arr as Array
			for r in range(arr.size()):
				var row_str: String = str(arr[r])
				for c in range(row_str.length()):
					if row_str[c] == "1":
						draw_rect(Rect2(top_left + Vector2(float(c) * px, float(r) * px), Vector2(px, px)), col, true)

	func _draw_bump_emote(anchor: Vector2, s: float, alpha: float) -> void:
		# Crisp comic speech badge with red "!" and blue sweat drop
		var bg: Color = Color(1.0, 0.98, 0.94, alpha * 0.95)
		var border: Color = Color(0.18, 0.12, 0.16, alpha * 0.95)
		var red: Color = Color(0.95, 0.22, 0.24, alpha)
		draw_circle(anchor, 10.5 * s, border)
		draw_circle(anchor, 8.8 * s, bg)
		draw_rect(Rect2(anchor + Vector2(-1.8 * s, -6.0 * s), Vector2(3.6 * s, 7.2 * s)), red, true)
		draw_rect(Rect2(anchor + Vector2(-1.8 * s, 2.6 * s), Vector2(3.6 * s, 3.2 * s)), red, true)
		# Sweat drop to the right
		var drop: Vector2 = anchor + Vector2(13.0 * s, 4.0 * s + sin(_time * 18.0) * 2.0 * s)
		var drop_pts: PackedVector2Array = PackedVector2Array([
			drop + Vector2(0.0, -4.5 * s),
			drop + Vector2(3.2 * s, 1.8 * s),
			drop + Vector2(0.0, 4.5 * s),
			drop + Vector2(-3.2 * s, 1.8 * s),
		])
		draw_colored_polygon(drop_pts, Color(0.36, 0.78, 1.0, alpha))

	func _draw_victory_emote(anchor: Vector2, s: float, alpha: float) -> void:
		var bob: float = sin(_time * 10.0) * 3.5 * s
		var pos: Vector2 = anchor + Vector2(0.0, bob)
		# Golden 4-point sparkles
		_draw_star(pos + Vector2(-14.0 * s, 2.0 * s), (5.5 + sin(_time * 14.0) * 1.5) * s, Color(1.0, 0.90, 0.28, alpha))
		_draw_star(pos + Vector2(14.0 * s, -3.0 * s), (4.8 + cos(_time * 14.0) * 1.5) * s, Color(1.0, 0.72, 0.34, alpha))
		# Musical note in center
		var note_col: Color = Color(1.0, 0.88, 0.22, alpha)
		var outline: Color = Color(0.24, 0.14, 0.04, alpha)
		draw_circle(pos + Vector2(-3.0 * s, 4.0 * s), 4.4 * s, outline)
		draw_circle(pos + Vector2(-3.0 * s, 4.0 * s), 3.2 * s, note_col)
		draw_line(pos + Vector2(0.0, 3.0 * s), pos + Vector2(0.0, -8.0 * s), outline, 3.8 * s)
		draw_line(pos + Vector2(0.0, 3.0 * s), pos + Vector2(0.0, -8.0 * s), note_col, 2.2 * s)
		draw_line(pos + Vector2(0.0, -8.0 * s), pos + Vector2(7.0 * s, -5.0 * s), outline, 4.0 * s)
		draw_line(pos + Vector2(0.0, -8.0 * s), pos + Vector2(7.0 * s, -5.0 * s), note_col, 2.4 * s)

	func _draw_star(center: Vector2, rad: float, col: Color) -> void:
		var inner: float = rad * 0.34
		var pts: PackedVector2Array = PackedVector2Array([
			center + Vector2(0.0, -rad),
			center + Vector2(inner, -inner),
			center + Vector2(rad, 0.0),
			center + Vector2(inner, inner),
			center + Vector2(0.0, rad),
			center + Vector2(-inner, inner),
			center + Vector2(-rad, 0.0),
			center + Vector2(-inner, -inner),
		])
		draw_colored_polygon(pts, col)
