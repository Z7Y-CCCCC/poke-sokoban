class_name BoardRenderer
extends Node2D

## Full V3.0 Pokémon Squad Co-op & Chemistry Engine board renderer & choreographer.
## Renders all 12 chapter biomes, 3D-shadowed walls, dynamic mutable terrain tiles
## (goals, ice, thin ice, berry tiles, one-way ledges, water, wood bridges, thorns,
## lava, electric coils & gates, braziers & fire gates, wind currents, dual warp pairs,
## pressure plates & laser gates, and even/odd parity phase gates), UID-tracked typed
## BoulderActors, solo or multi-actor Squad Co-op PokemonActors with idle personality,
## 12-biome ambient particles, 10-Pokémon elemental skill VFX, and hint overlays.

signal animation_finished

const TILE_SIZE: float = 64.0
const BASE_TILE_PX: float = 32.0
const TILE_SCALE: float = TILE_SIZE / BASE_TILE_PX

const BIOME_PALETTES: Dictionary = {
	"viridian_forest": {
		"frame_outer": Color(0.10, 0.24, 0.14, 1.0),
		"frame_inner": Color(0.28, 0.56, 0.27, 1.0),
		"frame_trim": Color(0.76, 0.88, 0.44, 0.94),
		"shadow": Color(0.03, 0.08, 0.05, 0.50),
	},
	"mt_moon": {
		"frame_outer": Color(0.08, 0.16, 0.30, 1.0),
		"frame_inner": Color(0.22, 0.42, 0.68, 1.0),
		"frame_trim": Color(0.56, 0.86, 1.0, 0.92),
		"shadow": Color(0.02, 0.06, 0.14, 0.54),
	},
	"vermilion_ember": {
		"frame_outer": Color(0.24, 0.10, 0.09, 1.0),
		"frame_inner": Color(0.62, 0.22, 0.14, 1.0),
		"frame_trim": Color(1.0, 0.64, 0.24, 0.94),
		"shadow": Color(0.10, 0.03, 0.02, 0.56),
	},
	"seafoam_ice": {
		"frame_outer": Color(0.08, 0.22, 0.34, 1.0),
		"frame_inner": Color(0.26, 0.58, 0.78, 1.0),
		"frame_trim": Color(0.76, 0.96, 1.0, 0.94),
		"shadow": Color(0.02, 0.08, 0.16, 0.50),
	},
	"violet_wind": {
		"frame_outer": Color(0.10, 0.24, 0.24, 1.0),
		"frame_inner": Color(0.28, 0.58, 0.54, 1.0),
		"frame_trim": Color(0.84, 0.96, 0.66, 0.92),
		"shadow": Color(0.03, 0.09, 0.09, 0.48),
	},
	"goldenrod_prism": {
		"frame_outer": Color(0.16, 0.13, 0.32, 1.0),
		"frame_inner": Color(0.42, 0.34, 0.68, 1.0),
		"frame_trim": Color(1.0, 0.86, 0.42, 0.94),
		"shadow": Color(0.06, 0.04, 0.14, 0.52),
	},
	"saffron_psychic": {
		"frame_outer": Color(0.24, 0.09, 0.28, 1.0),
		"frame_inner": Color(0.58, 0.24, 0.68, 1.0),
		"frame_trim": Color(0.95, 0.62, 1.0, 0.92),
		"shadow": Color(0.09, 0.02, 0.12, 0.54),
	},
	"fuchsia_fortress": {
		"frame_outer": Color(0.22, 0.10, 0.18, 1.0),
		"frame_inner": Color(0.48, 0.24, 0.38, 1.0),
		"frame_trim": Color(0.96, 0.62, 0.78, 0.92),
		"shadow": Color(0.08, 0.03, 0.06, 0.54),
	},
	"blackthorn_dragon": {
		"frame_outer": Color(0.08, 0.18, 0.16, 1.0),
		"frame_inner": Color(0.18, 0.48, 0.38, 1.0),
		"frame_trim": Color(0.94, 0.82, 0.38, 0.94),
		"shadow": Color(0.02, 0.06, 0.06, 0.56),
	},
	"victory_road": {
		"frame_outer": Color(0.18, 0.12, 0.14, 1.0),
		"frame_inner": Color(0.58, 0.24, 0.18, 1.0),
		"frame_trim": Color(1.0, 0.84, 0.34, 0.96),
		"shadow": Color(0.08, 0.03, 0.03, 0.56),
	},
	"twinleaf_coop": {
		"frame_outer": Color(0.11, 0.22, 0.36, 1.0),
		"frame_inner": Color(0.32, 0.56, 0.80, 1.0),
		"frame_trim": Color(0.98, 0.91, 0.58, 0.95),
		"shadow": Color(0.04, 0.08, 0.16, 0.50),
	},
	"mt_silver_master": {
		"frame_outer": Color(0.09, 0.11, 0.17, 1.0),
		"frame_inner": Color(0.34, 0.41, 0.54, 1.0),
		"frame_trim": Color(0.86, 0.93, 1.0, 0.95),
		"shadow": Color(0.02, 0.03, 0.07, 0.58),
	},
}

const POKE_ELEMENT_COLORS: Dictionary = {
	"0025": Color(1.0, 0.88, 0.20, 1.0),   # Pikachu - Electric
	"0004": Color(1.0, 0.44, 0.14, 1.0),   # Charmander - Fire
	"0001": Color(0.30, 0.84, 0.42, 1.0),  # Bulbasaur - Grass/Vine
	"0007": Color(0.24, 0.78, 1.0, 1.0),   # Squirtle - Water
	"0133": Color(1.0, 0.78, 0.34, 1.0),   # Eevee - Quick Attack
	"0066": Color(1.0, 0.56, 0.26, 1.0),   # Machop - Fighting/Power
	"0094": Color(0.62, 0.38, 0.96, 1.0),  # Gengar - Shadow Phase
	"0448": Color(0.24, 0.62, 1.0, 1.0),   # Lucario - Aura Push
	"0151": Color(0.98, 0.48, 0.78, 1.0),  # Mew - Telekinetic Swap
	"0471": Color(0.30, 0.84, 1.0, 1.0),   # Glaceon - Ice Beam
}

const POKE_SKILL_EMOTES: Dictionary = {
	"0025": "electric",
	"0004": "fire",
	"0001": "vine",
	"0007": "water",
	"0133": "vault",
	"0066": "power",
	"0094": "shadow",
	"0448": "aura",
	"0151": "psychic",
	"0471": "ice",
}

# Public contract properties
var is_animating: bool = false
var player_actor: PokemonActor = null
var biome: String = "viridian_forest"
var board_width: int = 0
var board_height: int = 0

# Internal board state
var _rules: LevelRules = null
var _pokemon_id: String = "0025"
var _has_avail_rect: bool = false
var _last_avail_rect: Rect2 = Rect2()

# Layer nodes
var _layers_ready: bool = false
var _board_root: Node2D = null
var _backdrop_layer: _BoardBackdrop = null
var _floor_layer: Node2D = null
var _wall_layer: Node2D = null
var _wall_shadow_layer: _WallShadowOverlay = null
var _interactive_layer: Node2D = null
var _tile_anim_overlay: _TileAnimOverlay = null
var _actor_layer: Node2D = null
var _ambient_layer: _AmbientParticlesLayer = null
var _fx_layer: _BoardEffectsLayer = null

# Dynamic runtime references
var _squad_actors: Dictionary = {}          # pid: String -> PokemonActor (Squad Co-op mode)
var _crate_actors: Dictionary = {}          # uid: int -> BoulderActor
var _dynamic_tile_sprites: Dictionary = {}  # Vector2i -> Sprite2D

# Cached interactive/dynamic tile textures
var _tex_goal_idle: Texture2D = null
var _tex_goal_active: Texture2D = null
var _tex_ice: Texture2D = null
var _tex_thin_ice: Texture2D = null
var _tex_berry: Texture2D = null
var _tex_ledge_down: Texture2D = null
var _tex_ledge_up: Texture2D = null
var _tex_ledge_left: Texture2D = null
var _tex_ledge_right: Texture2D = null
var _tex_phase_even_open: Texture2D = null
var _tex_phase_even_closed: Texture2D = null
var _tex_phase_odd_open: Texture2D = null
var _tex_phase_odd_closed: Texture2D = null
var _tex_water: Texture2D = null
var _tex_water_alt: Texture2D = null
var _tex_wood_bridge: Texture2D = null
var _tex_thorns: Texture2D = null
var _tex_lava: Texture2D = null
var _tex_coil_off: Texture2D = null
var _tex_coil_on: Texture2D = null
var _tex_elec_gate_closed: Texture2D = null
var _tex_elec_gate_open: Texture2D = null
var _tex_brazier_off: Texture2D = null
var _tex_brazier_on: Texture2D = null
var _tex_fire_gate_closed: Texture2D = null
var _tex_fire_gate_open: Texture2D = null
var _tex_wind_up: Texture2D = null
var _tex_wind_down: Texture2D = null
var _tex_wind_left: Texture2D = null
var _tex_wind_right: Texture2D = null
var _tex_warp_a: Texture2D = null
var _tex_warp_b: Texture2D = null
var _tex_warp_c: Texture2D = null
var _tex_warp_d: Texture2D = null
var _tex_plate_off: Texture2D = null
var _tex_plate_on: Texture2D = null
var _tex_gate_closed: Texture2D = null
var _tex_gate_open: Texture2D = null

# Active animation & shake state
var _active_tweens: Array[Tween] = []
var _pop_tween: Tween = null
var _pending_tweens: int = 0
var _active_result: Dictionary = {}
var _active_rules: LevelRules = null
var _post_sync_berry_pids: Array[String] = []
var _facing_dir_vec: Vector2i = Vector2i.DOWN
var _shake_intensity: float = 0.0
var _shake_timer: float = 0.0
var _shake_duration: float = 0.01


# =============================================================================
# LIFECYCLE & LAYER CONSTRUCTION
# =============================================================================

func _ready() -> void:
	_ensure_layers()


func _ensure_layers() -> void:
	if _layers_ready:
		return
	_layers_ready = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	_load_common_textures()

	_board_root = Node2D.new()
	_board_root.name = "BoardRoot"
	_board_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_board_root)

	_backdrop_layer = _BoardBackdrop.new()
	_backdrop_layer.name = "BackdropLayer"
	_backdrop_layer.z_index = -10
	_board_root.add_child(_backdrop_layer)

	_floor_layer = Node2D.new()
	_floor_layer.name = "FloorLayer"
	_floor_layer.z_index = 0
	_board_root.add_child(_floor_layer)

	_wall_layer = Node2D.new()
	_wall_layer.name = "WallLayer"
	_wall_layer.z_index = 1
	_board_root.add_child(_wall_layer)

	_wall_shadow_layer = _WallShadowOverlay.new()
	_wall_shadow_layer.name = "WallShadowLayer"
	_wall_shadow_layer.z_index = 2
	_board_root.add_child(_wall_shadow_layer)

	_interactive_layer = Node2D.new()
	_interactive_layer.name = "InteractiveLayer"
	_interactive_layer.z_index = 3
	_board_root.add_child(_interactive_layer)

	_tile_anim_overlay = _TileAnimOverlay.new()
	_tile_anim_overlay.name = "TileAnimOverlay"
	_tile_anim_overlay.z_index = 4
	_board_root.add_child(_tile_anim_overlay)

	_actor_layer = Node2D.new()
	_actor_layer.name = "ActorLayer"
	_actor_layer.z_index = 6
	_actor_layer.y_sort_enabled = true
	_board_root.add_child(_actor_layer)

	_ambient_layer = _AmbientParticlesLayer.new()
	_ambient_layer.name = "AmbientLayer"
	_ambient_layer.z_index = 8
	_board_root.add_child(_ambient_layer)

	_fx_layer = _BoardEffectsLayer.new()
	_fx_layer.name = "FxLayer"
	_fx_layer.z_index = 10
	_board_root.add_child(_fx_layer)


func _load_common_textures() -> void:
	_tex_goal_idle = PokemonActor.load_tex("assets/tiles/goal_pad.png")
	_tex_goal_active = PokemonActor.load_tex("assets/tiles/goal_pad_active.png")
	_tex_ice = PokemonActor.load_tex("assets/tiles/ice_tile.png")
	_tex_thin_ice = PokemonActor.load_tex("assets/tiles/thin_ice.png")
	_tex_berry = PokemonActor.load_tex("assets/tiles/berry_tile.png")
	_tex_ledge_down = PokemonActor.load_tex("assets/tiles/ledge_down.png")
	_tex_ledge_up = PokemonActor.load_tex("assets/tiles/ledge_up.png")
	_tex_ledge_left = PokemonActor.load_tex("assets/tiles/ledge_left.png")
	_tex_ledge_right = PokemonActor.load_tex("assets/tiles/ledge_right.png")
	_tex_phase_even_open = PokemonActor.load_tex("assets/tiles/phase_even_open.png")
	_tex_phase_even_closed = PokemonActor.load_tex("assets/tiles/phase_even_closed.png")
	_tex_phase_odd_open = PokemonActor.load_tex("assets/tiles/phase_odd_open.png")
	_tex_phase_odd_closed = PokemonActor.load_tex("assets/tiles/phase_odd_closed.png")
	_tex_water = PokemonActor.load_tex("assets/tiles/water_tile.png")
	_tex_water_alt = PokemonActor.load_tex("assets/tiles/water_tile_alt.png")
	if _tex_water_alt == null:
		_tex_water_alt = _tex_water
	_tex_wood_bridge = PokemonActor.load_tex("assets/tiles/wood_bridge.png")
	_tex_thorns = PokemonActor.load_tex("assets/tiles/thorns_tile.png")
	_tex_lava = PokemonActor.load_tex("assets/tiles/lava_tile.png")
	_tex_coil_off = PokemonActor.load_tex("assets/tiles/coil_off.png")
	_tex_coil_on = PokemonActor.load_tex("assets/tiles/coil_on.png")
	_tex_elec_gate_closed = PokemonActor.load_tex("assets/tiles/elec_gate_closed.png")
	_tex_elec_gate_open = PokemonActor.load_tex("assets/tiles/elec_gate_open.png")
	_tex_brazier_off = PokemonActor.load_tex("assets/tiles/brazier_off.png")
	_tex_brazier_on = PokemonActor.load_tex("assets/tiles/brazier_on.png")
	_tex_fire_gate_closed = PokemonActor.load_tex("assets/tiles/fire_gate_closed.png")
	_tex_fire_gate_open = PokemonActor.load_tex("assets/tiles/fire_gate_open.png")
	_tex_wind_up = PokemonActor.load_tex("assets/tiles/wind_up.png")
	_tex_wind_down = PokemonActor.load_tex("assets/tiles/wind_down.png")
	_tex_wind_left = PokemonActor.load_tex("assets/tiles/wind_left.png")
	_tex_wind_right = PokemonActor.load_tex("assets/tiles/wind_right.png")
	_tex_warp_a = PokemonActor.load_tex("assets/tiles/warp_a.png")
	_tex_warp_b = PokemonActor.load_tex("assets/tiles/warp_b.png")
	_tex_warp_c = PokemonActor.load_tex("assets/tiles/warp_c.png")
	_tex_warp_d = PokemonActor.load_tex("assets/tiles/warp_d.png")
	_tex_plate_off = PokemonActor.load_tex("assets/tiles/plate_off.png")
	_tex_plate_on = PokemonActor.load_tex("assets/tiles/plate_on.png")
	_tex_gate_closed = PokemonActor.load_tex("assets/tiles/gate_closed.png")
	_tex_gate_open = PokemonActor.load_tex("assets/tiles/gate_open.png")


func _process(delta: float) -> void:
	if _board_root == null:
		return
	if _shake_timer > 0.0:
		_shake_timer = maxf(0.0, _shake_timer - delta)
		if _shake_timer <= 0.0:
			_shake_intensity = 0.0
			_board_root.position = Vector2.ZERO
		else:
			var decay: float = _shake_timer / maxf(0.001, _shake_duration)
			var mag: float = _shake_intensity * decay
			_board_root.position = Vector2(randf_range(-mag, mag), randf_range(-mag, mag))
	else:
		_shake_intensity = 0.0
		if _board_root.position != Vector2.ZERO:
			_board_root.position = Vector2.ZERO


# =============================================================================
# PUBLIC CONTRACT API
# =============================================================================

func load_board(rules: LevelRules, pokemon_id: String = "") -> void:
	_ensure_layers()
	_cancel_active_animations()

	if rules == null:
		return

	_rules = rules
	var resolved_poke: String = pokemon_id
	if resolved_poke.is_empty():
		resolved_poke = rules.active_pokemon
	if resolved_poke.is_empty():
		resolved_poke = LevelRules.POKE_PIKACHU
	_pokemon_id = resolved_poke

	var raw_biome: String = rules.biome
	if raw_biome.is_empty():
		raw_biome = str(rules.level_data.get("biome", "viridian_forest"))
	biome = raw_biome if BIOME_PALETTES.has(raw_biome) else "viridian_forest"

	board_width = rules.width
	board_height = rules.height

	_clear_board_children()

	var floor_a: Texture2D = PokemonActor.load_tex("assets/tiles/%s_floor.png" % biome)
	var floor_b: Texture2D = PokemonActor.load_tex("assets/tiles/%s_floor_alt.png" % biome)
	var wall_tex: Texture2D = PokemonActor.load_tex("assets/tiles/%s_wall.png" % biome)
	if floor_a == null:
		floor_a = PokemonActor.load_tex("assets/tiles/viridian_forest_floor.png")
	if floor_b == null:
		floor_b = floor_a
	if wall_tex == null:
		wall_tex = PokemonActor.load_tex("assets/tiles/viridian_forest_wall.png")

	var occupied_cells: Array[Vector2i] = []
	var south_shadows: Array[Vector2i] = []
	var east_shadows: Array[Vector2i] = []

	for y: int in range(board_height):
		for x: int in range(board_width):
			var pos: Vector2i = Vector2i(x, y)
			var ch: String = rules.get_tile(pos)
			if ch == " ":
				continue

			occupied_cells.append(pos)
			var world_pos: Vector2 = _grid_to_world(pos)

			if ch == "#":
				var wall_sp: Sprite2D = _make_tile_sprite(wall_tex, world_pos)
				_wall_layer.add_child(wall_sp)
			else:
				# Crisp checkerboard floor underneath every non-wall cell
				var f_tex: Texture2D = floor_a if ((x + y) % 2 == 0) else floor_b
				var floor_sp: Sprite2D = _make_tile_sprite(f_tex, world_pos)
				_floor_layer.add_child(floor_sp)

				# 3D wall contact shadows from north and west walls
				if y > 0 and rules.get_tile(Vector2i(x, y - 1)) == "#":
					south_shadows.append(pos)
				if x > 0 and rules.get_tile(Vector2i(x - 1, y)) == "#":
					east_shadows.append(pos)

	var palette: Dictionary = BIOME_PALETTES.get(biome, BIOME_PALETTES["viridian_forest"]) as Dictionary
	_backdrop_layer.configure(board_width, board_height, TILE_SIZE, occupied_cells, palette)
	_wall_shadow_layer.configure(TILE_SIZE, south_shadows, east_shadows)
	_ambient_layer.configure(biome, Vector2(float(board_width) * TILE_SIZE, float(board_height) * TILE_SIZE))

	# Spawn player PokemonActor(s): multi-actor Squad Co-op vs single Solo actor
	if rules.is_squad_mode and not rules.party.is_empty():
		for i: int in range(rules.party.size()):
			var pid: String = rules.party[i]
			var s_actor: PokemonActor = PokemonActor.new()
			s_actor.name = "SquadPokemon_%s" % pid
			_actor_layer.add_child(s_actor)
			s_actor.setup(pid, TILE_SCALE)
			s_actor.idle_personality_enabled = true
			s_actor.set_facing_dir8(PokemonActor.Dir8.DOWN, false)
			s_actor.play_action("idle")
			_squad_actors[pid] = s_actor
		if _squad_actors.has(_pokemon_id):
			player_actor = _squad_actors[_pokemon_id] as PokemonActor
		else:
			_pokemon_id = rules.party[0]
			player_actor = _squad_actors[_pokemon_id] as PokemonActor
	else:
		player_actor = PokemonActor.new()
		player_actor.name = "PlayerPokemon"
		_actor_layer.add_child(player_actor)
		player_actor.setup(_pokemon_id, TILE_SCALE)
		player_actor.idle_personality_enabled = true
		player_actor.set_facing_dir8(PokemonActor.Dir8.DOWN, false)
		player_actor.play_action("idle")

	# Populate typed crates & dynamic tiles via sync_instant
	sync_instant(rules, false)

	if _has_avail_rect:
		fit_to_rect(_last_avail_rect)


func fit_to_rect(avail_rect: Rect2) -> void:
	_ensure_layers()
	_has_avail_rect = true
	_last_avail_rect = avail_rect

	if board_width <= 0 or board_height <= 0:
		return
	if avail_rect.size.x <= 16.0 or avail_rect.size.y <= 16.0:
		return

	var board_w: float = float(board_width) * TILE_SIZE
	var board_h: float = float(board_height) * TILE_SIZE
	var padding: float = 28.0
	var usable_w: float = maxf(32.0, avail_rect.size.x - padding)
	var usable_h: float = maxf(32.0, avail_rect.size.y - padding)
	var raw_scale: float = minf(usable_w / board_w, usable_h / board_h)

	var final_scale: float = clampf(raw_scale, 0.25, 2.0)
	var integer_candidates: Array[float] = [2.0, 1.5, 1.0, 0.5]
	var chosen_integer: float = -1.0
	for cand: float in integer_candidates:
		if cand <= raw_scale + 0.001:
			chosen_integer = cand
			break

	if chosen_integer > 0.0 and chosen_integer >= raw_scale * 0.80:
		final_scale = chosen_integer
	else:
		var snapped_quarter: float = floorf(raw_scale * 4.0) * 0.25
		if snapped_quarter >= 0.5 and snapped_quarter >= raw_scale * 0.86:
			final_scale = snapped_quarter
		else:
			final_scale = maxf(0.25, floorf(raw_scale * 8.0) * 0.125)
	final_scale = clampf(final_scale, 0.25, 2.0)

	scale = Vector2(final_scale, final_scale)
	var scaled_size: Vector2 = Vector2(board_w, board_h) * final_scale
	position = Vector2(
		floorf(avail_rect.position.x + (avail_rect.size.x - scaled_size.x) * 0.5),
		floorf(avail_rect.position.y + (avail_rect.size.y - scaled_size.y) * 0.5)
	)


func sync_instant(rules: LevelRules, keep_facing: bool = true) -> void:
	_ensure_layers()
	_cancel_active_animations()
	if rules == null:
		return
	_rules = rules
	clear_hint_arrow()

	# Sync player actor(s) (Solo vs Squad Co-op)
	if rules.is_squad_mode and not rules.party.is_empty():
		var target_poke: String = rules.active_pokemon if not rules.active_pokemon.is_empty() else _pokemon_id
		if not rules.party.has(target_poke):
			target_poke = rules.party[0]
		_pokemon_id = target_poke

		for i: int in range(rules.party.size()):
			var pid: String = rules.party[i]
			var s_actor: PokemonActor = _squad_actors.get(pid, null) as PokemonActor
			if s_actor == null or not is_instance_valid(s_actor):
				s_actor = PokemonActor.new()
				s_actor.name = "SquadPokemon_%s" % pid
				_actor_layer.add_child(s_actor)
				s_actor.setup(pid, TILE_SCALE)
				_squad_actors[pid] = s_actor
			var is_active: bool = (pid == target_poke)
			var saved_dir_s: int = s_actor.get_target_dir8()
			var grid_pos: Vector2i = rules.get_pokemon_pos(pid)
			s_actor.idle_personality_enabled = true
			s_actor.set_parked_mode(not is_active, i)
			if keep_facing:
				s_actor.set_facing_dir8(saved_dir_s, false)
			else:
				s_actor.set_facing_dir8(PokemonActor.Dir8.DOWN, false)
			s_actor.position = _grid_to_world(grid_pos)
			s_actor.scale = Vector2.ONE
			s_actor.rotation = 0.0
			s_actor.modulate = Color.WHITE
			_sync_actor_terrain_patch(s_actor, rules, grid_pos)
			var cur_act: String = s_actor.get_current_action()
			if is_active:
				if cur_act != "idle":
					s_actor.play_action("idle")
				s_actor.reset_transient_fx()
			else:
				if not keep_facing or not (cur_act in ["idle", "sleep", "pose"]):
					s_actor.play_action("idle")
				s_actor.reset_transient_fx()

		player_actor = _squad_actors.get(target_poke, null) as PokemonActor
		if not keep_facing:
			_facing_dir_vec = Vector2i.DOWN
		_refresh_facing_indicator(true)
	elif player_actor != null:
		var saved_dir: int = player_actor.get_target_dir8()
		var target_poke_solo: String = rules.active_pokemon if not rules.active_pokemon.is_empty() else _pokemon_id
		if target_poke_solo != _pokemon_id or target_poke_solo != player_actor.get_pokemon_id():
			_pokemon_id = target_poke_solo
			player_actor.setup(_pokemon_id, TILE_SCALE)
		player_actor.idle_personality_enabled = true
		player_actor.set_parked_mode(false, -1)
		if keep_facing:
			player_actor.set_facing_dir8(saved_dir, false)
		else:
			_facing_dir_vec = Vector2i.DOWN
			player_actor.set_facing_dir8(PokemonActor.Dir8.DOWN, false)

		player_actor.position = _grid_to_world(rules.player_pos)
		player_actor.scale = Vector2.ONE
		player_actor.rotation = 0.0
		player_actor.modulate = Color.WHITE
		_sync_player_terrain_patch(rules, rules.player_pos)
		if player_actor.get_current_action() != "idle":
			player_actor.play_action("idle")
		player_actor.reset_transient_fx()
		_refresh_facing_indicator(true)

	# Sync typed crates by UID (creates restored crates on undo, frees consumed crates)
	var active_uids: Dictionary = {}
	for c_dict: Dictionary in rules.crates:
		var uid: int = int(c_dict["uid"])
		var pos: Vector2i = c_dict["pos"] as Vector2i
		var kind: String = str(c_dict.get("kind", LevelRules.CRATE_WOOD))
		var is_ignited: bool = bool(c_dict.get("ignited", false))
		active_uids[uid] = true

		var b_actor: BoulderActor = _crate_actors.get(uid, null) as BoulderActor
		if b_actor == null or not is_instance_valid(b_actor):
			b_actor = BoulderActor.new()
			b_actor.name = "Crate_%d" % uid
			_actor_layer.add_child(b_actor)
			b_actor.setup_crate(uid, kind, biome, is_ignited, TILE_SIZE)
			_crate_actors[uid] = b_actor
		elif b_actor.crate_kind != kind or b_actor.biome != biome:
			b_actor.setup_crate(uid, kind, biome, is_ignited, TILE_SIZE)

		b_actor.reset_visual_fx()
		b_actor.position = _grid_to_world(pos)
		b_actor.set_ignited(is_ignited, false)
		b_actor.set_on_goal(rules.is_goal(pos), false)

	var stale_uids: Array[int] = []
	for uid_var: Variant in _crate_actors.keys():
		var uid_k: int = int(uid_var)
		if not active_uids.has(uid_k):
			stale_uids.append(uid_k)
	for suid: int in stale_uids:
		var old_actor: BoulderActor = _crate_actors[suid] as BoulderActor
		_crate_actors.erase(suid)
		if old_actor != null and is_instance_valid(old_actor):
			if old_actor.get_parent() != null:
				old_actor.get_parent().remove_child(old_actor)
			old_actor.queue_free()

	_sync_dynamic_tiles(rules)


func change_pokemon(pokemon_id: String, on_water: bool = false, play_fx: bool = true) -> void:
	_ensure_layers()
	if pokemon_id.is_empty():
		return

	if _pop_tween != null and _pop_tween.is_valid():
		_pop_tween.kill()
	_pop_tween = null

	# Squad Co-op mode: smoothly park the old active teammate and focus/wake the newly active teammate in place
	if _rules != null and _rules.is_squad_mode and _squad_actors.has(pokemon_id):
		var old_pid: String = _pokemon_id
		var old_actor: PokemonActor = player_actor
		if old_actor != null and is_instance_valid(old_actor) and old_pid != pokemon_id:
			var old_slot: int = _rules.party.find(old_pid)
			old_actor.set_parked_mode(true, old_slot)
			_sync_actor_terrain_patch(old_actor, _rules, _rules.get_pokemon_pos(old_pid))

		_pokemon_id = pokemon_id
		player_actor = _squad_actors[pokemon_id] as PokemonActor
		if player_actor == null or not is_instance_valid(player_actor):
			return

		player_actor.idle_personality_enabled = true
		player_actor.set_parked_mode(false, -1)
		player_actor.wake_up()
		_sync_actor_terrain_patch(player_actor, _rules, _rules.get_pokemon_pos(pokemon_id))

		if play_fx:
			if _fx_layer != null:
				_fx_layer.spawn_squad_focus_burst(player_actor.position, _get_pokemon_element_color(_pokemon_id))
			if not is_animating and is_inside_tree():
				_pop_tween = create_tween()
				player_actor.scale = Vector2(0.84, 1.18)
				_pop_tween.tween_property(player_actor, "scale", Vector2(1.06, 0.96), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				_pop_tween.tween_property(player_actor, "scale", Vector2.ONE, 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_refresh_facing_indicator(not is_animating)
		return

	# Solo mode: swap species in place
	_pokemon_id = pokemon_id
	if player_actor == null:
		return

	var saved_dir: int = player_actor.get_target_dir8()
	var saved_action: String = player_actor.get_current_action()
	player_actor.setup(_pokemon_id, TILE_SCALE)
	player_actor.idle_personality_enabled = true
	player_actor.set_parked_mode(false, -1)
	player_actor.set_facing_dir8(saved_dir, false)
	if _rules != null:
		_sync_player_terrain_patch(_rules, _rules.player_pos)
	else:
		player_actor.set_surfing(on_water)

	var next_action: String = "idle"
	if saved_action == "victory":
		next_action = "victory"
	elif is_animating and (saved_action == "walk" or saved_action == "push" or saved_action == "slide"):
		next_action = saved_action
	player_actor.play_action(next_action)

	if play_fx:
		player_actor.show_emote("happy")
		if _fx_layer != null:
			_fx_layer.spawn_pokeball_burst(player_actor.position)
		if not is_animating and is_inside_tree():
			_pop_tween = create_tween()
			player_actor.scale = Vector2(0.72, 1.28)
			_pop_tween.tween_property(player_actor, "scale", Vector2(1.08, 0.94), 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			_pop_tween.tween_property(player_actor, "scale", Vector2.ONE, 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_refresh_facing_indicator(not is_animating)


func face_direction(dir_vec: Vector2i, smooth_turn: bool = true) -> void:
	_ensure_layers()
	if dir_vec != Vector2i.ZERO:
		_facing_dir_vec = dir_vec
	if player_actor != null and dir_vec != Vector2i.ZERO:
		player_actor.notify_player_activity()
		player_actor.set_facing_cardinal(dir_vec, smooth_turn)
	_refresh_facing_indicator(true)


func get_cardinal_dir_from_global(global_pos: Vector2) -> Vector2i:
	if player_actor == null or _board_root == null:
		return Vector2i.ZERO
	var local_pos: Vector2 = _board_root.to_local(global_pos)
	var delta: Vector2 = local_pos - player_actor.position
	if delta.length() < 8.0:
		return Vector2i.ZERO
	if absf(delta.x) >= absf(delta.y):
		return Vector2i(1, 0) if delta.x > 0.0 else Vector2i(-1, 0)
	return Vector2i(0, 1) if delta.y > 0.0 else Vector2i(0, -1)


func _refresh_facing_indicator(show_ind: bool) -> void:
	if _fx_layer == null:
		return
	if not show_ind or player_actor == null:
		_fx_layer.clear_facing_indicator()
		return
	_fx_layer.set_facing_indicator(
		player_actor.position,
		_facing_dir_vec,
		_get_pokemon_element_color(_pokemon_id),
		TILE_SIZE
	)


func _sync_player_terrain_patch(rules: LevelRules, grid_pos: Vector2i) -> void:
	_sync_actor_terrain_patch(player_actor, rules, grid_pos)


func _sync_actor_terrain_patch(actor: PokemonActor, rules: LevelRules, grid_pos: Vector2i) -> void:
	if actor == null or not is_instance_valid(actor) or rules == null:
		return
	var tile: String = rules.get_tile(grid_pos)
	var wind_dir: Vector2i = Vector2i.ZERO
	if LevelRules.WIND_DIRS.has(tile):
		wind_dir = LevelRules.WIND_DIRS[tile] as Vector2i
	actor.set_terrain_context(tile, wind_dir)


func cancel_active_animations() -> void:
	_cancel_active_animations()


func trigger_screen_shake(strength: float = 5.0, duration: float = 0.16) -> void:
	_shake_intensity = maxf(_shake_intensity, strength)
	_shake_duration = maxf(0.05, duration)
	_shake_timer = _shake_duration


func play_victory_celebration() -> void:
	_ensure_layers()
	clear_hint_arrow()
	_refresh_facing_indicator(false)
	if _rules != null and _rules.is_squad_mode and not _squad_actors.is_empty():
		for actor_var: Variant in _squad_actors.values():
			var s_actor: PokemonActor = actor_var as PokemonActor
			if s_actor != null and is_instance_valid(s_actor):
				s_actor.set_facing_dir8(PokemonActor.Dir8.DOWN, true)
				s_actor.play_action("victory", 1, 1.0)
				s_actor.show_emote("victory")
	elif player_actor != null:
		player_actor.set_facing_dir8(PokemonActor.Dir8.DOWN, true)
		player_actor.play_action("victory", 1, 1.0)
		player_actor.show_emote("victory")
	if _fx_layer != null:
		_fx_layer.spawn_victory_confetti(Vector2(float(board_width) * TILE_SIZE, float(board_height) * TILE_SIZE))


func show_hint_action(hint_info: Dictionary, rules: LevelRules) -> void:
	_ensure_layers()
	if _fx_layer == null:
		return
	if rules == null or not bool(hint_info.get("has_hint", false)):
		clear_hint_arrow()
		return

	var kind: String = str(hint_info.get("kind", ""))
	var dir_vec: Vector2i = hint_info.get("dir_vec", Vector2i.ZERO) as Vector2i
	var target_poke: String = str(hint_info.get("target_pokemon", rules.active_pokemon))
	var world_pos: Vector2 = _grid_to_world(rules.player_pos)

	if kind == "move":
		_fx_layer.set_hint_move(world_pos, dir_vec, TILE_SIZE)
	elif kind == "skill":
		var elem_col: Color = _get_pokemon_element_color(target_poke)
		_fx_layer.set_hint_skill(world_pos, dir_vec, elem_col, TILE_SIZE)
	elif kind == "switch":
		var sw_col: Color = _get_pokemon_element_color(target_poke)
		var sw_world: Vector2 = _grid_to_world(rules.get_pokemon_pos(target_poke)) if rules.is_squad_mode else world_pos
		_fx_layer.set_hint_switch(sw_world, sw_col, TILE_SIZE)
	else:
		clear_hint_arrow()


func show_hint_arrow(from_grid: Vector2i, dir_vec: Vector2i) -> void:
	_ensure_layers()
	if _fx_layer != null:
		_fx_layer.set_hint_move(_grid_to_world(from_grid), dir_vec, TILE_SIZE)


func clear_hint_arrow() -> void:
	if _fx_layer != null:
		_fx_layer.clear_hint()


# =============================================================================
# MOVE ANIMATION CHOREOGRAPHY
# =============================================================================

func animate_move_result(result: Dictionary, rules: LevelRules) -> void:
	_ensure_layers()
	_cancel_active_animations()
	if rules == null or player_actor == null:
		is_animating = false
		animation_finished.emit()
		return

	_rules = rules
	_active_result = result
	_active_rules = rules
	clear_hint_arrow()

	var dir_vec: Vector2i = result.get("dir_vec", Vector2i.ZERO) as Vector2i
	if dir_vec != Vector2i.ZERO:
		_facing_dir_vec = dir_vec
		player_actor.set_facing_cardinal(dir_vec, true)
	_refresh_facing_indicator(false)

	var moved: bool = bool(result.get("moved", false))
	if not moved:
		# Blocked / bump recoil while keeping the requested facing for effortless skill aiming
		is_animating = true
		player_actor.play_action("bump", 0, 1.0)
		player_actor.spawn_dust(dir_vec, false)
		trigger_screen_shake(4.4, 0.15)
		if not is_inside_tree():
			is_animating = false
			animation_finished.emit()
			return
		var bump_tw: Tween = _register_tween()
		bump_tw.tween_interval(0.18)
		return

	if not is_inside_tree():
		sync_instant(rules, true)
		animation_finished.emit()
		return

	is_animating = true
	_collect_berry_eaters(result, rules)
	var pushed: bool = bool(result.get("pushed", false))
	var ledge_hopped: bool = bool(result.get("player_ledge_hopped", false))
	if ledge_hopped:
		player_actor.play_action("leap", 0, 1.15)
		player_actor.spawn_dust(dir_vec, false)
	elif pushed:
		player_actor.play_action("push", 0, 1.0)
		player_actor.spawn_dust(dir_vec, true)
		trigger_screen_shake(3.2, 0.13)
	else:
		player_actor.play_action("walk", 1, 1.15)
		player_actor.spawn_dust(dir_vec, false)

	_animate_player_journey(result, rules, pushed, false, ledge_hopped, false, false, dir_vec)
	_animate_all_crate_moves(result, rules, dir_vec, false, false, 0.0)
	_schedule_reaction_fx(result, rules, 0.12)

	if _pending_tweens <= 0:
		var fallback_tw: Tween = _register_tween()
		fallback_tw.tween_interval(0.12)


# =============================================================================
# SKILL ANIMATION CHOREOGRAPHY
# =============================================================================

func animate_skill_result(result: Dictionary, rules: LevelRules) -> void:
	_ensure_layers()
	_cancel_active_animations()
	if rules == null or player_actor == null:
		is_animating = false
		animation_finished.emit()
		return

	_rules = rules
	_active_result = result
	_active_rules = rules
	clear_hint_arrow()

	var dir_vec: Vector2i = result.get("dir_vec", Vector2i.ZERO) as Vector2i
	if dir_vec != Vector2i.ZERO:
		_facing_dir_vec = dir_vec
		player_actor.set_facing_cardinal(dir_vec, true)
	_refresh_facing_indicator(false)

	var ok: bool = bool(result.get("ok", false))
	if not ok:
		is_animating = true
		player_actor.play_action("bump", 0, 1.0)
		player_actor.show_emote("bump")
		var fail_col: Color = _get_pokemon_element_color(rules.active_pokemon)
		if _fx_layer != null:
			_fx_layer.spawn_fizzle(player_actor.position + Vector2(dir_vec) * 20.0, fail_col)
		trigger_screen_shake(2.6, 0.12)
		if not is_inside_tree():
			is_animating = false
			animation_finished.emit()
			return
		var fail_tw: Tween = _register_tween()
		fail_tw.tween_interval(0.18)
		return

	if not is_inside_tree():
		sync_instant(rules, true)
		animation_finished.emit()
		return

	is_animating = true
	_collect_berry_eaters(result, rules)
	var skill_poke: String = str(result.get("skill_poke", rules.active_pokemon))
	if skill_poke.is_empty():
		skill_poke = rules.active_pokemon
	var element_col: Color = _get_pokemon_element_color(skill_poke)
	var skill_emote: String = str(POKE_SKILL_EMOTES.get(skill_poke, "skill"))

	var beam_segments: Array[Dictionary] = _extract_dict_array(result.get("beam_segments", []))
	var conducted_cells: Array[Vector2i] = _extract_vec2i_array(result.get("conducted_cells", []))
	var prism_hits: Array[Vector2i] = _extract_vec2i_array(result.get("prism_hits", []))
	var crate_moves: Array[Dictionary] = _extract_dict_array(result.get("crate_moves", []))
	var teammate_moves: Array[Dictionary] = _extract_dict_array(result.get("teammate_moves", []))
	var player_vaulted: bool = bool(result.get("player_vaulted", false))
	var player_phased: bool = bool(result.get("player_phased", false))
	var player_swapped: bool = bool(result.get("player_swapped", false))
	var player_moved: bool = bool(result.get("moved", false))

	if skill_poke == LevelRules.POKE_EEVEE and player_vaulted:
		player_actor.play_action("leap", 0, 1.20)
	elif skill_poke == LevelRules.POKE_BULBASAUR:
		player_actor.play_action("pull", 0, 1.20)
	else:
		player_actor.play_action("skill", 0, 1.15)
	player_actor.trigger_skill_aura(element_col)
	player_actor.show_emote(skill_emote)

	# 1. Elemental beams (Electric / Fire / Water / Vine / Aura / Psychic / Ice)
	var vine_target_node: Node2D = null
	if skill_poke == LevelRules.POKE_BULBASAUR:
		if not crate_moves.is_empty():
			var pulled_uid: int = int(crate_moves[0].get("uid", -1))
			vine_target_node = _crate_actors.get(pulled_uid, null) as Node2D
		elif not teammate_moves.is_empty():
			var pulled_pid: String = str(teammate_moves[0].get("pid", ""))
			vine_target_node = _squad_actors.get(pulled_pid, null) as Node2D

	if not beam_segments.is_empty() and _fx_layer != null:
		for seg: Dictionary in beam_segments:
			var seg_from: Vector2i = seg.get("from", rules.player_pos) as Vector2i
			var seg_to: Vector2i = seg.get("to", rules.player_pos) as Vector2i
			var elem: String = str(seg.get("element", ""))
			if elem == "vine":
				_fx_layer.spawn_vine_tether(_grid_to_world(seg_from), _grid_to_world(seg_to), vine_target_node, 0.36)
			elif elem == "aura":
				_fx_layer.spawn_beam(_grid_to_world(seg_from), _grid_to_world(seg_to), "aura")
				var aura_hit_world: Vector2 = _grid_to_world(seg_to)
				var aura_tw: Tween = _register_tween()
				aura_tw.tween_interval(0.09)
				aura_tw.tween_callback(func() -> void:
					if _fx_layer != null:
						_fx_layer.spawn_aura_shockwave(aura_hit_world, dir_vec)
					trigger_screen_shake(4.2, 0.15)
				)
				aura_tw.tween_interval(0.18)
			else:
				_fx_layer.spawn_beam(_grid_to_world(seg_from), _grid_to_world(seg_to), elem)

	# 1.5 Mew Telekinetic Swap twin psychic vortex rings at swap_from & swap_to
	if player_swapped and _fx_layer != null:
		var sw_from: Vector2i = result.get("swap_from", LevelRules.INVALID_POS) as Vector2i
		var sw_to: Vector2i = result.get("swap_to", LevelRules.INVALID_POS) as Vector2i
		if sw_from != LevelRules.INVALID_POS:
			_fx_layer.spawn_psychic_vortex(_grid_to_world(sw_from))
		if sw_to != LevelRules.INVALID_POS:
			_fx_layer.spawn_psychic_vortex(_grid_to_world(sw_to))

	# 2. Screen shake & signature bursts per Pokemon
	if skill_poke == LevelRules.POKE_PIKACHU:
		trigger_screen_shake(4.4, 0.18)
	elif skill_poke == LevelRules.POKE_CHARMANDER:
		trigger_screen_shake(3.6, 0.16)
	elif skill_poke == LevelRules.POKE_SQUIRTLE:
		trigger_screen_shake(2.6, 0.14)
	elif skill_poke == LevelRules.POKE_BULBASAUR:
		trigger_screen_shake(2.2, 0.12)
	elif skill_poke == LevelRules.POKE_EEVEE:
		player_actor.spawn_dust(dir_vec, true)
		trigger_screen_shake(2.4, 0.12)
	elif skill_poke == LevelRules.POKE_MACHOP:
		player_actor.spawn_dust(dir_vec, true)
		trigger_screen_shake(6.2, 0.22)
		if _fx_layer != null:
			var impact_pos: Vector2 = player_actor.position + Vector2(dir_vec) * (TILE_SIZE * 0.65)
			_fx_layer.spawn_power_shockwave(impact_pos, dir_vec)
	elif skill_poke == LevelRules.POKE_GENGAR:
		trigger_screen_shake(2.8, 0.14)
	elif skill_poke == LevelRules.POKE_LUCARIO:
		player_actor.spawn_dust(dir_vec, true)
		trigger_screen_shake(3.2, 0.14)
	elif skill_poke == LevelRules.POKE_MEW:
		trigger_screen_shake(2.6, 0.14)
	elif skill_poke == LevelRules.POKE_GLACEON:
		trigger_screen_shake(3.2, 0.15)

	# 3. Conducted electric network surge (water + metal + coils)
	if not conducted_cells.is_empty() and _fx_layer != null:
		var cond_tw: Tween = _register_tween()
		cond_tw.tween_interval(0.08)
		cond_tw.tween_callback(func() -> void:
			if _fx_layer != null:
				var world_cells: Array[Vector2] = []
				for cell: Vector2i in conducted_cells:
					world_cells.append(_grid_to_world(cell))
				_fx_layer.spawn_electric_network(conducted_cells, world_cells)
		)
		cond_tw.tween_interval(0.28)

	# 4. Prism refraction flashes & starbursts
	if not prism_hits.is_empty():
		var prism_tw: Tween = _register_tween()
		prism_tw.tween_interval(0.06)
		prism_tw.tween_callback(func() -> void:
			for p_pos: Vector2i in prism_hits:
				var c_info: Dictionary = rules.find_crate_at(p_pos)
				if not c_info.is_empty():
					var p_uid: int = int(c_info.get("uid", -1))
					var p_actor: BoulderActor = _crate_actors.get(p_uid, null) as BoulderActor
					if p_actor != null and is_instance_valid(p_actor):
						p_actor.play_prism_flash(element_col)
				if _fx_layer != null:
					_fx_layer.spawn_prism_starburst(_grid_to_world(p_pos), element_col)
		)
		prism_tw.tween_interval(0.24)

	# 5. Player movement (Eevee Vault, Machop Shove/Launch, Gengar Shadow Phase, Mew Swap)
	if player_vaulted or player_phased or player_swapped or player_moved:
		_animate_player_journey(
			result,
			rules,
			bool(result.get("pushed", false)),
			player_vaulted,
			false,
			player_phased,
			player_swapped,
			dir_vec
		)

	# 6. Crate movements (Vine Pull, Machop Double Shove / Launch, Fire Melt, Lucario Aura Push, Mew Swap)
	if not crate_moves.is_empty():
		var is_power_launch: bool = (skill_poke == LevelRules.POKE_MACHOP and crate_moves.size() == 1)
		var start_delay: float = 0.0
		if skill_poke == LevelRules.POKE_BULBASAUR:
			start_delay = 0.08
		elif skill_poke == LevelRules.POKE_CHARMANDER or skill_poke == LevelRules.POKE_LUCARIO:
			start_delay = 0.09
		_animate_all_crate_moves(result, rules, dir_vec, is_power_launch, player_swapped, start_delay)

	# 6.5 Parked Squad Teammate movements (Bulbasaur Vine Pull teammate, Mew Telekinetic Swap teammate)
	if not teammate_moves.is_empty():
		var tm_delay: float = 0.08 if skill_poke == LevelRules.POKE_BULBASAUR else 0.0
		_animate_teammate_moves(teammate_moves, rules, dir_vec, tm_delay)

	# 7. Terrain mutations, ignitions, extinguishes, wind shields, berries & gate pulses
	var fx_delay: float = 0.11 if (
		skill_poke == LevelRules.POKE_PIKACHU
		or skill_poke == LevelRules.POKE_CHARMANDER
		or skill_poke == LevelRules.POKE_SQUIRTLE
		or skill_poke == LevelRules.POKE_GLACEON
	) else 0.14
	_schedule_reaction_fx(result, rules, fx_delay)

	# 8. Master duration floor so beam-only skills shine cleanly
	var master_dur: float = 0.34
	if skill_poke == LevelRules.POKE_PIKACHU or skill_poke == LevelRules.POKE_GLACEON:
		master_dur = 0.36
	elif skill_poke == LevelRules.POKE_LUCARIO or skill_poke == LevelRules.POKE_MEW or skill_poke == LevelRules.POKE_GENGAR:
		master_dur = 0.30
	elif skill_poke == LevelRules.POKE_EEVEE or skill_poke == LevelRules.POKE_MACHOP:
		master_dur = 0.22
	var master_tw: Tween = _register_tween()
	master_tw.tween_interval(master_dur)


# =============================================================================
# PLAYER, CRATE, TEAMMATE & REACTION SUB-CHOREOGRAPHERS
# =============================================================================

func _collect_berry_eaters(result: Dictionary, rules: LevelRules) -> void:
	_post_sync_berry_pids.clear()
	if bool(result.get("ate_berry", false)):
		var b_pid: String = str(result.get("berry_pid", rules.active_pokemon))
		if b_pid.is_empty():
			b_pid = rules.active_pokemon
		if not _post_sync_berry_pids.has(b_pid):
			_post_sync_berry_pids.append(b_pid)
	var tm_moves: Array[Dictionary] = _extract_dict_array(result.get("teammate_moves", []))
	for tm: Dictionary in tm_moves:
		if bool(tm.get("ate_berry", false)):
			var t_pid: String = str(tm.get("pid", ""))
			if not t_pid.is_empty() and not _post_sync_berry_pids.has(t_pid):
				_post_sync_berry_pids.append(t_pid)


func _animate_player_journey(
	result: Dictionary,
	rules: LevelRules,
	pushed: bool,
	vaulted: bool,
	ledge_hopped: bool,
	phased: bool,
	swapped: bool,
	dir_vec: Vector2i
) -> void:
	var path: Array[Vector2i] = _extract_vec2i_array(result.get("player_path", []))
	var p_warped: bool = bool(result.get("player_warped", false))
	var p_warp_from: Vector2i = result.get("player_warp_from", LevelRules.INVALID_POS) as Vector2i
	var p_warp_to: Vector2i = result.get("player_warp_to", LevelRules.INVALID_POS) as Vector2i
	var is_squirtle: bool = (rules.active_pokemon == LevelRules.POKE_SQUIRTLE)

	var tw: Tween = _register_tween()
	if path.size() >= 2:
		player_actor.position = _grid_to_world(path[0])
		_sync_player_terrain_patch(rules, path[0])

		if vaulted:
			# Eevee Quick Attack: graceful parabolic hop arc over 2 tiles with golden afterimage trail
			var start_w: Vector2 = _grid_to_world(path[0])
			var land_w: Vector2 = _grid_to_world(path[1])
			var arc_height: float = 36.0
			var last_trail_step: Array[int] = [-1]
			if _fx_layer != null:
				_fx_layer.spawn_vault_trail(start_w, dir_vec, 1.0)
			var vault_cb: Callable = func(t: float) -> void:
				if player_actor == null or not is_instance_valid(player_actor):
					return
				var arc_y: float = -sin(t * PI) * arc_height
				player_actor.position = start_w.lerp(land_w, t) + Vector2(0.0, arc_y)
				var stretch: float = 1.0 + sin(t * PI) * 0.14
				player_actor.scale = Vector2(1.0 / stretch, stretch)
				var step_bucket: int = int(floor(t * 5.0))
				if step_bucket > last_trail_step[0] and step_bucket < 5:
					last_trail_step[0] = step_bucket
					if _fx_layer != null:
						_fx_layer.spawn_vault_trail(player_actor.position, dir_vec, 1.0 - t * 0.35)
			tw.tween_method(vault_cb, 0.0, 1.0, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			tw.tween_callback(func() -> void:
				if player_actor != null and is_instance_valid(player_actor):
					player_actor.scale = Vector2(1.14, 0.88)
					player_actor.spawn_dust(dir_vec, true)
					_sync_player_terrain_patch(rules, path[1])
			)
			tw.tween_property(player_actor, "scale", Vector2.ONE, 0.07).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		elif ledge_hopped:
			# One-way Jump Ledge Hop: crisp 2-tile parabolic hop arc over the cliff + landing dust
			var l_start_w: Vector2 = _grid_to_world(path[0])
			var l_land_w: Vector2 = _grid_to_world(path[1])
			var l_arc_h: float = 34.0
			var ledge_cb: Callable = func(t: float) -> void:
				if player_actor == null or not is_instance_valid(player_actor):
					return
				var arc_y: float = -sin(t * PI) * l_arc_h
				player_actor.position = l_start_w.lerp(l_land_w, t) + Vector2(0.0, arc_y)
				var stretch: float = 1.0 + sin(t * PI) * 0.12
				player_actor.scale = Vector2(1.0 / stretch, stretch)
			tw.tween_method(ledge_cb, 0.0, 1.0, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			tw.tween_callback(func() -> void:
				if player_actor != null and is_instance_valid(player_actor):
					player_actor.scale = Vector2(1.14, 0.86)
					player_actor.spawn_dust(dir_vec, true)
					_sync_player_terrain_patch(rules, path[1])
			)
			tw.tween_property(player_actor, "scale", Vector2.ONE, 0.07).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		elif phased:
			# Gengar Shadow Phase: dark-violet shadow dissolve, ghostly streak across obstacle, shadow emerge burst!
			var ph_start_w: Vector2 = _grid_to_world(path[0])
			var ph_land_w: Vector2 = _grid_to_world(path[1])
			if _fx_layer != null:
				_fx_layer.spawn_shadow_burst(ph_start_w)
				_fx_layer.spawn_shadow_streak(ph_start_w, ph_land_w)
			tw.tween_property(player_actor, "scale", Vector2(0.46, 1.36), 0.085).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.parallel().tween_property(player_actor, "modulate", Color(0.48, 0.20, 0.88, 0.18), 0.085)
			tw.tween_property(player_actor, "position", ph_land_w, 0.11).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
			tw.tween_callback(func() -> void:
				if _fx_layer != null:
					_fx_layer.spawn_shadow_burst(ph_land_w)
				if player_actor != null and is_instance_valid(player_actor):
					_sync_player_terrain_patch(rules, path[1])
			)
			tw.tween_property(player_actor, "scale", Vector2.ONE, 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(player_actor, "modulate", Color.WHITE, 0.10)
		elif swapped:
			# Mew Telekinetic Swap: shimmering psychic glide arc to swap destination
			var sw_start_w: Vector2 = _grid_to_world(path[0])
			var sw_land_w: Vector2 = _grid_to_world(path[1])
			var sw_delta: Vector2 = sw_land_w - sw_start_w
			var sw_perp: Vector2 = Vector2(-sw_delta.y, sw_delta.x).normalized() if sw_delta.length_squared() > 1.0 else Vector2.UP
			var swap_cb: Callable = func(t: float) -> void:
				if player_actor == null or not is_instance_valid(player_actor):
					return
				var arc_off: Vector2 = sw_perp * (sin(t * PI) * 20.0) + Vector2(0.0, -sin(t * PI) * 14.0)
				player_actor.position = sw_start_w.lerp(sw_land_w, t) + arc_off
				var pulse_s: float = sin(t * PI)
				player_actor.scale = Vector2(1.0 - pulse_s * 0.14, 1.0 + pulse_s * 0.14)
				player_actor.modulate = Color.WHITE.lerp(Color(1.22, 0.78, 1.18, 0.88), pulse_s)
			tw.tween_method(swap_cb, 0.0, 1.0, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
			tw.tween_callback(func() -> void:
				if player_actor != null and is_instance_valid(player_actor):
					player_actor.scale = Vector2.ONE
					player_actor.modulate = Color.WHITE
					_sync_player_terrain_patch(rules, path[1])
			)
		else:
			var step1_dur: float = 0.125 if pushed else 0.105
			var step1_target: Vector2 = _grid_to_world(path[1])
			tw.tween_property(
				player_actor,
				"position",
				step1_target,
				step1_dur
			).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			tw.tween_callback(func() -> void:
				if player_actor != null and is_instance_valid(player_actor):
					_sync_player_terrain_patch(rules, path[1])
			)

		# Post-step ice slide & wind drift segments
		if path.size() > 2:
			for idx: int in range(2, path.size()):
				var prev_cell: Vector2i = path[idx - 1]
				var cur_cell: Vector2i = path[idx]
				var seg_dir: Vector2i = cur_cell - prev_cell
				var prev_tile: String = rules.get_tile(prev_cell)
				var is_wind: bool = LevelRules.WIND_DIRS.has(prev_tile)
				var cur_is_water: bool = is_squirtle and rules.get_tile(cur_cell) == "W"
				var slide_target: Vector2 = _grid_to_world(cur_cell)
				var is_last_slide: bool = (idx == path.size() - 1)

				if idx == 2:
					tw.tween_callback(func() -> void:
						if player_actor != null and is_instance_valid(player_actor):
							if seg_dir != Vector2i.ZERO:
								player_actor.set_facing_cardinal(seg_dir, true)
							player_actor.play_action("slide", 1, 1.0)
							player_actor.spawn_dust(seg_dir, false)
					)
				elif is_wind and seg_dir != Vector2i.ZERO:
					tw.tween_callback(func() -> void:
						if player_actor != null and is_instance_valid(player_actor):
							player_actor.set_facing_cardinal(seg_dir, true)
						if _fx_layer != null:
							_fx_layer.spawn_wind_gust(_grid_to_world(prev_cell), seg_dir)
					)

				tw.tween_property(
					player_actor,
					"position",
					slide_target,
					0.056
				).set_trans(Tween.TRANS_LINEAR)

				if idx % 2 == 0 or is_last_slide or is_squirtle:
					tw.tween_callback(func() -> void:
						if player_actor != null and is_instance_valid(player_actor):
							if idx % 2 == 0 or is_last_slide:
								player_actor.spawn_dust(seg_dir, false)
							if is_squirtle:
								player_actor.set_surfing(cur_is_water)
					)

	# Dual-pair warp transition (1<->2 violet/cyan, 3<->4 emerald/gold)
	if p_warped and p_warp_to != LevelRules.INVALID_POS:
		var from_world: Vector2 = _grid_to_world(p_warp_from) if p_warp_from != LevelRules.INVALID_POS else player_actor.position
		var to_world: Vector2 = _grid_to_world(p_warp_to)
		var warp_pair: int = _get_warp_pair_id(rules, p_warp_from, p_warp_to)
		var warp_tint: Color = Color(1.45, 0.72, 1.85, 0.35) if warp_pair == 1 else Color(0.70, 1.55, 1.05, 0.35)
		tw.tween_callback(func() -> void:
			if _fx_layer != null:
				_fx_layer.spawn_warp_vortex(from_world, warp_pair)
		)
		tw.tween_property(player_actor, "scale", Vector2(0.16, 1.42), 0.085).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(player_actor, "modulate", warp_tint, 0.085)
		tw.tween_callback(func() -> void:
			if player_actor != null and is_instance_valid(player_actor):
				player_actor.position = to_world
				player_actor.show_emote("warp")
				if is_squirtle:
					player_actor.set_surfing(rules.get_tile(p_warp_to) == "W")
			if _fx_layer != null:
				_fx_layer.spawn_warp_vortex(to_world, warp_pair)
		)
		tw.tween_property(player_actor, "scale", Vector2.ONE, 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(player_actor, "modulate", Color.WHITE, 0.11)


func _animate_teammate_moves(
	teammate_moves: Array[Dictionary],
	rules: LevelRules,
	fallback_dir: Vector2i,
	start_delay: float = 0.0
) -> void:
	for tm: Dictionary in teammate_moves:
		_animate_single_teammate_move(tm, rules, fallback_dir, start_delay)


func _animate_single_teammate_move(
	tm: Dictionary,
	rules: LevelRules,
	fallback_dir: Vector2i,
	start_delay: float
) -> void:
	var pid: String = str(tm.get("pid", ""))
	var tm_actor: PokemonActor = _squad_actors.get(pid, null) as PokemonActor
	if tm_actor == null or not is_instance_valid(tm_actor):
		return

	var path: Array[Vector2i] = _extract_vec2i_array(tm.get("path", []))
	var t_warped: bool = bool(tm.get("warped", false))
	var t_warp_from: Vector2i = tm.get("warp_from", LevelRules.INVALID_POS) as Vector2i
	var t_warp_to: Vector2i = tm.get("warp_to", LevelRules.INVALID_POS) as Vector2i
	var is_swapped: bool = bool(tm.get("swapped", false))
	var is_squirtle: bool = (pid == LevelRules.POKE_SQUIRTLE)

	var tw: Tween = _register_tween()
	if start_delay > 0.0 and not is_swapped:
		tw.tween_interval(start_delay)

	if path.size() >= 2:
		tm_actor.position = _grid_to_world(path[0])
		_sync_actor_terrain_patch(tm_actor, rules, path[0])

		if is_swapped:
			# Opposite telekinetic glide arc so Mew and teammate cross smoothly without flattening together
			var sw_start_w: Vector2 = _grid_to_world(path[0])
			var sw_land_w: Vector2 = _grid_to_world(path[1])
			var sw_delta: Vector2 = sw_start_w - sw_land_w
			var sw_perp: Vector2 = Vector2(-sw_delta.y, sw_delta.x).normalized() if sw_delta.length_squared() > 1.0 else Vector2.UP
			var tm_swap_cb: Callable = func(t: float) -> void:
				if not is_instance_valid(tm_actor):
					return
				var arc_off: Vector2 = -sw_perp * (sin(t * PI) * 20.0) + Vector2(0.0, -sin(t * PI) * 10.0)
				tm_actor.position = sw_start_w.lerp(sw_land_w, t) + arc_off
				var pulse_s: float = sin(t * PI)
				tm_actor.scale = Vector2(1.0 - pulse_s * 0.14, 1.0 + pulse_s * 0.14)
				tm_actor.modulate = Color.WHITE.lerp(Color(1.22, 0.78, 1.18, 0.88), pulse_s)
			tw.tween_method(tm_swap_cb, 0.0, 1.0, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
			tw.tween_callback(func() -> void:
				if is_instance_valid(tm_actor):
					tm_actor.scale = Vector2.ONE
					tm_actor.modulate = Color.WHITE
					_sync_actor_terrain_patch(tm_actor, rules, path[1])
			)
		else:
			# Pulled along Bulbasaur's vine whip (possibly sliding on wind / warping afterwards)
			var pull_dir: Vector2i = path[1] - path[0]
			if pull_dir == Vector2i.ZERO:
				pull_dir = -fallback_dir
			tw.tween_callback(func() -> void:
				if is_instance_valid(tm_actor):
					tm_actor.wake_up()
					tm_actor.play_action("slide", 1, 1.0)
					tm_actor.spawn_dust(pull_dir, false)
			)
			for idx: int in range(1, path.size()):
				var prev_cell: Vector2i = path[idx - 1]
				var cur_cell: Vector2i = path[idx]
				var seg_dir: Vector2i = cur_cell - prev_cell
				var prev_tile: String = rules.get_tile(prev_cell)
				if LevelRules.WIND_DIRS.has(prev_tile) and seg_dir != Vector2i.ZERO:
					tw.tween_callback(func() -> void:
						if _fx_layer != null:
							_fx_layer.spawn_wind_gust(_grid_to_world(prev_cell), seg_dir)
					)
				var seg_dur: float = 0.085 if idx == 1 else 0.062
				tw.tween_property(
					tm_actor,
					"position",
					_grid_to_world(cur_cell),
					seg_dur
				).set_trans(Tween.TRANS_QUAD if idx == 1 else Tween.TRANS_LINEAR).set_ease(Tween.EASE_OUT)
				tw.tween_callback(func() -> void:
					if is_instance_valid(tm_actor):
						_sync_actor_terrain_patch(tm_actor, rules, cur_cell)
				)

	if t_warped and t_warp_to != LevelRules.INVALID_POS:
		var from_world: Vector2 = _grid_to_world(t_warp_from) if t_warp_from != LevelRules.INVALID_POS else tm_actor.position
		var to_world: Vector2 = _grid_to_world(t_warp_to)
		var warp_pair: int = _get_warp_pair_id(rules, t_warp_from, t_warp_to)
		var warp_tint: Color = Color(1.45, 0.72, 1.85, 0.35) if warp_pair == 1 else Color(0.70, 1.55, 1.05, 0.35)
		tw.tween_callback(func() -> void:
			if _fx_layer != null:
				_fx_layer.spawn_warp_vortex(from_world, warp_pair)
		)
		tw.tween_property(tm_actor, "scale", Vector2(0.16, 1.42), 0.085).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(tm_actor, "modulate", warp_tint, 0.085)
		tw.tween_callback(func() -> void:
			if is_instance_valid(tm_actor):
				tm_actor.position = to_world
				tm_actor.show_emote("warp")
				if is_squirtle:
					tm_actor.set_surfing(rules.get_tile(t_warp_to) == "W")
				else:
					_sync_actor_terrain_patch(tm_actor, rules, t_warp_to)
			if _fx_layer != null:
				_fx_layer.spawn_warp_vortex(to_world, warp_pair)
		)
		tw.tween_property(tm_actor, "scale", Vector2.ONE, 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(tm_actor, "modulate", Color.WHITE, 0.11)


func _animate_all_crate_moves(
	result: Dictionary,
	rules: LevelRules,
	fallback_dir: Vector2i,
	is_power_launch: bool,
	is_telekinetic_swap: bool = false,
	start_delay: float = 0.0
) -> void:
	var crate_moves: Array[Dictionary] = _extract_dict_array(result.get("crate_moves", []))
	for cm: Dictionary in crate_moves:
		_animate_single_crate_move(cm, rules, fallback_dir, is_power_launch, is_telekinetic_swap, start_delay)


func _animate_single_crate_move(
	cm: Dictionary,
	rules: LevelRules,
	fallback_dir: Vector2i,
	is_power_launch: bool,
	is_telekinetic_swap: bool,
	start_delay: float
) -> void:
	var uid: int = int(cm.get("uid", -1))
	var b_actor: BoulderActor = _crate_actors.get(uid, null) as BoulderActor
	if b_actor == null or not is_instance_valid(b_actor):
		return

	var path: Array[Vector2i] = _extract_vec2i_array(cm.get("path", []))
	var c_warped: bool = bool(cm.get("warped", false))
	var c_warp_from: Vector2i = cm.get("warp_from", LevelRules.INVALID_POS) as Vector2i
	var c_warp_to: Vector2i = cm.get("warp_to", LevelRules.INVALID_POS) as Vector2i
	var to_pos: Vector2i = cm.get("to_pos", LevelRules.INVALID_POS) as Vector2i
	var locked_goal: bool = bool(cm.get("locked_goal", false))
	var consumed: bool = bool(cm.get("consumed", false))
	var consume_reason: String = str(cm.get("consume_reason", ""))

	var was_on_goal: bool = b_actor.is_on_goal
	var push_dir: Vector2i = fallback_dir
	if path.size() >= 2:
		var delta_v: Vector2i = path[1] - path[0]
		if delta_v != Vector2i.ZERO:
			push_dir = Vector2i(clampi(delta_v.x, -1, 1), clampi(delta_v.y, -1, 1))

	if was_on_goal and not locked_goal:
		b_actor.set_on_goal(false, false)

	var tw: Tween = _register_tween()
	if start_delay > 0.0:
		tw.tween_interval(start_delay)

	if path.size() >= 2:
		b_actor.position = _grid_to_world(path[0])
		if is_telekinetic_swap:
			var cs_start: Vector2 = _grid_to_world(path[0])
			var cs_end: Vector2 = _grid_to_world(path[1])
			var cs_delta: Vector2 = cs_start - cs_end
			var cs_perp: Vector2 = Vector2(-cs_delta.y, cs_delta.x).normalized() if cs_delta.length_squared() > 1.0 else Vector2.UP
			var c_swap_cb: Callable = func(t: float) -> void:
				if not is_instance_valid(b_actor):
					return
				var arc_off: Vector2 = -cs_perp * (sin(t * PI) * 20.0) + Vector2(0.0, -sin(t * PI) * 10.0)
				b_actor.position = cs_start.lerp(cs_end, t) + arc_off
				var pulse_s: float = sin(t * PI)
				b_actor.scale = Vector2(1.0 - pulse_s * 0.14, 1.0 + pulse_s * 0.14)
				b_actor.modulate = Color.WHITE.lerp(Color(1.22, 0.78, 1.18, 0.90), pulse_s)
			tw.tween_method(c_swap_cb, 0.0, 1.0, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
			tw.tween_callback(func() -> void:
				if is_instance_valid(b_actor):
					b_actor.scale = Vector2.ONE
					b_actor.modulate = Color.WHITE
					b_actor.play_warp_flash()
			)
		else:
			tw.tween_callback(func() -> void:
				if is_instance_valid(b_actor):
					b_actor.play_push_squash(push_dir)
			)
			var step1_dur: float = 0.085 if is_power_launch else 0.125
			tw.tween_property(
				b_actor,
				"position",
				_grid_to_world(path[1]),
				step1_dur
			).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

			if path.size() > 2:
				for idx: int in range(2, path.size()):
					var prev_cell: Vector2i = path[idx - 1]
					var cur_cell: Vector2i = path[idx]
					var seg_dir: Vector2i = cur_cell - prev_cell
					var prev_tile: String = rules.get_tile(prev_cell)
					if LevelRules.WIND_DIRS.has(prev_tile) and seg_dir != Vector2i.ZERO:
						tw.tween_callback(func() -> void:
							if _fx_layer != null:
								_fx_layer.spawn_wind_gust(_grid_to_world(prev_cell), seg_dir)
						)
					var slide_dur: float = 0.070 if (is_power_launch and idx == 2) else 0.055
					tw.tween_property(
						b_actor,
						"position",
						_grid_to_world(cur_cell),
						slide_dur
					).set_trans(Tween.TRANS_LINEAR)

	if c_warped and c_warp_to != LevelRules.INVALID_POS:
		var from_world: Vector2 = _grid_to_world(c_warp_from) if c_warp_from != LevelRules.INVALID_POS else b_actor.position
		var to_world: Vector2 = _grid_to_world(c_warp_to)
		var warp_pair: int = _get_warp_pair_id(rules, c_warp_from, c_warp_to)
		var warp_tint: Color = Color(1.45, 0.72, 1.85, 0.40) if warp_pair == 1 else Color(0.70, 1.55, 1.05, 0.40)
		tw.tween_callback(func() -> void:
			if _fx_layer != null:
				_fx_layer.spawn_warp_vortex(from_world, warp_pair)
		)
		tw.tween_property(b_actor, "scale", Vector2(0.18, 1.32), 0.085).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(b_actor, "modulate", warp_tint, 0.085)
		tw.tween_callback(func() -> void:
			if is_instance_valid(b_actor):
				b_actor.position = to_world
				b_actor.play_warp_flash()
			if _fx_layer != null:
				_fx_layer.spawn_warp_vortex(to_world, warp_pair)
		)
		tw.tween_property(b_actor, "scale", Vector2.ONE, 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(b_actor, "modulate", Color.WHITE, 0.11)

	if consumed:
		tw.tween_callback(func() -> void:
			if is_instance_valid(b_actor):
				b_actor.play_consume_fx(consume_reason)
			if to_pos != LevelRules.INVALID_POS:
				_update_single_dynamic_tile(to_pos, rules)
				if _fx_layer != null:
					_fx_layer.spawn_terrain_reaction(_grid_to_world(to_pos), consume_reason)
			trigger_screen_shake(3.4, 0.14)
		)
		tw.tween_interval(0.25)
	else:
		tw.tween_callback(func() -> void:
			if is_instance_valid(b_actor):
				b_actor.set_on_goal(locked_goal, true)
				if locked_goal and not was_on_goal and to_pos != LevelRules.INVALID_POS:
					if _fx_layer != null:
						_fx_layer.spawn_goal_burst(_grid_to_world(to_pos))
					trigger_screen_shake(2.6, 0.12)
				elif is_power_launch and to_pos != LevelRules.INVALID_POS and _fx_layer != null:
					_fx_layer.spawn_power_shockwave(_grid_to_world(to_pos), push_dir)
		)


func _schedule_reaction_fx(result: Dictionary, rules: LevelRules, delay: float) -> void:
	var wind_shield_uids: Array[int] = _extract_int_array(result.get("wind_shield_uids", []))
	var ignited_uids: Array[int] = _extract_int_array(result.get("ignited_uids", []))
	var extinguished_uids: Array[int] = _extract_int_array(result.get("extinguished_uids", []))
	var terrain_changes: Array[Dictionary] = _extract_dict_array(result.get("terrain_changes", []))
	var gate_changed: bool = bool(result.get("gate_changed", false))
	var elec_gate_changed: bool = bool(result.get("elec_gate_changed", false))
	var fire_gate_changed: bool = bool(result.get("fire_gate_changed", false))
	var phase_flipped: bool = bool(result.get("phase_flipped", false))
	var ate_berry: bool = bool(result.get("ate_berry", false))
	var berry_pos: Vector2i = result.get("berry_pos", LevelRules.INVALID_POS) as Vector2i

	var is_pikachu_skill: bool = (
		bool(result.get("skill_used", false))
		and str(result.get("skill_poke", "")) == LevelRules.POKE_PIKACHU
	)

	var has_any: bool = (
		not wind_shield_uids.is_empty()
		or not ignited_uids.is_empty()
		or not extinguished_uids.is_empty()
		or not terrain_changes.is_empty()
		or gate_changed
		or elec_gate_changed
		or fire_gate_changed
		or phase_flipped
		or ate_berry
		or is_pikachu_skill
	)
	if not has_any:
		return

	var dir_vec: Vector2i = result.get("dir_vec", Vector2i.ZERO) as Vector2i
	var consumed_positions: Dictionary = {}
	var crate_moves_all: Array[Dictionary] = _extract_dict_array(result.get("crate_moves", []))
	for cm_chk: Dictionary in crate_moves_all:
		if bool(cm_chk.get("consumed", false)):
			var c_to: Vector2i = cm_chk.get("to_pos", LevelRules.INVALID_POS) as Vector2i
			if c_to != LevelRules.INVALID_POS:
				consumed_positions[c_to] = true

	var tw: Tween = _register_tween()
	if delay > 0.0:
		tw.tween_interval(delay)
	tw.tween_callback(func() -> void:
		for uid_w: int in wind_shield_uids:
			var wa: BoulderActor = _crate_actors.get(uid_w, null) as BoulderActor
			if wa != null and is_instance_valid(wa):
				wa.play_wind_shield_flash(dir_vec)
		for uid_i: int in ignited_uids:
			var ia: BoulderActor = _crate_actors.get(uid_i, null) as BoulderActor
			if ia != null and is_instance_valid(ia):
				ia.set_ignited(true, true)
		for uid_e: int in extinguished_uids:
			var ea: BoulderActor = _crate_actors.get(uid_e, null) as BoulderActor
			if ea != null and is_instance_valid(ea):
				ea.set_ignited(false, true)

		var had_thin_ice_crack: bool = false
		var spawned_berry_fx_at_pos: bool = false
		for tc: Dictionary in terrain_changes:
			var tc_pos: Vector2i = tc.get("pos", LevelRules.INVALID_POS) as Vector2i
			var tc_reason: String = str(tc.get("reason", ""))
			if tc_reason == "thin_ice_crack":
				had_thin_ice_crack = true
			if tc_reason == "berry_pp_refill" and tc_pos == berry_pos:
				spawned_berry_fx_at_pos = true
			if tc_pos != LevelRules.INVALID_POS and not consumed_positions.has(tc_pos):
				_update_single_dynamic_tile(tc_pos, rules)
				if _fx_layer != null:
					_fx_layer.spawn_terrain_reaction(_grid_to_world(tc_pos), tc_reason)

		if had_thin_ice_crack:
			trigger_screen_shake(2.4, 0.12)
		if ate_berry and not spawned_berry_fx_at_pos and berry_pos != LevelRules.INVALID_POS and _fx_layer != null:
			_fx_layer.spawn_terrain_reaction(_grid_to_world(berry_pos), "berry_pp_refill")

		if consumed_positions.is_empty():
			_sync_dynamic_tiles(rules)
		else:
			# Update coils, plates & gates immediately while deferring consumed bridge/lava cells to crate arrival
			for cpos: Vector2i in rules.coils:
				_update_single_dynamic_tile(cpos, rules)
			for ppos: Vector2i in rules.plates:
				_update_single_dynamic_tile(ppos, rules)
			for dpos: Vector2i in rules.gates:
				_update_single_dynamic_tile(dpos, rules)
			for epos: Vector2i in rules.elec_gates:
				_update_single_dynamic_tile(epos, rules)
			for fpos: Vector2i in rules.fire_gates:
				_update_single_dynamic_tile(fpos, rules)
			for pepos: Vector2i in rules.phase_even_gates:
				_update_single_dynamic_tile(pepos, rules)
			for popos: Vector2i in rules.phase_odd_gates:
				_update_single_dynamic_tile(popos, rules)

		if gate_changed and _fx_layer != null:
			var g_open: bool = rules.is_gate_open()
			for d_pos: Vector2i in rules.gates:
				_fx_layer.spawn_gate_pulse(_grid_to_world(d_pos), g_open, "plate")
		if elec_gate_changed and _fx_layer != null:
			var e_open: bool = rules.is_elec_gate_open()
			for c_pos: Vector2i in rules.elec_gates:
				_fx_layer.spawn_gate_pulse(_grid_to_world(c_pos), e_open, "electric")
			trigger_screen_shake(3.4, 0.15)
		if fire_gate_changed and _fx_layer != null:
			var f_open: bool = rules.is_fire_gate_open()
			for r_pos: Vector2i in rules.fire_gates:
				_fx_layer.spawn_gate_pulse(_grid_to_world(r_pos), f_open, "fire")
			trigger_screen_shake(3.4, 0.15)
		if phase_flipped and _fx_layer != null:
			var pe_open: bool = rules.is_phase_even_open()
			var po_open: bool = rules.is_phase_odd_open()
			for pe_pos: Vector2i in rules.phase_even_gates:
				_fx_layer.spawn_gate_pulse(_grid_to_world(pe_pos), pe_open, "phase_even")
			for po_pos: Vector2i in rules.phase_odd_gates:
				_fx_layer.spawn_gate_pulse(_grid_to_world(po_pos), po_open, "phase_odd")
	)
	tw.tween_interval(0.08)


func _on_sub_tween_finished() -> void:
	_pending_tweens = maxi(0, _pending_tweens - 1)
	if _pending_tweens > 0:
		return

	var rules: LevelRules = _active_rules
	var berry_pids: Array[String] = _post_sync_berry_pids.duplicate()
	_active_rules = null
	_active_result = {}
	_active_tweens.clear()
	_post_sync_berry_pids.clear()

	if rules != null:
		sync_instant(rules, true)
		for b_pid: String in berry_pids:
			var eater: PokemonActor = player_actor
			if rules.is_squad_mode and _squad_actors.has(b_pid):
				eater = _squad_actors[b_pid] as PokemonActor
			if eater != null and is_instance_valid(eater):
				eater.play_action("eat", 0, 1.15)
				eater.show_emote("berry")
	else:
		is_animating = false

	animation_finished.emit()


# =============================================================================
# DYNAMIC TERRAIN SYNCHRONIZATION
# =============================================================================

func _sync_dynamic_tiles(rules: LevelRules) -> void:
	if rules == null or _interactive_layer == null:
		return

	var gate_open: bool = rules.is_gate_open()
	var elec_open: bool = rules.is_elec_gate_open()
	var fire_open: bool = rules.is_fire_gate_open()
	var phase_even_open: bool = rules.is_phase_even_open()
	var phase_odd_open: bool = rules.is_phase_odd_open()

	var occupied_goals: Dictionary = {}
	var active_plates: Dictionary = {}
	var ice_cells: Array[Vector2i] = []
	var thin_ice_cells: Array[Vector2i] = []
	var berry_cells: Array[Vector2i] = []
	var water_cells: Array[Vector2i] = []
	var lava_cells: Array[Vector2i] = []
	var lit_braziers: Array[Vector2i] = []
	var wind_cells: Array[Dictionary] = []
	var warp_cells: Array[Dictionary] = []

	for y: int in range(rules.height):
		for x: int in range(rules.width):
			var pos: Vector2i = Vector2i(x, y)
			var ch: String = rules.get_tile(pos)
			if ch == " " or ch == "#":
				continue

			var tex: Texture2D = _resolve_dynamic_tile_texture(
				pos,
				ch,
				rules,
				gate_open,
				elec_open,
				fire_open,
				phase_even_open,
				phase_odd_open
			)
			if tex == null:
				if _dynamic_tile_sprites.has(pos):
					var old_sp: Sprite2D = _dynamic_tile_sprites[pos] as Sprite2D
					_dynamic_tile_sprites.erase(pos)
					if old_sp != null and is_instance_valid(old_sp):
						if old_sp.get_parent() != null:
							old_sp.get_parent().remove_child(old_sp)
						old_sp.queue_free()
			else:
				var sp: Sprite2D = _dynamic_tile_sprites.get(pos, null) as Sprite2D
				if sp == null or not is_instance_valid(sp):
					sp = _make_tile_sprite(tex, _grid_to_world(pos))
					_interactive_layer.add_child(sp)
					_dynamic_tile_sprites[pos] = sp
				elif sp.texture != tex:
					sp.texture = tex

			match ch:
				"G":
					occupied_goals[pos] = (rules.find_crate_index_at(pos) != -1)
				"I":
					ice_cells.append(pos)
				"~":
					thin_ice_cells.append(pos)
				"o":
					berry_cells.append(pos)
				"W":
					water_cells.append(pos)
				"L":
					lava_cells.append(pos)
				"A":
					lit_braziers.append(pos)
				"p":
					active_plates[pos] = (
						(rules.player_pos == pos)
						or (rules.find_crate_index_at(pos) != -1)
						or (not rules.find_parked_teammate_at(pos).is_empty())
					)
				"^", "v", "<", ">":
					wind_cells.append({"pos": pos, "dir": LevelRules.WIND_DIRS[ch] as Vector2i})
				"1":
					warp_cells.append({"pos": pos, "kind": 1})
				"2":
					warp_cells.append({"pos": pos, "kind": 2})
				"3":
					warp_cells.append({"pos": pos, "kind": 3})
				"4":
					warp_cells.append({"pos": pos, "kind": 4})

	if _tile_anim_overlay != null:
		_tile_anim_overlay.update_all(
			TILE_SIZE,
			rules.goals,
			occupied_goals,
			ice_cells,
			thin_ice_cells,
			berry_cells,
			water_cells,
			lava_cells,
			rules.coils,
			rules.energized_coils,
			rules.elec_gates,
			elec_open,
			lit_braziers,
			rules.fire_gates,
			fire_open,
			wind_cells,
			warp_cells,
			rules.plates,
			active_plates,
			rules.gates,
			gate_open,
			rules.phase_even_gates,
			phase_even_open,
			rules.phase_odd_gates,
			phase_odd_open
		)


func _update_single_dynamic_tile(pos: Vector2i, rules: LevelRules) -> void:
	if rules == null or _interactive_layer == null or not rules.is_in_bounds(pos):
		return
	var ch: String = rules.get_tile(pos)
	if ch == " " or ch == "#":
		return
	var tex: Texture2D = _resolve_dynamic_tile_texture(
		pos,
		ch,
		rules,
		rules.is_gate_open(),
		rules.is_elec_gate_open(),
		rules.is_fire_gate_open(),
		rules.is_phase_even_open(),
		rules.is_phase_odd_open()
	)
	if tex == null:
		if _dynamic_tile_sprites.has(pos):
			var old_sp: Sprite2D = _dynamic_tile_sprites[pos] as Sprite2D
			_dynamic_tile_sprites.erase(pos)
			if old_sp != null and is_instance_valid(old_sp):
				if old_sp.get_parent() != null:
					old_sp.get_parent().remove_child(old_sp)
				old_sp.queue_free()
	else:
		var sp: Sprite2D = _dynamic_tile_sprites.get(pos, null) as Sprite2D
		if sp == null or not is_instance_valid(sp):
			sp = _make_tile_sprite(tex, _grid_to_world(pos))
			_interactive_layer.add_child(sp)
			_dynamic_tile_sprites[pos] = sp
		elif sp.texture != tex:
			sp.texture = tex


func _resolve_dynamic_tile_texture(
	pos: Vector2i,
	ch: String,
	rules: LevelRules,
	gate_open: bool,
	elec_open: bool,
	fire_open: bool,
	phase_even_open: bool,
	phase_odd_open: bool
) -> Texture2D:
	match ch:
		"G":
			return _tex_goal_active if rules.find_crate_index_at(pos) != -1 else _tex_goal_idle
		"I":
			return _tex_ice
		"~":
			return _tex_thin_ice
		"o":
			return _tex_berry
		"d":
			return _tex_ledge_down
		"u":
			return _tex_ledge_up
		"l":
			return _tex_ledge_left
		"r":
			return _tex_ledge_right
		"(":
			return _tex_phase_even_open if phase_even_open else _tex_phase_even_closed
		")":
			return _tex_phase_odd_open if phase_odd_open else _tex_phase_odd_closed
		"W":
			return _tex_water if ((pos.x + pos.y) % 2 == 0) else _tex_water_alt
		"=":
			return _tex_wood_bridge
		"T":
			return _tex_thorns
		"L":
			return _tex_lava
		"E":
			return _tex_coil_on if rules.is_coil_energized(pos) else _tex_coil_off
		"C":
			return _tex_elec_gate_open if elec_open else _tex_elec_gate_closed
		"a":
			return _tex_brazier_off
		"A":
			return _tex_brazier_on
		"R":
			return _tex_fire_gate_open if fire_open else _tex_fire_gate_closed
		"^":
			return _tex_wind_up
		"v":
			return _tex_wind_down
		"<":
			return _tex_wind_left
		">":
			return _tex_wind_right
		"1":
			return _tex_warp_a
		"2":
			return _tex_warp_b
		"3":
			return _tex_warp_c
		"4":
			return _tex_warp_d
		"p":
			var pressed: bool = (
				(rules.player_pos == pos)
				or (rules.find_crate_index_at(pos) != -1)
				or (not rules.find_parked_teammate_at(pos).is_empty())
			)
			return _tex_plate_on if pressed else _tex_plate_off
		"D":
			return _tex_gate_open if gate_open else _tex_gate_closed
		_:
			return null


# =============================================================================
# INTERNAL UTILITIES
# =============================================================================

func _register_tween() -> Tween:
	var tw: Tween = create_tween()
	_active_tweens.append(tw)
	_pending_tweens += 1
	tw.finished.connect(_on_sub_tween_finished)
	return tw


func _cancel_active_animations() -> void:
	for tw: Tween in _active_tweens:
		if tw != null and tw.is_valid():
			tw.kill()
	_active_tweens.clear()
	if _pop_tween != null and _pop_tween.is_valid():
		_pop_tween.kill()
	_pop_tween = null
	_pending_tweens = 0
	_active_rules = null
	_active_result = {}
	_post_sync_berry_pids.clear()
	_shake_timer = 0.0
	_shake_intensity = 0.0
	if _board_root != null:
		_board_root.position = Vector2.ZERO
	is_animating = false


func _clear_board_children() -> void:
	for layer: Node in [_floor_layer, _wall_layer, _interactive_layer, _actor_layer]:
		if layer == null:
			continue
		for child: Node in layer.get_children():
			layer.remove_child(child)
			child.queue_free()
	_squad_actors.clear()
	_crate_actors.clear()
	_dynamic_tile_sprites.clear()
	player_actor = null
	if _fx_layer != null:
		_fx_layer.clear_all()


func _make_tile_sprite(tex: Texture2D, world_pos: Vector2) -> Sprite2D:
	var sp: Sprite2D = Sprite2D.new()
	sp.texture = tex
	sp.centered = true
	sp.position = world_pos
	sp.scale = Vector2(TILE_SCALE, TILE_SCALE)
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return sp


func _grid_to_world(grid_pos: Vector2i) -> Vector2:
	return Vector2((float(grid_pos.x) + 0.5) * TILE_SIZE, (float(grid_pos.y) + 0.5) * TILE_SIZE)


func _get_pokemon_element_color(poke_id: String) -> Color:
	if POKE_ELEMENT_COLORS.has(poke_id):
		return POKE_ELEMENT_COLORS[poke_id] as Color
	var info: Dictionary = PokemonActor.get_pokemon_info(poke_id)
	var accent_hex: String = str(info.get("accent", "#F5C428"))
	return Color.from_string(accent_hex, Color(1.0, 0.88, 0.24, 1.0))


func _get_warp_pair_id(rules: LevelRules, warp_from: Vector2i, warp_to: Vector2i) -> int:
	if rules != null:
		var t_from: String = rules.get_tile(warp_from) if warp_from != LevelRules.INVALID_POS else ""
		var t_to: String = rules.get_tile(warp_to) if warp_to != LevelRules.INVALID_POS else ""
		if t_from == "3" or t_from == "4" or t_to == "3" or t_to == "4":
			return 2
	return 1


func _extract_vec2i_array(raw: Variant) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if raw is Array:
		for item: Variant in (raw as Array):
			if item is Vector2i:
				out.append(item as Vector2i)
	return out


func _extract_dict_array(raw: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if raw is Array:
		for item: Variant in (raw as Array):
			if item is Dictionary:
				out.append(item as Dictionary)
	return out


func _extract_int_array(raw: Variant) -> Array[int]:
	var out: Array[int] = []
	if raw is Array:
		for item: Variant in (raw as Array):
			out.append(int(item))
	return out


# =============================================================================
# INNER CLASS 1: BIOME BACKDROP SHADOW & GBA ROOM FRAME
# =============================================================================

class _BoardBackdrop extends Node2D:
	var _tile_size: float = 64.0
	var _cells: Array[Vector2i] = []
	var _palette: Dictionary = {}

	func configure(_w: int, _h: int, ts: float, cells: Array[Vector2i], palette: Dictionary) -> void:
		_tile_size = ts
		_cells = cells.duplicate()
		_palette = palette.duplicate()
		queue_redraw()

	func _draw() -> void:
		if _cells.is_empty():
			return
		var raw_shadow: Color = _palette.get("shadow", Color(0.08, 0.14, 0.24, 0.24)) as Color
		var shadow_col: Color = Color(raw_shadow.r, raw_shadow.g, raw_shadow.b, minf(raw_shadow.a, 0.22))
		var outer_col: Color = _palette.get("frame_outer", Color(0.16, 0.24, 0.34, 1.0)) as Color
		var inner_col: Color = _palette.get("frame_inner", Color(0.32, 0.45, 0.52, 1.0)) as Color
		var trim_col: Color = _palette.get("frame_trim", Color(0.95, 0.96, 0.98, 0.94)) as Color

		var pad_outer: float = 9.0
		var pad_inner: float = 5.0
		var pad_trim: float = 2.0
		var shadow_off: Vector2 = Vector2(7.0, 10.0)

		# 1. Soft ambient room drop shadow
		for c: Vector2i in _cells:
			var r: Rect2 = Rect2(
				Vector2(float(c.x) * _tile_size - pad_outer, float(c.y) * _tile_size - pad_outer) + shadow_off,
				Vector2(_tile_size + pad_outer * 2.0, _tile_size + pad_outer * 2.0)
			)
			draw_rect(r, shadow_col, true)

		# 2. Outer dark GBA bezel frame
		for c: Vector2i in _cells:
			var r2: Rect2 = Rect2(
				Vector2(float(c.x) * _tile_size - pad_outer, float(c.y) * _tile_size - pad_outer),
				Vector2(_tile_size + pad_outer * 2.0, _tile_size + pad_outer * 2.0)
			)
			draw_rect(r2, outer_col, true)

		# 3. Biome-colored raised middle trim
		for c: Vector2i in _cells:
			var r3: Rect2 = Rect2(
				Vector2(float(c.x) * _tile_size - pad_inner, float(c.y) * _tile_size - pad_inner),
				Vector2(_tile_size + pad_inner * 2.0, _tile_size + pad_inner * 2.0)
			)
			draw_rect(r3, inner_col, true)

		# 4. Crisp luminous inner rim
		for c: Vector2i in _cells:
			var r4: Rect2 = Rect2(
				Vector2(float(c.x) * _tile_size - pad_trim, float(c.y) * _tile_size - pad_trim),
				Vector2(_tile_size + pad_trim * 2.0, _tile_size + pad_trim * 2.0)
			)
			draw_rect(r4, trim_col, true)


# =============================================================================
# INNER CLASS 2: 3D GBA WALL CONTACT SHADOWS ON ADJACENT WALKABLE TILES
# =============================================================================

class _WallShadowOverlay extends Node2D:
	var _tile_size: float = 64.0
	var _south_cells: Array[Vector2i] = []
	var _east_cells: Array[Vector2i] = []

	func configure(ts: float, south_cells: Array[Vector2i], east_cells: Array[Vector2i]) -> void:
		_tile_size = ts
		_south_cells = south_cells.duplicate()
		_east_cells = east_cells.duplicate()
		queue_redraw()

	func _draw() -> void:
		for c: Vector2i in _south_cells:
			var x: float = float(c.x) * _tile_size
			var y: float = float(c.y) * _tile_size
			draw_rect(Rect2(x, y, _tile_size, 6.0), Color(0.02, 0.03, 0.08, 0.34), true)
			draw_rect(Rect2(x, y + 6.0, _tile_size, 6.0), Color(0.02, 0.03, 0.08, 0.16), true)
			draw_rect(Rect2(x, y + 12.0, _tile_size, 4.0), Color(0.02, 0.03, 0.08, 0.07), true)

		for c2: Vector2i in _east_cells:
			var x2: float = float(c2.x) * _tile_size
			var y2: float = float(c2.y) * _tile_size
			draw_rect(Rect2(x2, y2, 5.0, _tile_size), Color(0.02, 0.03, 0.08, 0.16), true)


# =============================================================================
# INNER CLASS 3: PROCEDURAL ANIMATED V3 INTERACTIVE TILE OVERLAYS
# =============================================================================

class _TileAnimOverlay extends Node2D:
	var _tile_size: float = 64.0
	var _goals: Array[Vector2i] = []
	var _occupied_goals: Dictionary = {}
	var _ice: Array[Vector2i] = []
	var _thin_ice: Array[Vector2i] = []
	var _berries: Array[Vector2i] = []
	var _water: Array[Vector2i] = []
	var _lava: Array[Vector2i] = []
	var _coils: Array[Vector2i] = []
	var _energized_coils: Dictionary = {}
	var _elec_gates: Array[Vector2i] = []
	var _elec_gates_open: bool = false
	var _lit_braziers: Array[Vector2i] = []
	var _fire_gates: Array[Vector2i] = []
	var _fire_gates_open: bool = false
	var _winds: Array[Dictionary] = []
	var _warps: Array[Dictionary] = []
	var _plates: Array[Vector2i] = []
	var _active_plates: Dictionary = {}
	var _gates: Array[Vector2i] = []
	var _gates_open: bool = false
	var _phase_even_gates: Array[Vector2i] = []
	var _phase_even_open: bool = true
	var _phase_odd_gates: Array[Vector2i] = []
	var _phase_odd_open: bool = false
	var _time: float = 0.0

	func update_all(
		ts: float,
		goals: Array[Vector2i],
		occupied_goals: Dictionary,
		ice: Array[Vector2i],
		thin_ice: Array[Vector2i],
		berries: Array[Vector2i],
		water: Array[Vector2i],
		lava: Array[Vector2i],
		coils: Array[Vector2i],
		energized_coils: Dictionary,
		elec_gates: Array[Vector2i],
		elec_gates_open: bool,
		lit_braziers: Array[Vector2i],
		fire_gates: Array[Vector2i],
		fire_gates_open: bool,
		winds: Array[Dictionary],
		warps: Array[Dictionary],
		plates: Array[Vector2i],
		active_plates: Dictionary,
		gates: Array[Vector2i],
		gates_open: bool,
		phase_even_gates: Array[Vector2i],
		phase_even_open: bool,
		phase_odd_gates: Array[Vector2i],
		phase_odd_open: bool
	) -> void:
		_tile_size = ts
		_goals = goals.duplicate()
		_occupied_goals = occupied_goals.duplicate()
		_ice = ice.duplicate()
		_thin_ice = thin_ice.duplicate()
		_berries = berries.duplicate()
		_water = water.duplicate()
		_lava = lava.duplicate()
		_coils = coils.duplicate()
		_energized_coils = energized_coils.duplicate()
		_elec_gates = elec_gates.duplicate()
		_elec_gates_open = elec_gates_open
		_lit_braziers = lit_braziers.duplicate()
		_fire_gates = fire_gates.duplicate()
		_fire_gates_open = fire_gates_open
		_winds = winds.duplicate()
		_warps = warps.duplicate()
		_plates = plates.duplicate()
		_active_plates = active_plates.duplicate()
		_gates = gates.duplicate()
		_gates_open = gates_open
		_phase_even_gates = phase_even_gates.duplicate()
		_phase_even_open = phase_even_open
		_phase_odd_gates = phase_odd_gates.duplicate()
		_phase_odd_open = phase_odd_open
		queue_redraw()

	func _has_animated_tiles() -> bool:
		return (
			not _goals.is_empty()
			or not _ice.is_empty()
			or not _thin_ice.is_empty()
			or not _berries.is_empty()
			or not _water.is_empty()
			or not _lava.is_empty()
			or not _coils.is_empty()
			or not _elec_gates.is_empty()
			or not _lit_braziers.is_empty()
			or not _fire_gates.is_empty()
			or not _winds.is_empty()
			or not _warps.is_empty()
			or not _plates.is_empty()
			or not _gates.is_empty()
			or not _phase_even_gates.is_empty()
			or not _phase_odd_gates.is_empty()
		)

	func _process(delta: float) -> void:
		if not _has_animated_tiles():
			return
		_time += delta
		queue_redraw()

	func _draw() -> void:
		var half: float = _tile_size * 0.5

		# 1. Water tiles: gentle aqua shimmer waves & rippling glints
		for wpos: Vector2i in _water:
			var orig_w: Vector2 = Vector2(float(wpos.x) * _tile_size, float(wpos.y) * _tile_size)
			var ph_w: float = float(wpos.x * 3 + wpos.y * 5) * 0.55
			for row_i: int in range(2):
				var wy: float = orig_w.y + _tile_size * (0.30 + float(row_i) * 0.40)
				var shift: float = sin(_time * 2.6 + ph_w + float(row_i) * 1.8) * 6.0
				var wx1: float = orig_w.x + 12.0 + shift
				var wx2: float = orig_w.x + 28.0 + shift
				var alpha_w: float = 0.24 + 0.16 * (0.5 + 0.5 * sin(_time * 3.2 + ph_w + float(row_i)))
				draw_line(Vector2(wx1, wy), Vector2(wx2, wy), Color(0.76, 0.96, 1.0, alpha_w), 2.2)
			var sp_t: float = 0.5 + 0.5 * sin(_time * 4.0 + ph_w)
			if sp_t > 0.78:
				var gl_pos: Vector2 = orig_w + Vector2(_tile_size * 0.72, _tile_size * 0.28)
				draw_rect(Rect2(gl_pos - Vector2(2.0, 2.0), Vector2(4.0, 4.0)), Color(0.92, 0.99, 1.0, (sp_t - 0.78) * 3.2), true)

		# 2. Lava tiles: molten glow & bubbling magma pops
		for lpos: Vector2i in _lava:
			var orig_l: Vector2 = Vector2(float(lpos.x) * _tile_size, float(lpos.y) * _tile_size)
			var center_l: Vector2 = orig_l + Vector2(half, half)
			var ph_l: float = float(lpos.x * 7 + lpos.y * 11) * 0.4
			var heat: float = 0.5 + 0.5 * sin(_time * 4.2 + ph_l)
			draw_rect(Rect2(orig_l + Vector2(3.0, 3.0), Vector2(_tile_size - 6.0, _tile_size - 6.0)), Color(1.0, 0.36, 0.08, 0.14 + heat * 0.12), true)
			# Two alternating rising lava bubbles
			for b_i: int in range(2):
				var b_cycle: float = fmod(_time * 0.85 + ph_l * 0.2 + float(b_i) * 0.5, 1.0)
				var bx: float = orig_l.x + _tile_size * (0.32 if b_i == 0 else 0.68)
				var by: float = orig_l.y + _tile_size * (0.64 if b_i == 0 else 0.38)
				if b_cycle < 0.75:
					var bp: float = b_cycle / 0.75
					var brad: float = 2.0 + sin(bp * PI) * 5.2
					draw_circle(Vector2(bx, by), brad, Color(1.0, 0.80, 0.22, sin(bp * PI) * 0.78))
					draw_arc(Vector2(bx, by), brad + 1.2, 0.0, TAU, 14, Color(1.0, 0.42, 0.08, sin(bp * PI) * 0.85), 1.6)
			draw_circle(center_l, 5.0 + heat * 3.0, Color(1.0, 0.90, 0.34, 0.18 + heat * 0.14))

		# 3. Ice tiles: diagonal sweeping specular glint + corner twinkle
		for ic: Vector2i in _ice:
			var origin: Vector2 = Vector2(float(ic.x) * _tile_size, float(ic.y) * _tile_size)
			var wave: float = fmod(_time * 0.75 + float(ic.x) * 0.18 + float(ic.y) * 0.14, 2.4)
			if wave < 0.75:
				var p: float = wave / 0.75
				var alpha: float = sin(p * PI) * 0.38
				var offset: float = lerpf(8.0, _tile_size - 8.0, p)
				var p1: Vector2 = origin + Vector2(maxf(4.0, offset - 14.0), minf(_tile_size - 4.0, offset + 10.0))
				var p2: Vector2 = origin + Vector2(minf(_tile_size - 4.0, offset + 10.0), maxf(4.0, offset - 14.0))
				draw_line(p1, p2, Color(0.86, 0.98, 1.0, alpha), 3.0)
			var tw: float = 0.5 + 0.5 * sin(_time * 4.4 + float(ic.x * 3 + ic.y * 5))
			if tw > 0.72:
				var sp_pos: Vector2 = origin + Vector2(_tile_size * 0.74, _tile_size * 0.26)
				var sz: float = (tw - 0.72) * 18.0
				draw_line(sp_pos + Vector2(-sz, 0.0), sp_pos + Vector2(sz, 0.0), Color(1.0, 1.0, 1.0, 0.78), 1.8)
				draw_line(sp_pos + Vector2(0.0, -sz), sp_pos + Vector2(0.0, sz), Color(1.0, 1.0, 1.0, 0.78), 1.8)

		# 4. Wind current tiles: animated sweeping directional wind streaks
		for wd: Dictionary in _winds:
			var wp_w: Vector2i = wd["pos"] as Vector2i
			var d_vec: Vector2 = Vector2(wd["dir"] as Vector2i).normalized()
			var perp_w: Vector2 = Vector2(-d_vec.y, d_vec.x)
			var center_wd: Vector2 = Vector2((float(wp_w.x) + 0.5) * _tile_size, (float(wp_w.y) + 0.5) * _tile_size)
			var seed_w: float = float(wp_w.x * 5 + wp_w.y * 3) * 0.23
			for s_i: int in range(3):
				var t_w: float = fmod(_time * 1.9 + seed_w + float(s_i) * 0.33, 1.0)
				var lane: float = (float(s_i) - 1.0) * 14.0
				var travel: float = lerpf(-half + 8.0, half - 8.0, t_w)
				var head_p: Vector2 = center_wd + perp_w * lane + d_vec * travel
				var tail_p: Vector2 = head_p - d_vec * 15.0
				var alpha_wd: float = sin(t_w * PI) * 0.72
				draw_line(tail_p, head_p, Color(0.84, 0.99, 0.94, alpha_wd), 2.4)
				# Tiny directional chevron at head
				var tip_a: Vector2 = head_p - d_vec * 4.5 + perp_w * 3.5
				var tip_b: Vector2 = head_p - d_vec * 4.5 - perp_w * 3.5
				draw_line(head_p, tip_a, Color(0.95, 1.0, 0.98, alpha_wd), 1.8)
				draw_line(head_p, tip_b, Color(0.95, 1.0, 0.98, alpha_wd), 1.8)

		# 5. Goal pads: pulsing golden halo
		for g: Vector2i in _goals:
			var center: Vector2 = Vector2((float(g.x) + 0.5) * _tile_size, (float(g.y) + 0.5) * _tile_size)
			var active: bool = bool(_occupied_goals.get(g, false))
			var pulse: float = 0.5 + 0.5 * sin(_time * 3.6 + float(g.x + g.y) * 0.7)
			if active:
				draw_arc(center, half * (0.72 + pulse * 0.08), 0.0, TAU, 28, Color(1.0, 0.90, 0.30, 0.44 + pulse * 0.22), 3.0)
			else:
				draw_arc(center, half * (0.58 + pulse * 0.10), 0.0, TAU, 24, Color(1.0, 0.85, 0.25, 0.22 + pulse * 0.20), 2.2)

		# 6. Dual Warp pads: 1/2 (violet/cyan) & 3/4 (emerald/gold)
		for w: Dictionary in _warps:
			var wp: Vector2i = w["pos"] as Vector2i
			var kind: int = int(w["kind"])
			var center_w: Vector2 = Vector2((float(wp.x) + 0.5) * _tile_size, (float(wp.y) + 0.5) * _tile_size)
			var base_col: Color
			var spin_dir: float = 1.0
			match kind:
				1:
					base_col = Color(0.76, 0.38, 1.0, 0.66)
					spin_dir = 2.2
				2:
					base_col = Color(0.30, 0.88, 1.0, 0.66)
					spin_dir = -2.2
				3:
					base_col = Color(0.24, 0.94, 0.56, 0.68)
					spin_dir = 2.4
				_:
					base_col = Color(1.0, 0.84, 0.24, 0.68)
					spin_dir = -2.4
			var rot: float = _time * spin_dir
			draw_arc(center_w, half * 0.74, rot, rot + PI * 0.65, 16, base_col, 2.6)
			draw_arc(center_w, half * 0.74, rot + PI, rot + PI * 1.65, 16, base_col, 2.6)
			var inner_col: Color = base_col.lightened(0.35)
			inner_col.a = 0.50
			draw_arc(center_w, half * 0.48, -rot * 1.3, -rot * 1.3 + PI * 0.8, 14, inner_col, 2.0)

		# 7. Electric Coils ('E'): charged lightning sparks when energized
		for cpos: Vector2i in _coils:
			var center_c: Vector2 = Vector2((float(cpos.x) + 0.5) * _tile_size, (float(cpos.y) + 0.5) * _tile_size)
			if _energized_coils.has(cpos):
				var pulse_e: float = 0.5 + 0.5 * sin(_time * 12.0 + float(cpos.x + cpos.y))
				draw_circle(center_c, half * (0.52 + pulse_e * 0.12), Color(1.0, 0.90, 0.24, 0.16 + pulse_e * 0.10))
				draw_arc(center_c, half * (0.66 + pulse_e * 0.08), 0.0, TAU, 24, Color(0.45, 0.92, 1.0, 0.52 + pulse_e * 0.28), 2.4)
				# 3 crackling miniature lightning arcs orbiting coil
				for arc_i: int in range(3):
					var ang_a: float = _time * 5.2 + float(arc_i) * (TAU / 3.0)
					var p_in: Vector2 = center_c + Vector2.from_angle(ang_a) * (half * 0.26)
					var p_mid: Vector2 = center_c + Vector2.from_angle(ang_a + 0.26 * sin(_time * 28.0 + float(arc_i))) * (half * 0.54)
					var p_out: Vector2 = center_c + Vector2.from_angle(ang_a + 0.10) * (half * 0.78)
					draw_line(p_in, p_mid, Color(1.0, 0.94, 0.34, 0.92), 2.2)
					draw_line(p_mid, p_out, Color(0.62, 0.96, 1.0, 0.88), 1.8)
			else:
				var idle_p: float = 0.5 + 0.5 * sin(_time * 3.0 + float(cpos.x + cpos.y))
				draw_arc(center_c, half * 0.56, 0.0, TAU, 20, Color(0.36, 0.64, 0.92, 0.16 + idle_p * 0.14), 1.6)

		# 8. Lit Braziers ('A'): dancing flames & warm glow
		for bpos: Vector2i in _lit_braziers:
			var center_b: Vector2 = Vector2((float(bpos.x) + 0.5) * _tile_size, (float(bpos.y) + 0.5) * _tile_size)
			var flk: float = 0.5 + 0.5 * sin(_time * 15.0 + float(bpos.x * 3 + bpos.y))
			draw_circle(center_b + Vector2(0.0, -4.0), half * (0.64 + flk * 0.10), Color(1.0, 0.48, 0.10, 0.18 + flk * 0.10))
			# Dancing central flame tongue
			var sway: float = sin(_time * 13.5 + float(bpos.x)) * 3.8
			var fh: float = 18.0 + sin(_time * 18.0 + float(bpos.y)) * 3.6
			var base_f: Vector2 = center_b + Vector2(0.0, 2.0)
			var f_outer: PackedVector2Array = PackedVector2Array([
				base_f + Vector2(-8.0, 2.0),
				base_f + Vector2(-5.5, -fh * 0.45),
				base_f + Vector2(sway, -fh),
				base_f + Vector2(5.5, -fh * 0.45),
				base_f + Vector2(8.0, 2.0),
			])
			draw_colored_polygon(f_outer, Color(1.0, 0.36, 0.08, 0.88))
			var f_core: PackedVector2Array = PackedVector2Array([
				base_f + Vector2(-4.2, 1.0),
				base_f + Vector2(sway * 0.5, -fh * 0.60),
				base_f + Vector2(4.2, 1.0),
			])
			draw_colored_polygon(f_core, Color(1.0, 0.92, 0.42, 0.95))

		# 9. Pressure plates ('p'): active green glow rim
		for pl: Vector2i in _plates:
			if bool(_active_plates.get(pl, false)):
				var pulse_p: float = 0.5 + 0.5 * sin(_time * 6.0)
				var rect_p: Rect2 = Rect2(
					Vector2(float(pl.x) * _tile_size + 6.0, float(pl.y) * _tile_size + 6.0),
					Vector2(_tile_size - 12.0, _tile_size - 12.0)
				)
				draw_rect(rect_p, Color(0.42, 1.0, 0.58, 0.36 + pulse_p * 0.26), false, 2.4)

		# 10. Closed Pressure Laser Gates ('D'): crimson energy hum
		if not _gates_open:
			for gt: Vector2i in _gates:
				var origin_g: Vector2 = Vector2(float(gt.x) * _tile_size, float(gt.y) * _tile_size)
				var hum: float = 0.5 + 0.5 * sin(_time * 11.0 + float(gt.x + gt.y))
				draw_rect(Rect2(origin_g + Vector2(6.0, half - 8.0), Vector2(_tile_size - 12.0, 16.0)), Color(1.0, 0.22, 0.28, 0.28 + hum * 0.26), true)
				draw_line(origin_g + Vector2(8.0, half), origin_g + Vector2(_tile_size - 8.0, half), Color(1.0, 0.82, 0.68, 0.58 + hum * 0.30), 3.0)
				draw_rect(Rect2(origin_g + Vector2(4.0, 4.0), Vector2(_tile_size - 8.0, _tile_size - 8.0)), Color(1.0, 0.30, 0.30, 0.22 + hum * 0.22), false, 2.0)

		# 11. Closed Electric Gates ('C'): blue-cyan crackling electric bars
		if not _elec_gates_open:
			for eg: Vector2i in _elec_gates:
				var orig_e: Vector2 = Vector2(float(eg.x) * _tile_size, float(eg.y) * _tile_size)
				var hum_e: float = 0.5 + 0.5 * sin(_time * 16.0 + float(eg.x * 2 + eg.y))
				draw_rect(Rect2(orig_e + Vector2(5.0, 5.0), Vector2(_tile_size - 10.0, _tile_size - 10.0)), Color(0.18, 0.66, 1.0, 0.20 + hum_e * 0.16), false, 2.4)
				for bar_i: int in range(2):
					var by_e: float = orig_e.y + _tile_size * (0.34 + float(bar_i) * 0.32)
					var prev_p: Vector2 = Vector2(orig_e.x + 8.0, by_e)
					for seg_i: int in range(1, 5):
						var nx_e: float = orig_e.x + 8.0 + float(seg_i) * ((_tile_size - 16.0) / 4.0)
						var jit: float = sin(_time * 38.0 + float(seg_i * 5 + bar_i * 7 + eg.x)) * (3.2 if seg_i < 4 else 0.0)
						var next_p: Vector2 = Vector2(nx_e, by_e + jit)
						draw_line(prev_p, next_p, Color(0.32, 0.86, 1.0, 0.72 + hum_e * 0.24), 4.0)
						draw_line(prev_p, next_p, Color(0.92, 0.99, 1.0, 0.90), 1.6)
						prev_p = next_p

		# 12. Closed Fire Gates ('R'): blazing crimson-orange fire bars
		if not _fire_gates_open:
			for fg: Vector2i in _fire_gates:
				var orig_f: Vector2 = Vector2(float(fg.x) * _tile_size, float(fg.y) * _tile_size)
				var hum_f: float = 0.5 + 0.5 * sin(_time * 12.0 + float(fg.x + fg.y * 2))
				draw_rect(Rect2(orig_f + Vector2(5.0, 5.0), Vector2(_tile_size - 10.0, _tile_size - 10.0)), Color(1.0, 0.34, 0.12, 0.22 + hum_f * 0.18), false, 2.4)
				for bar_f: int in range(2):
					var by_f: float = orig_f.y + _tile_size * (0.35 + float(bar_f) * 0.30)
					draw_rect(Rect2(orig_f.x + 7.0, by_f - 5.0, _tile_size - 14.0, 10.0), Color(1.0, 0.30, 0.08, 0.34 + hum_f * 0.22), true)
					draw_line(Vector2(orig_f.x + 9.0, by_f), Vector2(orig_f.x + _tile_size - 9.0, by_f), Color(1.0, 0.86, 0.36, 0.78 + hum_f * 0.20), 2.6)

		# 13. Thin Ice ('~'): fragile crystalline glint & hairline fracture shimmer
		for ti: Vector2i in _thin_ice:
			var orig_ti: Vector2 = Vector2(float(ti.x) * _tile_size, float(ti.y) * _tile_size)
			var ph_ti: float = float(ti.x * 5 + ti.y * 7) * 0.45
			var glint_ti: float = 0.5 + 0.5 * sin(_time * 4.2 + ph_ti)
			draw_rect(Rect2(orig_ti + Vector2(4.0, 4.0), Vector2(_tile_size - 8.0, _tile_size - 8.0)), Color(0.68, 0.94, 1.0, 0.12 + glint_ti * 0.16), false, 1.8)
			var cr_a: float = 0.26 + glint_ti * 0.34
			var c_mid: Vector2 = orig_ti + Vector2(half, half)
			draw_line(c_mid + Vector2(-12.0, -9.0), c_mid + Vector2(-2.0, 1.0), Color(0.92, 0.99, 1.0, cr_a), 1.6)
			draw_line(c_mid + Vector2(-2.0, 1.0), c_mid + Vector2(11.0, -5.0), Color(0.92, 0.99, 1.0, cr_a), 1.6)
			draw_line(c_mid + Vector2(-2.0, 1.0), c_mid + Vector2(4.0, 12.0), Color(0.84, 0.97, 1.0, cr_a * 0.85), 1.4)
			if glint_ti > 0.76:
				var sp_ti: Vector2 = orig_ti + Vector2(_tile_size * 0.26, _tile_size * 0.72)
				var sz_ti: float = (glint_ti - 0.76) * 20.0
				draw_line(sp_ti + Vector2(-sz_ti, 0.0), sp_ti + Vector2(sz_ti, 0.0), Color(1.0, 1.0, 1.0, 0.86), 1.6)
				draw_line(sp_ti + Vector2(0.0, -sz_ti), sp_ti + Vector2(0.0, sz_ti), Color(1.0, 1.0, 1.0, 0.86), 1.6)

		# 14. Oran Berry ('o'): bobbing cyan-gold sparkle ring & orbiting starlight motes
		for bp: Vector2i in _berries:
			var center_bp: Vector2 = Vector2((float(bp.x) + 0.5) * _tile_size, (float(bp.y) + 0.5) * _tile_size)
			var ph_bp: float = float(bp.x * 3 + bp.y * 7) * 0.5
			var bob_bp: float = sin(_time * 4.2 + ph_bp) * 3.0
			var pulse_bp: float = 0.5 + 0.5 * sin(_time * 5.2 + ph_bp)
			var ring_c: Vector2 = center_bp + Vector2(0.0, bob_bp * 0.5)
			draw_arc(ring_c, half * (0.50 + pulse_bp * 0.10), 0.0, TAU, 24, Color(0.38, 0.94, 1.0, 0.34 + pulse_bp * 0.26), 2.2)
			draw_arc(ring_c, half * (0.36 + pulse_bp * 0.06), 0.0, TAU, 20, Color(1.0, 0.90, 0.36, 0.28 + pulse_bp * 0.24), 1.6)
			for m_i: int in range(3):
				var ang_m: float = _time * 2.8 + ph_bp + float(m_i) * (TAU / 3.0)
				var mp: Vector2 = ring_c + Vector2(cos(ang_m) * (half * 0.58), sin(ang_m) * (half * 0.44))
				var mcol: Color = Color(1.0, 0.94, 0.48, 0.86) if (m_i % 2 == 0) else Color(0.56, 0.98, 1.0, 0.86)
				var msz: float = 2.6 + 0.9 * sin(_time * 8.0 + float(m_i))
				draw_rect(Rect2(mp - Vector2(msz * 0.5, msz * 0.5), Vector2(msz, msz)), mcol, true)

		# 15. Phase Even Gates ('('): glowing cyan parity barrier when closed
		for peg: Vector2i in _phase_even_gates:
			var orig_pe: Vector2 = Vector2(float(peg.x) * _tile_size, float(peg.y) * _tile_size)
			var hum_pe: float = 0.5 + 0.5 * sin(_time * 10.5 + float(peg.x + peg.y))
			if not _phase_even_open:
				draw_rect(Rect2(orig_pe + Vector2(4.0, 4.0), Vector2(_tile_size - 8.0, _tile_size - 8.0)), Color(0.24, 0.92, 1.0, 0.28 + hum_pe * 0.22), false, 2.6)
				draw_rect(Rect2(orig_pe + Vector2(8.0, half - 7.0), Vector2(_tile_size - 16.0, 14.0)), Color(0.16, 0.78, 1.0, 0.28 + hum_pe * 0.22), true)
				draw_line(orig_pe + Vector2(10.0, half), orig_pe + Vector2(_tile_size - 10.0, half), Color(0.84, 0.99, 1.0, 0.76 + hum_pe * 0.22), 2.8)
			else:
				draw_rect(Rect2(orig_pe + Vector2(5.0, 5.0), Vector2(_tile_size - 10.0, _tile_size - 10.0)), Color(0.26, 0.92, 1.0, 0.14 + hum_pe * 0.10), false, 1.6)

		# 16. Phase Odd Gates (')'): glowing magenta parity barrier when closed
		for pog: Vector2i in _phase_odd_gates:
			var orig_po: Vector2 = Vector2(float(pog.x) * _tile_size, float(pog.y) * _tile_size)
			var hum_po: float = 0.5 + 0.5 * sin(_time * 10.5 + float(pog.x * 2 + pog.y))
			if not _phase_odd_open:
				draw_rect(Rect2(orig_po + Vector2(4.0, 4.0), Vector2(_tile_size - 8.0, _tile_size - 8.0)), Color(0.98, 0.36, 0.92, 0.28 + hum_po * 0.22), false, 2.6)
				draw_rect(Rect2(orig_po + Vector2(8.0, half - 7.0), Vector2(_tile_size - 16.0, 14.0)), Color(0.86, 0.24, 0.88, 0.28 + hum_po * 0.22), true)
				draw_line(orig_po + Vector2(10.0, half), orig_po + Vector2(_tile_size - 10.0, half), Color(1.0, 0.84, 0.98, 0.76 + hum_po * 0.22), 2.8)
			else:
				draw_rect(Rect2(orig_po + Vector2(5.0, 5.0), Vector2(_tile_size - 10.0, _tile_size - 10.0)), Color(0.98, 0.42, 0.92, 0.14 + hum_po * 0.10), false, 1.6)


# =============================================================================
# INNER CLASS 4: 12-BIOME AMBIENT FLOATING PARTICLES
# =============================================================================

class _AmbientParticlesLayer extends Node2D:
	var _biome: String = "viridian_forest"
	var _bounds: Vector2 = Vector2(512.0, 384.0)
	var _particles: Array[Dictionary] = []
	var _time: float = 0.0

	func configure(p_biome: String, board_size: Vector2) -> void:
		_biome = p_biome
		_bounds = Vector2(maxf(128.0, board_size.x), maxf(128.0, board_size.y))
		_particles.clear()
		var count: int = 18
		for i: int in range(count):
			_particles.append(_make_particle(true, i))
		queue_redraw()

	func _make_particle(random_y: bool, seed_idx: int) -> Dictionary:
		var px: float = randf_range(-12.0, _bounds.x + 12.0)
		var py: float = randf_range(-12.0, _bounds.y + 12.0) if random_y else 0.0
		var vx: float = 0.0
		var vy: float = 0.0
		var sz: float = 4.0
		var col: Color = Color.WHITE

		match _biome:
			"viridian_forest":
				if not random_y:
					py = -10.0
				vx = randf_range(10.0, 22.0)
				vy = randf_range(12.0, 24.0)
				sz = randf_range(3.5, 6.2)
				col = Color(0.46, 0.88, 0.36, 0.72) if (seed_idx % 2 == 0) else Color(0.76, 0.94, 0.42, 0.64)
			"mt_moon":
				if not random_y:
					py = _bounds.y + 10.0
				vx = randf_range(-6.0, 6.0)
				vy = -randf_range(8.0, 17.0)
				sz = randf_range(2.8, 5.0)
				col = Color(0.42, 0.82, 1.0, 0.64) if (seed_idx % 2 == 0) else Color(0.76, 0.94, 1.0, 0.56)
			"vermilion_ember":
				if not random_y:
					py = _bounds.y + 10.0
				vx = randf_range(-10.0, 14.0)
				vy = -randf_range(18.0, 36.0)
				sz = randf_range(2.8, 5.2)
				col = Color(1.0, 0.44, 0.14, 0.82) if (seed_idx % 2 == 0) else Color(1.0, 0.80, 0.24, 0.78)
			"seafoam_ice":
				if not random_y:
					py = -10.0
				vx = randf_range(-8.0, 8.0)
				vy = randf_range(14.0, 28.0)
				sz = randf_range(3.2, 5.4)
				col = Color(0.86, 0.98, 1.0, 0.76) if (seed_idx % 2 == 0) else Color(0.58, 0.90, 1.0, 0.66)
			"violet_wind":
				if not random_y:
					px = -18.0
				vx = randf_range(46.0, 84.0)
				vy = randf_range(-8.0, 8.0)
				sz = randf_range(12.0, 22.0)
				col = Color(0.68, 0.96, 0.86, 0.48) if (seed_idx % 2 == 0) else Color(0.88, 0.98, 0.68, 0.44)
			"goldenrod_prism":
				if not random_y:
					py = _bounds.y + 10.0
				vx = randf_range(-5.0, 5.0)
				vy = -randf_range(9.0, 18.0)
				sz = randf_range(4.0, 6.4)
				col = Color.from_hsv(fmod(float(seed_idx) * 0.17, 1.0), 0.52, 1.0, 0.74)
			"saffron_psychic":
				if not random_y:
					py = _bounds.y + 10.0
				vx = randf_range(-7.0, 7.0)
				vy = -randf_range(10.0, 20.0)
				sz = randf_range(3.4, 5.8)
				col = Color(0.92, 0.50, 1.0, 0.70) if (seed_idx % 2 == 0) else Color(0.42, 0.92, 1.0, 0.64)
			"fuchsia_fortress":
				if not random_y:
					py = -10.0
				vx = randf_range(-18.0, -8.0)
				vy = randf_range(14.0, 26.0)
				sz = randf_range(3.8, 6.2)
				col = Color(0.96, 0.54, 0.74, 0.72) if (seed_idx % 2 == 0) else Color(0.76, 0.30, 0.54, 0.68)
			"blackthorn_dragon":
				if not random_y:
					py = _bounds.y + 10.0
				vx = randf_range(-8.0, 8.0)
				vy = -randf_range(14.0, 26.0)
				sz = randf_range(3.6, 6.0)
				col = Color(0.28, 0.96, 0.64, 0.74) if (seed_idx % 2 == 0) else Color(1.0, 0.84, 0.32, 0.72)
			"twinleaf_coop":
				if not random_y:
					py = _bounds.y + 10.0
				vx = randf_range(-8.0, 8.0)
				vy = -randf_range(10.0, 20.0)
				sz = randf_range(3.6, 6.0)
				col = Color(0.46, 0.86, 1.0, 0.78) if (seed_idx % 2 == 0) else Color(1.0, 0.90, 0.52, 0.80)
			"mt_silver_master":
				if not random_y:
					py = -10.0
				vx = randf_range(-16.0, -5.0)
				vy = randf_range(16.0, 30.0)
				sz = randf_range(3.2, 5.8)
				col = Color(0.95, 0.98, 1.0, 0.84) if (seed_idx % 2 == 0) else Color(0.70, 0.84, 1.0, 0.74)
			_: # victory_road
				if not random_y:
					py = _bounds.y + 10.0
				vx = randf_range(-10.0, 12.0)
				vy = -randf_range(18.0, 34.0)
				sz = randf_range(3.2, 5.4)
				col = Color(1.0, 0.82, 0.26, 0.80) if (seed_idx % 2 == 0) else Color(1.0, 0.34, 0.24, 0.76)

		return {
			"pos": Vector2(px, py),
			"vel": Vector2(vx, vy),
			"size": sz,
			"phase": randf_range(0.0, TAU),
			"color": col,
		}

	func _process(delta: float) -> void:
		if _particles.is_empty():
			return
		_time += delta
		for i: int in range(_particles.size()):
			var p: Dictionary = _particles[i]
			var pos: Vector2 = p["pos"] as Vector2
			var vel: Vector2 = p["vel"] as Vector2
			var ph: float = float(p["phase"])
			var sway: float = 3.0 if _biome == "violet_wind" else 9.0
			pos.x += (vel.x + sin(_time * 2.1 + ph) * sway) * delta
			pos.y += vel.y * delta

			if pos.x > _bounds.x + 24.0:
				pos.x = -18.0
				if _biome == "violet_wind":
					pos.y = randf_range(0.0, _bounds.y)
			elif pos.x < -24.0:
				pos.x = _bounds.x + 18.0
			if pos.y > _bounds.y + 20.0:
				pos.y = -14.0
				pos.x = randf_range(0.0, _bounds.x)
			elif pos.y < -20.0:
				pos.y = _bounds.y + 14.0
				pos.x = randf_range(0.0, _bounds.x)
			p["pos"] = pos
		queue_redraw()

	func _draw() -> void:
		for p: Dictionary in _particles:
			var pos: Vector2 = p["pos"] as Vector2
			var sz: float = float(p["size"])
			var ph: float = float(p["phase"])
			var col: Color = p["color"] as Color
			var shimmer: float = 0.65 + 0.35 * sin(_time * 3.8 + ph)
			col.a *= shimmer

			match _biome:
				"viridian_forest", "fuchsia_fortress":
					var ang: float = sin(_time * 2.5 + ph) * 0.78
					var dir: Vector2 = Vector2.from_angle(ang) * sz
					var perp: Vector2 = Vector2(-dir.y, dir.x) * 0.48
					var pts: PackedVector2Array = PackedVector2Array([
						pos - dir,
						pos + perp,
						pos + dir,
						pos - perp,
					])
					draw_colored_polygon(pts, col)
				"mt_moon":
					draw_circle(pos, sz * 0.62, col)
					var core_m: Color = Color(0.94, 0.99, 1.0, col.a * 0.9)
					draw_circle(pos, sz * 0.28, core_m)
				"seafoam_ice", "saffron_psychic":
					var pts2: PackedVector2Array = PackedVector2Array([
						pos + Vector2(0.0, -sz),
						pos + Vector2(sz * 0.75, 0.0),
						pos + Vector2(0.0, sz),
						pos + Vector2(-sz * 0.75, 0.0),
					])
					draw_colored_polygon(pts2, col)
				"violet_wind":
					var tail: Vector2 = pos - Vector2(sz, sin(_time * 4.0 + ph) * 3.0)
					draw_line(tail, pos, col, 2.2)
				"goldenrod_prism":
					var inner_s: float = sz * 0.34
					var s_pts: PackedVector2Array = PackedVector2Array([
						pos + Vector2(0.0, -sz),
						pos + Vector2(inner_s, -inner_s),
						pos + Vector2(sz, 0.0),
						pos + Vector2(inner_s, inner_s),
						pos + Vector2(0.0, sz),
						pos + Vector2(-inner_s, inner_s),
						pos + Vector2(-sz, 0.0),
						pos + Vector2(-inner_s, -inner_s),
					])
					draw_colored_polygon(s_pts, col)
				"blackthorn_dragon":
					var tail_d: Vector2 = pos + Vector2(sin(_time * 4.5 + ph) * 4.0, sz * 1.8)
					var trail_c: Color = Color(col.r, col.g, col.b, col.a * 0.45)
					draw_line(tail_d, pos, trail_c, 2.6)
					draw_circle(pos, sz * 0.56, col)
					draw_circle(pos, sz * 0.24, Color(1.0, 0.98, 0.82, col.a))
				"twinleaf_coop":
					# Twin floating sky-gold crystal motes orbiting together
					var orbit: Vector2 = Vector2(cos(_time * 2.4 + ph), sin(_time * 2.4 + ph)) * (sz * 1.15)
					var main_p: Vector2 = pos - orbit * 0.35
					var twin_p: Vector2 = pos + orbit * 0.65
					var main_pts: PackedVector2Array = PackedVector2Array([
						main_p + Vector2(0.0, -sz),
						main_p + Vector2(sz * 0.72, 0.0),
						main_p + Vector2(0.0, sz),
						main_p + Vector2(-sz * 0.72, 0.0),
					])
					draw_colored_polygon(main_pts, col)
					var twin_col: Color = Color(1.0, 0.95, 0.72, col.a * 0.9) if col.b > 0.85 else Color(0.56, 0.92, 1.0, col.a * 0.9)
					var tsz: float = sz * 0.56
					var twin_pts: PackedVector2Array = PackedVector2Array([
						twin_p + Vector2(0.0, -tsz),
						twin_p + Vector2(tsz * 0.72, 0.0),
						twin_p + Vector2(0.0, tsz),
						twin_p + Vector2(-tsz * 0.72, 0.0),
					])
					draw_colored_polygon(twin_pts, twin_col)
				"mt_silver_master":
					# Drifting alpine snow sparkle (crisp 6-branch frost star + silver glint)
					for k_s: int in range(3):
						var ang_s: float = float(k_s) * (PI / 3.0) + _time * 0.9 + ph
						var dv_s: Vector2 = Vector2.from_angle(ang_s) * sz
						draw_line(pos - dv_s, pos + dv_s, col, 1.5)
					draw_circle(pos, sz * 0.30, Color(1.0, 1.0, 1.0, col.a))
				_: # vermilion_ember, victory_road
					draw_rect(Rect2(pos - Vector2(sz * 0.5, sz * 0.5), Vector2(sz, sz)), col, true)


# =============================================================================
# INNER CLASS 5: V3 SKILL VFX, ELEMENTAL BEAMS, HINT OVERLAY & CONFETTI
# =============================================================================

class _BoardEffectsLayer extends Node2D:
	var _time: float = 0.0
	var _bursts: Array[Dictionary] = []
	var _beams: Array[Dictionary] = []
	var _vines: Array[Dictionary] = []
	var _conduct_arcs: Array[Dictionary] = []
	var _vault_trails: Array[Dictionary] = []
	var _confetti: Array[Dictionary] = []

	# Upgraded Hint state: "", "move", "skill", "switch"
	var _hint_mode: String = ""
	var _hint_world: Vector2 = Vector2.ZERO
	var _hint_dir: Vector2 = Vector2.DOWN
	var _hint_color: Color = Color(1.0, 0.90, 0.24, 1.0)
	var _hint_tile_size: float = 64.0

	# Subtle live facing-direction aim chevron around the player
	var _facing_active: bool = false
	var _facing_world: Vector2 = Vector2.ZERO
	var _facing_dir: Vector2 = Vector2.DOWN
	var _facing_color: Color = Color(1.0, 0.90, 0.24, 1.0)
	var _facing_tile_size: float = 64.0

	func clear_all() -> void:
		_bursts.clear()
		_beams.clear()
		_vines.clear()
		_conduct_arcs.clear()
		_vault_trails.clear()
		_confetti.clear()
		_hint_mode = ""
		_facing_active = false
		queue_redraw()

	func set_facing_indicator(world_pos: Vector2, dir_vec: Vector2i, accent_color: Color, ts: float) -> void:
		_facing_active = true
		_facing_world = world_pos
		var dv: Vector2 = Vector2(dir_vec)
		_facing_dir = dv.normalized() if dv.length_squared() > 0.01 else Vector2.DOWN
		_facing_color = accent_color
		_facing_tile_size = ts
		queue_redraw()

	func clear_facing_indicator() -> void:
		if _facing_active:
			_facing_active = false
			queue_redraw()

	func set_hint_move(world_pos: Vector2, dir_vec: Vector2i, ts: float) -> void:
		_hint_mode = "move"
		_hint_world = world_pos
		var dv: Vector2 = Vector2(dir_vec)
		_hint_dir = dv.normalized() if dv.length_squared() > 0.01 else Vector2.DOWN
		_hint_color = Color(1.0, 0.90, 0.24, 1.0)
		_hint_tile_size = ts
		queue_redraw()

	func set_hint_skill(world_pos: Vector2, dir_vec: Vector2i, elem_color: Color, ts: float) -> void:
		_hint_mode = "skill"
		_hint_world = world_pos
		var dv: Vector2 = Vector2(dir_vec)
		_hint_dir = dv.normalized() if dv.length_squared() > 0.01 else Vector2.DOWN
		_hint_color = elem_color
		_hint_tile_size = ts
		queue_redraw()

	func set_hint_switch(world_pos: Vector2, accent_color: Color, ts: float) -> void:
		_hint_mode = "switch"
		_hint_world = world_pos
		_hint_color = accent_color
		_hint_tile_size = ts
		queue_redraw()

	func clear_hint() -> void:
		if not _hint_mode.is_empty():
			_hint_mode = ""
			queue_redraw()

	func spawn_beam(from_world: Vector2, to_world: Vector2, element: String) -> void:
		var life: float = 0.36
		if element == "fire":
			life = 0.38
		elif element == "water":
			life = 0.34
		elif element == "aura":
			life = 0.32
		elif element == "ice":
			life = 0.38
		elif element == "psychic":
			life = 0.36
		elif element == "shadow":
			life = 0.30
		_beams.append({
			"from": from_world,
			"to": to_world,
			"element": element,
			"age": 0.0,
			"life": life,
			"seed": randf_range(0.0, 100.0),
		})
		queue_redraw()

	func spawn_shadow_streak(from_world: Vector2, to_world: Vector2) -> void:
		spawn_beam(from_world, to_world, "shadow")

	func spawn_vine_tether(from_world: Vector2, target_world: Vector2, target_node: Node2D, life: float = 0.34) -> void:
		_vines.append({
			"from": from_world,
			"to": target_world,
			"node": target_node,
			"age": 0.0,
			"life": life,
		})
		queue_redraw()

	func spawn_electric_network(grid_cells: Array[Vector2i], world_cells: Array[Vector2]) -> void:
		var pos_to_world: Dictionary = {}
		for i: int in range(mini(grid_cells.size(), world_cells.size())):
			pos_to_world[grid_cells[i]] = world_cells[i]
		var edges: Array[Dictionary] = []
		var seen: Dictionary = {}
		for cell: Vector2i in grid_cells:
			var a_w: Vector2 = pos_to_world[cell] as Vector2
			for n_off: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
				var nb: Vector2i = cell + n_off
				if pos_to_world.has(nb):
					var k: String = "%d,%d-%d,%d" % [cell.x, cell.y, nb.x, nb.y]
					if not seen.has(k):
						seen[k] = true
						edges.append({"a": a_w, "b": pos_to_world[nb] as Vector2})
		_conduct_arcs.append({
			"nodes": world_cells.duplicate(),
			"edges": edges,
			"age": 0.0,
			"life": 0.42,
			"seed": randf_range(0.0, 100.0),
		})
		queue_redraw()

	func spawn_vault_trail(world_pos: Vector2, dir_vec: Vector2i, strength: float = 1.0) -> void:
		_vault_trails.append({
			"pos": world_pos,
			"dir": Vector2(dir_vec).normalized() if dir_vec != Vector2i.ZERO else Vector2.RIGHT,
			"strength": strength,
			"age": 0.0,
			"life": 0.28,
		})
		queue_redraw()

	func spawn_goal_burst(world_pos: Vector2) -> void:
		_bursts.append({"kind": "goal", "pos": world_pos, "age": 0.0, "life": 0.55})
		queue_redraw()

	func spawn_warp_vortex(world_pos: Vector2, pair_id: int = 1) -> void:
		_bursts.append({"kind": "warp", "pos": world_pos, "pair": pair_id, "age": 0.0, "life": 0.45})
		queue_redraw()

	func spawn_gate_pulse(world_pos: Vector2, opened: bool, gate_kind: String = "plate") -> void:
		var k: String = "%s_%s" % [gate_kind, "open" if opened else "close"]
		_bursts.append({"kind": k, "pos": world_pos, "age": 0.0, "life": 0.44})
		queue_redraw()

	func spawn_pokeball_burst(world_pos: Vector2) -> void:
		_bursts.append({"kind": "pokeball", "pos": world_pos, "age": 0.0, "life": 0.48})
		queue_redraw()

	func spawn_squad_focus_burst(world_pos: Vector2, col: Color) -> void:
		_bursts.append({"kind": "squad_focus", "pos": world_pos, "color": col, "age": 0.0, "life": 0.40})
		queue_redraw()

	func spawn_shadow_burst(world_pos: Vector2) -> void:
		_bursts.append({"kind": "shadow", "pos": world_pos, "age": 0.0, "life": 0.38})
		queue_redraw()

	func spawn_aura_shockwave(world_pos: Vector2, dir_vec: Vector2i) -> void:
		var dv: Vector2 = Vector2(dir_vec).normalized() if dir_vec != Vector2i.ZERO else Vector2.RIGHT
		_bursts.append({"kind": "aura_impact", "pos": world_pos, "dir": dv, "age": 0.0, "life": 0.38})
		queue_redraw()

	func spawn_psychic_vortex(world_pos: Vector2) -> void:
		_bursts.append({"kind": "psychic_vortex", "pos": world_pos, "age": 0.0, "life": 0.44})
		queue_redraw()

	func spawn_prism_starburst(world_pos: Vector2, col: Color) -> void:
		_bursts.append({"kind": "prism", "pos": world_pos, "color": col, "age": 0.0, "life": 0.44})
		queue_redraw()

	func spawn_power_shockwave(world_pos: Vector2, dir_vec: Vector2i) -> void:
		var dv: Vector2 = Vector2(dir_vec).normalized() if dir_vec != Vector2i.ZERO else Vector2.RIGHT
		_bursts.append({"kind": "power_shove", "pos": world_pos, "dir": dv, "age": 0.0, "life": 0.34})
		queue_redraw()

	func spawn_wind_gust(world_pos: Vector2, dir_vec: Vector2i) -> void:
		var dv: Vector2 = Vector2(dir_vec).normalized() if dir_vec != Vector2i.ZERO else Vector2.RIGHT
		_bursts.append({"kind": "wind_gust", "pos": world_pos, "dir": dv, "age": 0.0, "life": 0.28})
		queue_redraw()

	func spawn_fizzle(world_pos: Vector2, col: Color) -> void:
		_bursts.append({"kind": "fizzle", "pos": world_pos, "color": col, "age": 0.0, "life": 0.24})
		queue_redraw()

	func spawn_terrain_reaction(world_pos: Vector2, reason: String) -> void:
		var k: String = "splash"
		var life: float = 0.44
		match reason:
			"thorn_chain_burn":
				k = "burn"
			"brazier_lit":
				k = "brazier"
			"fire_brake_ice", "squirtle_cool_lava", "ice_cools_lava":
				k = "steam"
			"wood_bridge", "squirtle_puddle", "ice_melts_to_water":
				k = "splash"
			"ice_bridge", "glaceon_ice_beam":
				k = "frost"
			"thin_ice_crack":
				k = "thin_ice_crack"
				life = 0.48
			"berry_pp_refill":
				k = "berry"
				life = 0.68
			"squirtle_puddle_evaporate":
				k = "evaporate"
			_:
				k = "steam"
		_bursts.append({"kind": k, "pos": world_pos, "age": 0.0, "life": life})
		queue_redraw()

	func spawn_victory_confetti(board_size: Vector2) -> void:
		var colors: Array[Color] = [
			Color(1.0, 0.86, 0.22, 1.0),
			Color(1.0, 0.36, 0.32, 1.0),
			Color(0.32, 0.86, 1.0, 1.0),
			Color(0.42, 0.94, 0.48, 1.0),
			Color(0.92, 0.48, 1.0, 1.0),
			Color(1.0, 0.98, 0.90, 1.0),
		]
		var w: float = maxf(256.0, board_size.x)
		var h: float = maxf(192.0, board_size.y)
		for i: int in range(72):
			_confetti.append({
				"pos": Vector2(randf_range(0.0, w), randf_range(-h * 0.25, h * 0.35)),
				"vel": Vector2(randf_range(-65.0, 65.0), randf_range(55.0, 145.0)),
				"age": 0.0,
				"life": randf_range(2.2, 3.6),
				"rot": randf_range(0.0, TAU),
				"rot_spd": randf_range(-7.5, 7.5),
				"size": Vector2(randf_range(5.0, 9.0), randf_range(4.0, 7.0)),
				"color": colors[i % colors.size()],
				"sparkle": (i % 5 == 0),
			})
		queue_redraw()

	func _process(delta: float) -> void:
		_time += delta
		var dirty: bool = (not _hint_mode.is_empty()) or _facing_active

		if _age_list(_bursts, delta):
			dirty = true
		if _age_list(_beams, delta):
			dirty = true
		if _age_list(_vines, delta):
			dirty = true
		if _age_list(_conduct_arcs, delta):
			dirty = true
		if _age_list(_vault_trails, delta):
			dirty = true

		if not _confetti.is_empty():
			var j: int = _confetti.size() - 1
			while j >= 0:
				var c: Dictionary = _confetti[j]
				c["age"] = float(c["age"]) + delta
				if float(c["age"]) >= float(c["life"]):
					_confetti.remove_at(j)
				else:
					var pos: Vector2 = c["pos"] as Vector2
					var vel: Vector2 = c["vel"] as Vector2
					vel.x *= pow(0.55, delta)
					vel.y += 28.0 * delta
					pos += vel * delta
					pos.x += sin(_time * 5.0 + float(j)) * 18.0 * delta
					c["pos"] = pos
					c["vel"] = vel
					c["rot"] = float(c["rot"]) + float(c["rot_spd"]) * delta
				j -= 1
			dirty = true

		if dirty:
			queue_redraw()

	func _age_list(arr: Array[Dictionary], delta: float) -> bool:
		if arr.is_empty():
			return false
		var i: int = arr.size() - 1
		while i >= 0:
			var item: Dictionary = arr[i]
			item["age"] = float(item["age"]) + delta
			if float(item["age"]) >= float(item["life"]):
				arr.remove_at(i)
			i -= 1
		return true

	func _draw() -> void:
		# 1. Eevee vault speed afterimages
		for vt: Dictionary in _vault_trails:
			var t_v: float = clampf(float(vt["age"]) / maxf(0.01, float(vt["life"])), 0.0, 1.0)
			var alpha_v: float = (1.0 - t_v) * (1.0 - t_v) * 0.85 * float(vt.get("strength", 1.0))
			var pos_v: Vector2 = vt["pos"] as Vector2
			var dir_v: Vector2 = vt["dir"] as Vector2
			var perp_v: Vector2 = Vector2(-dir_v.y, dir_v.x)
			draw_arc(pos_v, 10.0 + t_v * 16.0, 0.0, TAU, 20, Color(1.0, 0.84, 0.32, alpha_v), 3.0 * (1.0 - t_v * 0.5))
			# Speed streak lines trailing behind Eevee
			for k_v: int in range(3):
				var off_v: Vector2 = perp_v * (float(k_v - 1) * 7.0)
				draw_line(pos_v + off_v, pos_v + off_v - dir_v * (16.0 + t_v * 10.0), Color(1.0, 0.94, 0.62, alpha_v), 2.2)

		# 2. Conducted electric network surge arcs
		for net: Dictionary in _conduct_arcs:
			var t_n: float = clampf(float(net["age"]) / maxf(0.01, float(net["life"])), 0.0, 1.0)
			var alpha_n: float = (1.0 - t_n) * 0.95
			var seed_n: float = float(net["seed"])
			var nodes_n: Array = net["nodes"] as Array
			var edges_n: Array = net["edges"] as Array
			for e_var: Variant in edges_n:
				var e_dict: Dictionary = e_var as Dictionary
				_draw_lightning_bolt(e_dict["a"] as Vector2, e_dict["b"] as Vector2, alpha_n, 0.72, seed_n)
			for n_var: Variant in nodes_n:
				var np: Vector2 = n_var as Vector2
				draw_arc(np, 10.0 + t_n * 24.0, 0.0, TAU, 20, Color(0.42, 0.94, 1.0, alpha_n * 0.75), 2.6 * (1.0 - t_n * 0.5))
				_draw_star(np + Vector2(sin(_time * 22.0 + np.x) * 8.0, cos(_time * 20.0 + np.y) * 8.0), 5.0 * (1.0 - t_n * 0.4), Color(1.0, 0.96, 0.42, alpha_n))

		# 3. Elemental Beams (Electric / Fire / Water / Aura / Ice / Psychic / Shadow)
		for bm: Dictionary in _beams:
			var t_b: float = clampf(float(bm["age"]) / maxf(0.01, float(bm["life"])), 0.0, 1.0)
			var from_b: Vector2 = bm["from"] as Vector2
			var to_b: Vector2 = bm["to"] as Vector2
			var elem_b: String = str(bm["element"])
			var seed_b: float = float(bm["seed"])
			if elem_b == "electric":
				var reach_e: float = minf(1.0, t_b * 5.0)
				var cur_end: Vector2 = from_b.lerp(to_b, reach_e)
				var alpha_e: float = clampf((1.0 - t_b) * 1.4, 0.0, 1.0)
				_draw_lightning_bolt(from_b, cur_end, alpha_e, 1.0, seed_b)
				_draw_lightning_bolt(from_b, cur_end, alpha_e * 0.65, 0.65, seed_b + 17.3)
			elif elem_b == "fire":
				_draw_fire_jet(from_b, to_b, t_b, seed_b)
			elif elem_b == "water":
				_draw_water_stream(from_b, to_b, t_b, seed_b)
			elif elem_b == "aura":
				_draw_aura_sphere(from_b, to_b, t_b, seed_b)
			elif elem_b == "ice":
				_draw_ice_beam(from_b, to_b, t_b, seed_b)
			elif elem_b == "psychic":
				_draw_psychic_exchange(from_b, to_b, t_b, seed_b)
			elif elem_b == "shadow":
				_draw_shadow_streak(from_b, to_b, t_b, seed_b)

		# 4. Bulbasaur Vine Whip Tethers
		for vn: Dictionary in _vines:
			var t_vn: float = clampf(float(vn["age"]) / maxf(0.01, float(vn["life"])), 0.0, 1.0)
			var from_vn: Vector2 = vn["from"] as Vector2
			var to_vn: Vector2 = vn["to"] as Vector2
			var node_vn: Variant = vn.get("node", null)
			if node_vn is Node2D and is_instance_valid(node_vn as Node2D):
				to_vn = (node_vn as Node2D).position
			_draw_vine_whip(from_vn, to_vn, t_vn)

		# 5. Transient bursts
		for b: Dictionary in _bursts:
			var t: float = clampf(float(b["age"]) / maxf(0.01, float(b["life"])), 0.0, 1.0)
			var ease_t: float = 1.0 - pow(1.0 - t, 3.0)
			var pos: Vector2 = b["pos"] as Vector2
			var kind: String = str(b["kind"])

			if kind == "goal":
				draw_arc(pos, 14.0 + ease_t * 42.0, 0.0, TAU, 32, Color(1.0, 0.88, 0.24, (1.0 - t) * 0.95), 4.2 * (1.0 - t * 0.6))
				draw_arc(pos, 8.0 + ease_t * 28.0, 0.0, TAU, 24, Color(1.0, 0.98, 0.78, (1.0 - t) * 0.85), 2.4)
				for k: int in range(10):
					var ang: float = float(k) * (TAU / 10.0) + t * 0.6
					var p: Vector2 = pos + Vector2.from_angle(ang) * (14.0 + ease_t * 40.0)
					_draw_star(p, 7.0 * (1.0 - t * 0.65), Color(1.0, 0.92, 0.34, (1.0 - t) * 0.95))
			elif kind == "warp":
				var pair_id: int = int(b.get("pair", 1))
				var c_outer: Color = Color(0.78, 0.38, 1.0, (1.0 - t) * 0.95) if pair_id == 1 else Color(0.24, 0.95, 0.56, (1.0 - t) * 0.95)
				var c_inner: Color = Color(0.38, 0.94, 1.0, (1.0 - t) * 0.90) if pair_id == 1 else Color(1.0, 0.86, 0.26, (1.0 - t) * 0.90)
				var c_col: Color = Color(0.92, 0.72, 1.0, (1.0 - t) * 0.42) if pair_id == 1 else Color(0.68, 1.0, 0.78, (1.0 - t) * 0.42)
				draw_arc(pos, 10.0 + ease_t * 36.0, _time * 10.0, _time * 10.0 + TAU * 0.78, 24, c_outer, 4.0)
				draw_arc(pos, maxf(4.0, 32.0 - ease_t * 22.0), -_time * 10.0, -_time * 10.0 + TAU * 0.78, 20, c_inner, 3.0)
				var beam_w: float = (1.0 - t) * 24.0
				draw_rect(Rect2(pos.x - beam_w * 0.5, pos.y - 44.0, beam_w, 88.0), c_col, true)
			elif kind.ends_with("_open") or kind.ends_with("_close"):
				var col_g: Color
				if kind == "electric_open":
					col_g = Color(0.40, 0.94, 1.0, (1.0 - t) * 0.95)
				elif kind == "electric_close":
					col_g = Color(0.24, 0.52, 1.0, (1.0 - t) * 0.92)
				elif kind == "fire_open":
					col_g = Color(1.0, 0.80, 0.24, (1.0 - t) * 0.95)
				elif kind == "fire_close":
					col_g = Color(1.0, 0.30, 0.14, (1.0 - t) * 0.92)
				elif kind == "phase_even_open":
					col_g = Color(0.32, 0.96, 1.0, (1.0 - t) * 0.92)
				elif kind == "phase_even_close":
					col_g = Color(0.14, 0.64, 0.95, (1.0 - t) * 0.88)
				elif kind == "phase_odd_open":
					col_g = Color(1.0, 0.52, 0.96, (1.0 - t) * 0.92)
				elif kind == "phase_odd_close":
					col_g = Color(0.84, 0.22, 0.88, (1.0 - t) * 0.88)
				elif kind.ends_with("_open"):
					col_g = Color(0.36, 1.0, 0.58, (1.0 - t) * 0.92)
				else:
					col_g = Color(1.0, 0.28, 0.28, (1.0 - t) * 0.92)
				draw_arc(pos, 12.0 + ease_t * 36.0, 0.0, TAU, 26, col_g, 4.0 * (1.0 - t * 0.5))
				draw_arc(pos, 6.0 + ease_t * 22.0, 0.0, TAU, 20, col_g.lightened(0.45), 2.2 * (1.0 - t * 0.5))
			elif kind == "squad_focus":
				var f_col: Color = b.get("color", Color(0.38, 0.92, 1.0, 1.0)) as Color
				var alpha_sf: float = (1.0 - t) * 0.95
				draw_arc(pos, 10.0 + ease_t * 34.0, 0.0, TAU, 28, Color(f_col.r, f_col.g, f_col.b, alpha_sf), 3.8 * (1.0 - t * 0.55))
				draw_arc(pos, 26.0 - ease_t * 14.0, 0.0, TAU, 24, Color(1.0, 0.96, 0.78, alpha_sf * 0.88), 2.2)
				for m_sf: int in range(4):
					var ang_sf: float = float(m_sf) * (TAU * 0.25) + PI * 0.25
					var u_sf: Vector2 = Vector2.from_angle(ang_sf)
					var p_sf: Vector2 = pos + u_sf * (26.0 - ease_t * 12.0)
					_draw_star(p_sf, 5.4 * (1.0 - t * 0.5), Color(f_col.r, f_col.g, f_col.b, alpha_sf).lightened(0.35))
			elif kind == "shadow":
				var alpha_sh: float = (1.0 - t) * 0.95
				draw_circle(pos, 18.0 * (1.0 - t * 0.45), Color(0.14, 0.05, 0.28, alpha_sh * 0.55))
				draw_arc(pos, 8.0 + ease_t * 34.0, _time * 8.0, _time * 8.0 + TAU * 0.82, 24, Color(0.62, 0.36, 1.0, alpha_sh), 3.8 * (1.0 - t * 0.5))
				for k_sh: int in range(6):
					var ang_sh: float = float(k_sh) * (TAU / 6.0) + t * 1.4
					var wp_sh: Vector2 = pos + Vector2(cos(ang_sh) * (8.0 + ease_t * 24.0), sin(ang_sh) * (6.0 + ease_t * 18.0) - ease_t * 16.0)
					var wcol_sh: Color = Color(0.72, 0.42, 1.0, alpha_sh) if (k_sh % 2 == 0) else Color(0.24, 0.08, 0.42, alpha_sh)
					var wsz_sh: float = 5.8 * (1.0 - t * 0.55)
					draw_rect(Rect2(wp_sh - Vector2(wsz_sh * 0.5, wsz_sh * 0.5), Vector2(wsz_sh, wsz_sh)), wcol_sh, true)
			elif kind == "aura_impact":
				var alpha_ai: float = (1.0 - t) * 0.96
				draw_circle(pos, 16.0 * (1.0 - t * 0.6), Color(0.32, 0.84, 1.0, alpha_ai * 0.42))
				draw_arc(pos, 10.0 + ease_t * 42.0, 0.0, TAU, 30, Color(0.22, 0.60, 1.0, alpha_ai), 4.6 * (1.0 - t * 0.55))
				draw_arc(pos, 6.0 + ease_t * 28.0, 0.0, TAU, 24, Color(0.66, 0.96, 1.0, alpha_ai * 0.92), 2.8 * (1.0 - t * 0.5))
				for k_ai: int in range(8):
					var ang_ai: float = float(k_ai) * (TAU / 8.0) + t * 0.4
					var u_ai: Vector2 = Vector2.from_angle(ang_ai)
					draw_line(pos + u_ai * (8.0 + ease_t * 14.0), pos + u_ai * (16.0 + ease_t * 36.0), Color(0.46, 0.94, 1.0, alpha_ai), 2.4)
			elif kind == "psychic_vortex":
				var alpha_pv: float = (1.0 - t) * 0.95
				var rot_pv: float = _time * 11.0
				draw_arc(pos, 10.0 + ease_t * 36.0, rot_pv, rot_pv + TAU * 0.78, 24, Color(1.0, 0.46, 0.80, alpha_pv), 3.8 * (1.0 - t * 0.5))
				draw_arc(pos, maxf(4.0, 30.0 - ease_t * 20.0), -rot_pv * 1.2, -rot_pv * 1.2 + TAU * 0.75, 20, Color(0.76, 0.46, 1.0, alpha_pv), 2.8)
				for k_pv: int in range(6):
					var ang_pv: float = rot_pv * 0.6 + float(k_pv) * (TAU / 6.0)
					var p_pv: Vector2 = pos + Vector2.from_angle(ang_pv) * (10.0 + ease_t * 28.0)
					var c_pv: Color = Color(1.0, 0.72, 0.90, alpha_pv) if (k_pv % 2 == 0) else Color(0.84, 0.66, 1.0, alpha_pv)
					_draw_star(p_pv, 5.5 * (1.0 - t * 0.5), c_pv)
			elif kind == "berry":
				var alpha_by: float = clampf((1.0 - t) * 1.35, 0.0, 1.0)
				draw_arc(pos, 10.0 + ease_t * 36.0, 0.0, TAU, 26, Color(0.32, 0.94, 1.0, alpha_by * 0.90), 3.4 * (1.0 - t * 0.55))
				draw_arc(pos, 6.0 + ease_t * 24.0, 0.0, TAU, 22, Color(1.0, 0.88, 0.30, alpha_by * 0.92), 2.4 * (1.0 - t * 0.5))
				for k_by: int in range(8):
					var ang_by: float = float(k_by) * (TAU / 8.0) + t * 0.85
					var p_by: Vector2 = pos + Vector2.from_angle(ang_by) * (8.0 + ease_t * 30.0) + Vector2(0.0, -ease_t * 10.0)
					var col_by: Color = Color(1.0, 0.92, 0.34, alpha_by) if (k_by % 2 == 0) else Color(0.42, 0.96, 1.0, alpha_by)
					_draw_star(p_by, 5.8 * (1.0 - t * 0.55), col_by)
				var font_by: Font = ThemeDB.fallback_font
				if font_by != null:
					var text_pos: Vector2 = pos + Vector2(-22.0, -14.0 - ease_t * 28.0)
					draw_string(font_by, text_pos + Vector2(1.5, 1.5), "+1 PP", HORIZONTAL_ALIGNMENT_CENTER, 44.0, 14, Color(0.06, 0.10, 0.18, alpha_by))
					draw_string(font_by, text_pos, "+1 PP", HORIZONTAL_ALIGNMENT_CENTER, 44.0, 14, Color(0.68, 1.0, 0.96, alpha_by))
			elif kind == "thin_ice_crack":
				var alpha_ic: float = (1.0 - t) * 0.95
				draw_arc(pos, 8.0 + ease_t * 34.0, 0.0, TAU, 24, Color(0.28, 0.80, 1.0, alpha_ic * 0.86), 3.2 * (1.0 - t * 0.55))
				draw_arc(pos, 4.0 + ease_t * 22.0, 0.0, TAU, 18, Color(0.86, 0.98, 1.0, alpha_ic * 0.90), 2.0)
				for k_ic: int in range(6):
					var ang_ic: float = float(k_ic) * (TAU / 6.0) + 0.35
					var shard_p: Vector2 = pos + Vector2(cos(ang_ic) * (8.0 + ease_t * 28.0), sin(ang_ic) * (6.0 + ease_t * 20.0) - sin(t * PI) * 14.0)
					var s_sz: float = 5.4 * (1.0 - t * 0.45)
					var shard_rot: float = ang_ic + t * 5.0
					var sa: Vector2 = Vector2.from_angle(shard_rot)
					var sb: Vector2 = Vector2(-sa.y, sa.x)
					var shard_pts: PackedVector2Array = PackedVector2Array([
						shard_p + sa * s_sz,
						shard_p + sb * (s_sz * 0.55),
						shard_p - sa * (s_sz * 0.8),
						shard_p - sb * (s_sz * 0.45),
					])
					var s_col: Color = Color(0.84, 0.98, 1.0, alpha_ic) if (k_ic % 2 == 0) else Color(0.46, 0.88, 1.0, alpha_ic)
					draw_colored_polygon(shard_pts, s_col)
			elif kind == "pokeball":
				draw_arc(pos, 10.0 + ease_t * 38.0, 0.0, TAU, 28, Color(1.0, 0.34, 0.30, (1.0 - t) * 0.92), 3.8 * (1.0 - t * 0.5))
				draw_arc(pos, 6.0 + ease_t * 24.0, 0.0, TAU, 24, Color(1.0, 1.0, 1.0, (1.0 - t) * 0.92), 2.8)
				for m: int in range(8):
					var ang_p: float = float(m) * (TAU / 8.0) - t * 0.9
					var sp_p: Vector2 = pos + Vector2.from_angle(ang_p) * (10.0 + ease_t * 34.0)
					var c_p: Color = Color(1.0, 0.92, 0.32, (1.0 - t)) if (m % 2 == 0) else Color(1.0, 1.0, 1.0, (1.0 - t))
					_draw_star(sp_p, 6.0 * (1.0 - t * 0.6), c_p)
			elif kind == "prism":
				var pcol: Color = b.get("color", Color(1.0, 0.92, 0.40, 1.0)) as Color
				var alpha_pr: float = (1.0 - t) * 0.95
				draw_arc(pos, 10.0 + ease_t * 40.0, 0.0, TAU, 28, Color(pcol.r, pcol.g, pcol.b, alpha_pr), 3.8 * (1.0 - t * 0.5))
				for k_pr: int in range(8):
					var ang_pr: float = float(k_pr) * (TAU / 8.0)
					var d_pr: Vector2 = Vector2.from_angle(ang_pr)
					var r_col: Color = Color.from_hsv(fmod(float(k_pr) * 0.125 + t * 0.5, 1.0), 0.60, 1.0, alpha_pr)
					draw_line(pos + d_pr * 8.0, pos + d_pr * (16.0 + ease_t * 34.0), r_col, 3.0 * (1.0 - t * 0.5))
					_draw_star(pos + d_pr * (16.0 + ease_t * 34.0), 5.5 * (1.0 - t * 0.5), r_col)
			elif kind == "power_shove":
				var dv_p: Vector2 = b.get("dir", Vector2.RIGHT) as Vector2
				var base_ang: float = dv_p.angle()
				var alpha_ps: float = (1.0 - t) * 0.95
				draw_arc(pos, 12.0 + ease_t * 38.0, base_ang - 1.15, base_ang + 1.15, 20, Color(1.0, 0.64, 0.22, alpha_ps), 5.2 * (1.0 - t * 0.55))
				draw_arc(pos, 8.0 + ease_t * 28.0, base_ang - 0.95, base_ang + 0.95, 16, Color(1.0, 0.96, 0.72, alpha_ps), 2.8 * (1.0 - t * 0.5))
				for k_ps: int in range(5):
					var ang_s: float = base_ang + (float(k_ps) - 2.0) * 0.36
					var u_s: Vector2 = Vector2.from_angle(ang_s)
					draw_line(pos + u_s * (10.0 + ease_t * 16.0), pos + u_s * (20.0 + ease_t * 34.0), Color(1.0, 0.92, 0.58, alpha_ps), 2.6)
			elif kind == "burn" or kind == "brazier":
				var alpha_br: float = (1.0 - t) * 0.95
				draw_arc(pos, 10.0 + ease_t * 32.0, 0.0, TAU, 24, Color(1.0, 0.44, 0.12, alpha_br), 3.8 * (1.0 - t * 0.5))
				for k_br: int in range(8):
					var ang_br: float = float(k_br) * (TAU / 8.0) + t * 0.8
					var p_br: Vector2 = pos + Vector2(cos(ang_br) * (8.0 + ease_t * 26.0), sin(ang_br) * (6.0 + ease_t * 18.0) - ease_t * 18.0)
					var col_br: Color = Color(1.0, 0.86, 0.28, alpha_br) if (k_br % 2 == 0) else (Color(0.28, 0.22, 0.20, alpha_br) if kind == "burn" else Color(1.0, 0.46, 0.12, alpha_br))
					var sz_br: float = 5.5 * (1.0 - t * 0.55)
					draw_rect(Rect2(p_br - Vector2(sz_br * 0.5, sz_br * 0.5), Vector2(sz_br, sz_br)), col_br, true)
			elif kind == "splash":
				var alpha_sp: float = (1.0 - t) * 0.92
				draw_arc(pos, 10.0 + ease_t * 32.0, 0.0, TAU, 24, Color(0.32, 0.84, 1.0, alpha_sp), 3.4 * (1.0 - t * 0.55))
				draw_arc(pos, 5.0 + ease_t * 20.0, 0.0, TAU, 20, Color(0.84, 0.98, 1.0, alpha_sp * 0.85), 2.0)
				for k_sp: int in range(6):
					var ang_sp: float = float(k_sp) * (TAU / 6.0)
					var p_sp: Vector2 = pos + Vector2(cos(ang_sp) * (8.0 + ease_t * 24.0), sin(ang_sp) * (6.0 + ease_t * 14.0) - sin(t * PI) * 16.0)
					draw_circle(p_sp, 3.6 * (1.0 - t * 0.5), Color(0.76, 0.96, 1.0, alpha_sp))
			elif kind == "steam":
				var alpha_st: float = (1.0 - t) * 0.78
				draw_arc(pos, 10.0 + ease_t * 28.0, 0.0, TAU, 22, Color(0.92, 0.95, 1.0, alpha_st * 0.7), 2.6)
				for k_st: int in range(6):
					var ang_st: float = float(k_st) * (TAU / 6.0) + 0.4
					var p_st: Vector2 = pos + Vector2(cos(ang_st) * (6.0 + ease_t * 18.0), sin(ang_st) * 8.0 - ease_t * 26.0)
					draw_circle(p_st, 6.5 + ease_t * 7.5, Color(0.94, 0.96, 1.0, alpha_st * 0.68))
			elif kind == "frost":
				var alpha_fr: float = (1.0 - t) * 0.94
				draw_arc(pos, 12.0 + ease_t * 32.0, 0.0, TAU, 24, Color(0.66, 0.95, 1.0, alpha_fr), 3.4 * (1.0 - t * 0.5))
				for k_fr: int in range(8):
					var ang_fr: float = float(k_fr) * (TAU / 8.0)
					_draw_star(pos + Vector2.from_angle(ang_fr) * (10.0 + ease_t * 28.0), 5.2 * (1.0 - t * 0.5), Color(0.88, 0.99, 1.0, alpha_fr))
			elif kind == "evaporate":
				var alpha_ev: float = (1.0 - t) * 0.65
				for k_ev: int in range(4):
					var p_ev: Vector2 = pos + Vector2((float(k_ev) - 1.5) * 9.0, -ease_t * 22.0)
					draw_circle(p_ev, 4.5 + ease_t * 4.0, Color(0.68, 0.90, 1.0, alpha_ev))
			elif kind == "wind_gust":
				var dv_w: Vector2 = b.get("dir", Vector2.RIGHT) as Vector2
				var perp_wg: Vector2 = Vector2(-dv_w.y, dv_w.x)
				var alpha_wg: float = (1.0 - t) * 0.78
				for k_wg: int in range(3):
					var off_wg: Vector2 = perp_wg * (float(k_wg - 1) * 11.0) + dv_w * (ease_t * 24.0 - 12.0)
					draw_line(pos + off_wg - dv_w * 16.0, pos + off_wg + dv_w * 10.0, Color(0.86, 0.99, 0.96, alpha_wg), 2.4)
			elif kind == "fizzle":
				var fcol: Color = b.get("color", Color(1.0, 0.85, 0.4, 1.0)) as Color
				var alpha_fz: float = (1.0 - t) * 0.85
				for k_fz: int in range(5):
					var ang_fz: float = float(k_fz) * (TAU / 5.0) + t * 2.0
					var p_fz: Vector2 = pos + Vector2.from_angle(ang_fz) * (4.0 + ease_t * 14.0)
					draw_circle(p_fz, 2.8 * (1.0 - t * 0.6), Color(fcol.r, fcol.g, fcol.b, alpha_fz))

		# 5.5 Subtle Player Facing Aim Chevron (always clarifies active aim direction for skills & turns)
		if _facing_active and _hint_mode.is_empty():
			_draw_facing_indicator()

		# 6. Upgraded Hint Overlay (move / skill / switch)
		if not _hint_mode.is_empty():
			_draw_hint_overlay()

		# 7. Stage-clear confetti & sparkles
		for c: Dictionary in _confetti:
			var ct: float = clampf(float(c["age"]) / maxf(0.01, float(c["life"])), 0.0, 1.0)
			var fade: float = clampf((1.0 - ct) * 3.0, 0.0, 1.0)
			var pos_c: Vector2 = c["pos"] as Vector2
			var col_c: Color = c["color"] as Color
			col_c.a *= fade
			if bool(c["sparkle"]):
				_draw_star(pos_c, 6.0 * (0.7 + 0.3 * sin(_time * 12.0)), col_c)
			else:
				var sz_c: Vector2 = c["size"] as Vector2
				var rot_c: float = float(c["rot"])
				var flip: float = maxf(0.25, absf(cos(rot_c * 1.4)))
				var hw: float = sz_c.x * 0.5
				var hh: float = sz_c.y * 0.5 * flip
				var ax: Vector2 = Vector2.from_angle(rot_c)
				var ay: Vector2 = Vector2(-ax.y, ax.x)
				var quad: PackedVector2Array = PackedVector2Array([
					pos_c - ax * hw - ay * hh,
					pos_c + ax * hw - ay * hh,
					pos_c + ax * hw + ay * hh,
					pos_c - ax * hw + ay * hh,
				])
				draw_colored_polygon(quad, col_c)

	func _draw_lightning_bolt(a: Vector2, b: Vector2, alpha: float, width_scale: float, seed_val: float) -> void:
		var delta_v: Vector2 = b - a
		var dist: float = delta_v.length()
		if dist < 2.0:
			return
		var dir: Vector2 = delta_v / dist
		var perp: Vector2 = Vector2(-dir.y, dir.x)
		var segs: int = clampi(int(dist / 22.0), 4, 16)
		var pts: PackedVector2Array = PackedVector2Array()
		pts.append(a)
		for i: int in range(1, segs):
			var frac: float = float(i) / float(segs)
			var env: float = sin(frac * PI)
			var jitter: float = sin(_time * 62.0 + seed_val + float(i) * 4.3) * 11.5 * env * width_scale
			pts.append(a.lerp(b, frac) + perp * jitter)
		pts.append(b)

		for i: int in range(pts.size() - 1):
			draw_line(pts[i], pts[i + 1], Color(0.26, 0.88, 1.0, alpha * 0.42), 11.0 * width_scale)
			draw_line(pts[i], pts[i + 1], Color(1.0, 0.90, 0.20, alpha * 0.96), 5.2 * width_scale)
			draw_line(pts[i], pts[i + 1], Color(1.0, 1.0, 0.94, alpha * 0.95), 2.2 * width_scale)
		draw_circle(b, 8.0 * width_scale, Color(1.0, 0.96, 0.56, alpha * 0.72))

	func _draw_fire_jet(a: Vector2, b: Vector2, t: float, seed_val: float) -> void:
		var reach: float = minf(1.0, t * 4.2)
		var cur_b: Vector2 = a.lerp(b, reach)
		var alpha: float = clampf((1.0 - t) * 1.45, 0.0, 1.0)
		var delta_v: Vector2 = cur_b - a
		var dist: float = delta_v.length()
		if dist < 2.0:
			return
		var dir: Vector2 = delta_v / dist
		var perp: Vector2 = Vector2(-dir.y, dir.x)
		# Layered flame core
		draw_line(a, cur_b, Color(0.98, 0.28, 0.06, alpha * 0.42), 20.0 * (1.0 - t * 0.35))
		draw_line(a, cur_b, Color(1.0, 0.56, 0.12, alpha * 0.88), 11.0 * (1.0 - t * 0.35))
		draw_line(a, cur_b, Color(1.0, 0.94, 0.52, alpha * 0.95), 4.6 * (1.0 - t * 0.4))
		# Tumbling fireball puffs & flying ember sparks along beam
		var steps: int = clampi(int(dist / 18.0), 3, 14)
		for i: int in range(steps):
			var frac: float = fmod(float(i) / float(steps) + t * 1.4, 1.0)
			var wob: float = sin(_time * 24.0 + seed_val + float(i) * 2.1) * 7.5
			var p: Vector2 = a.lerp(cur_b, frac) + perp * wob
			var rad: float = (6.0 + sin(frac * PI) * 5.5) * (1.0 - t * 0.45)
			draw_circle(p, rad, Color(1.0, 0.46, 0.10, alpha * 0.62))
			draw_circle(p, rad * 0.52, Color(1.0, 0.90, 0.36, alpha * 0.85))

	func _draw_water_stream(a: Vector2, b: Vector2, t: float, seed_val: float) -> void:
		var reach: float = minf(1.0, t * 4.5)
		var cur_b: Vector2 = a.lerp(b, reach)
		var alpha: float = clampf((1.0 - t) * 1.45, 0.0, 1.0)
		var delta_v: Vector2 = cur_b - a
		var dist: float = delta_v.length()
		if dist < 2.0:
			return
		var dir: Vector2 = delta_v / dist
		var perp: Vector2 = Vector2(-dir.y, dir.x)
		var segs: int = clampi(int(dist / 16.0), 4, 16)
		var pts: PackedVector2Array = PackedVector2Array()
		for i: int in range(segs + 1):
			var frac: float = float(i) / float(segs)
			var wave: float = sin(frac * TAU * 2.0 - _time * 28.0 + seed_val) * 4.2 * sin(frac * PI)
			pts.append(a.lerp(cur_b, frac) + perp * wave)
		for i: int in range(pts.size() - 1):
			draw_line(pts[i], pts[i + 1], Color(0.14, 0.54, 0.96, alpha * 0.48), 16.0 * (1.0 - t * 0.3))
			draw_line(pts[i], pts[i + 1], Color(0.32, 0.86, 1.0, alpha * 0.92), 8.5 * (1.0 - t * 0.3))
			draw_line(pts[i], pts[i + 1], Color(0.92, 0.99, 1.0, alpha * 0.92), 3.0 * (1.0 - t * 0.35))
		# Spray droplets at nozzle tip
		for k: int in range(5):
			var ang: float = dir.angle() + (float(k) - 2.0) * 0.48
			var sp_p: Vector2 = cur_b + Vector2.from_angle(ang) * (6.0 + t * 18.0)
			draw_circle(sp_p, 3.2 * (1.0 - t * 0.5), Color(0.84, 0.98, 1.0, alpha))

	func _draw_aura_sphere(a: Vector2, b: Vector2, t: float, seed_val: float) -> void:
		var travel: float = clampf(t / 0.42, 0.0, 1.0)
		var cur_p: Vector2 = a.lerp(b, travel)
		var alpha: float = clampf((1.0 - t) * 1.5, 0.0, 1.0)
		var trail_start: Vector2 = a.lerp(cur_p, maxf(0.0, travel - 0.55))
		draw_line(trail_start, cur_p, Color(0.14, 0.46, 1.0, alpha * 0.48), 16.0 * (1.0 - t * 0.35))
		draw_line(trail_start, cur_p, Color(0.38, 0.88, 1.0, alpha * 0.90), 7.2 * (1.0 - t * 0.35))
		var orb_rad: float = (13.0 if travel < 1.0 else 13.0 * (1.0 - (t - 0.42) / 0.58))
		if orb_rad > 1.0:
			draw_circle(cur_p, orb_rad * 1.35, Color(0.16, 0.52, 1.0, alpha * 0.45))
			draw_circle(cur_p, orb_rad, Color(0.28, 0.78, 1.0, alpha * 0.94))
			draw_circle(cur_p, orb_rad * 0.54, Color(0.92, 0.99, 1.0, alpha))
			var spin: float = _time * 16.0 + seed_val
			draw_arc(cur_p, orb_rad * 1.18, spin, spin + PI * 0.85, 14, Color(0.66, 0.96, 1.0, alpha), 2.4)
			draw_arc(cur_p, orb_rad * 1.18, spin + PI, spin + PI * 1.85, 14, Color(0.66, 0.96, 1.0, alpha), 2.4)

	func _draw_ice_beam(a: Vector2, b: Vector2, t: float, seed_val: float) -> void:
		var reach: float = minf(1.0, t * 4.8)
		var cur_b: Vector2 = a.lerp(b, reach)
		var alpha: float = clampf((1.0 - t) * 1.45, 0.0, 1.0)
		var delta_v: Vector2 = cur_b - a
		var dist: float = delta_v.length()
		if dist < 2.0:
			return
		var dir: Vector2 = delta_v / dist
		var perp: Vector2 = Vector2(-dir.y, dir.x)
		draw_line(a, cur_b, Color(0.18, 0.72, 1.0, alpha * 0.45), 16.0 * (1.0 - t * 0.35))
		draw_line(a, cur_b, Color(0.58, 0.95, 1.0, alpha * 0.92), 7.0 * (1.0 - t * 0.35))
		draw_line(a, cur_b, Color(0.96, 1.0, 1.0, alpha * 0.96), 2.6 * (1.0 - t * 0.35))
		var segs: int = clampi(int(dist / 20.0), 3, 14)
		var zig_pts: PackedVector2Array = PackedVector2Array()
		for i: int in range(segs + 1):
			var frac: float = float(i) / float(segs)
			var side: float = (1.0 if (i % 2 == 0) else -1.0) * 6.5 * sin(frac * PI)
			zig_pts.append(a.lerp(cur_b, frac) + perp * side)
		for i: int in range(zig_pts.size() - 1):
			draw_line(zig_pts[i], zig_pts[i + 1], Color(0.86, 0.99, 1.0, alpha * 0.82), 2.0)
		for k: int in range(6):
			var frac_s: float = fmod(float(k) / 6.0 + t * 0.7, 1.0)
			var off_s: float = sin(_time * 18.0 + seed_val + float(k) * 2.3) * 10.0
			var sp: Vector2 = a.lerp(cur_b, frac_s) + perp * off_s
			var sz_s: float = 4.6 * (1.0 - t * 0.45)
			var d_pts: PackedVector2Array = PackedVector2Array([
				sp + Vector2(0.0, -sz_s),
				sp + Vector2(sz_s * 0.8, 0.0),
				sp + Vector2(0.0, sz_s),
				sp + Vector2(-sz_s * 0.8, 0.0),
			])
			draw_colored_polygon(d_pts, Color(0.92, 0.99, 1.0, alpha))
		_draw_star(cur_b, 10.0 * (1.0 - t * 0.4), Color(0.76, 0.98, 1.0, alpha))

	func _draw_psychic_exchange(a: Vector2, b: Vector2, t: float, seed_val: float) -> void:
		var alpha: float = clampf((1.0 - t) * 1.45, 0.0, 1.0)
		var delta_v: Vector2 = b - a
		var dist: float = delta_v.length()
		if dist < 2.0:
			return
		var dir: Vector2 = delta_v / dist
		var perp: Vector2 = Vector2(-dir.y, dir.x)
		var segs: int = clampi(int(dist / 14.0), 6, 20)
		var pts_a: PackedVector2Array = PackedVector2Array()
		var pts_b: PackedVector2Array = PackedVector2Array()
		for i: int in range(segs + 1):
			var frac: float = float(i) / float(segs)
			var env: float = sin(frac * PI)
			var w: float = sin(frac * TAU * 1.5 - _time * 16.0 + seed_val) * 11.0 * env
			pts_a.append(a.lerp(b, frac) + perp * w)
			pts_b.append(a.lerp(b, frac) - perp * w)
		for i: int in range(segs):
			draw_line(pts_a[i], pts_a[i + 1], Color(1.0, 0.46, 0.80, alpha * 0.88), 4.6 * (1.0 - t * 0.35))
			draw_line(pts_b[i], pts_b[i + 1], Color(0.74, 0.44, 1.0, alpha * 0.88), 4.6 * (1.0 - t * 0.35))
			draw_line(pts_a[i], pts_a[i + 1], Color(1.0, 0.92, 0.98, alpha * 0.78), 1.8)
		for k: int in range(4):
			var frac_p: float = fmod(float(k) * 0.25 + t * 1.2, 1.0)
			_draw_star(a.lerp(b, frac_p) + perp * sin(frac_p * TAU) * 8.0, 5.0 * (1.0 - t * 0.4), Color(1.0, 0.82, 0.96, alpha))

	func _draw_shadow_streak(a: Vector2, b: Vector2, t: float, seed_val: float) -> void:
		var alpha: float = clampf((1.0 - t) * 1.45, 0.0, 1.0)
		var reach: float = minf(1.0, t * 4.0)
		var cur_b: Vector2 = a.lerp(b, reach)
		var delta_v: Vector2 = cur_b - a
		var dist: float = delta_v.length()
		if dist < 2.0:
			return
		var dir: Vector2 = delta_v / dist
		var perp: Vector2 = Vector2(-dir.y, dir.x)
		draw_line(a, cur_b, Color(0.16, 0.05, 0.32, alpha * 0.76), 18.0 * (1.0 - t * 0.4))
		draw_line(a, cur_b, Color(0.62, 0.34, 0.98, alpha * 0.92), 7.5 * (1.0 - t * 0.4))
		for k: int in range(5):
			var frac: float = float(k + 1) / 6.0
			var wob: float = sin(_time * 22.0 + seed_val + float(k) * 1.9) * 10.0
			var wp: Vector2 = a.lerp(cur_b, frac) + perp * wob
			var wsz: float = 5.4 * (1.0 - t * 0.5)
			draw_rect(Rect2(wp - Vector2(wsz * 0.5, wsz * 0.5), Vector2(wsz, wsz)), Color(0.74, 0.46, 1.0, alpha * 0.85), true)

	func _draw_vine_whip(a: Vector2, b: Vector2, t: float) -> void:
		var alpha: float = clampf((1.0 - maxf(0.0, t - 0.72) / 0.28), 0.0, 1.0)
		var reach: float = minf(1.0, t / 0.24)
		var cur_b: Vector2 = a.lerp(b, reach)
		var delta_v: Vector2 = cur_b - a
		var dist: float = delta_v.length()
		if dist < 2.0:
			return
		var dir: Vector2 = delta_v / dist
		var perp: Vector2 = Vector2(-dir.y, dir.x)
		var segs: int = clampi(int(dist / 16.0), 4, 14)
		var pts: PackedVector2Array = PackedVector2Array()
		for i: int in range(segs + 1):
			var frac: float = float(i) / float(segs)
			var whip: float = sin(frac * PI * 2.0 + _time * 18.0) * 6.5 * sin(frac * PI) * (1.0 - t * 0.5)
			pts.append(a.lerp(cur_b, frac) + perp * whip)
		for i: int in range(pts.size() - 1):
			draw_line(pts[i], pts[i + 1], Color(0.10, 0.34, 0.16, alpha * 0.95), 9.0)
			draw_line(pts[i], pts[i + 1], Color(0.28, 0.82, 0.38, alpha * 0.98), 5.2)
			draw_line(pts[i], pts[i + 1], Color(0.68, 0.98, 0.54, alpha * 0.90), 1.8)
			if i > 0 and i % 2 == 0:
				var side: float = 1.0 if ((i / 2) % 2 == 0) else -1.0
				var lp: Vector2 = pts[i]
				var leaf_tip: Vector2 = lp + (perp * side * 9.0) - dir * 4.0
				var leaf_pts: PackedVector2Array = PackedVector2Array([
					lp,
					lp + perp * side * 4.5 + dir * 3.0,
					leaf_tip,
					lp + perp * side * 3.5 - dir * 5.0,
				])
				draw_colored_polygon(leaf_pts, Color(0.36, 0.88, 0.44, alpha))
		# Latch clasp ring at crate end
		draw_arc(cur_b, 14.0, 0.0, TAU, 18, Color(0.36, 0.90, 0.46, alpha * 0.90), 3.0)

	func _draw_hint_overlay() -> void:
		var pulse: float = 0.5 + 0.5 * sin(_time * 7.0)
		var bounce: float = sin(_time * 7.0) * 6.0
		var half: float = _hint_tile_size * 0.5

		if _hint_mode == "switch":
			# Pulsing cyan/gold rotating target halo around player tile
			var rot: float = _time * 2.4
			var r_out: float = half * (0.78 + pulse * 0.10)
			var cyan_c: Color = Color(0.34, 0.94, 1.0, 0.72 + pulse * 0.24)
			var gold_c: Color = Color(1.0, 0.88, 0.26, 0.76 + pulse * 0.22)
			draw_arc(_hint_world, r_out, rot, rot + PI * 0.72, 20, cyan_c, 3.8)
			draw_arc(_hint_world, r_out, rot + PI, rot + PI * 1.72, 20, gold_c, 3.8)
			draw_arc(_hint_world, half * 0.58, -rot * 1.2, -rot * 1.2 + TAU, 24, Color(_hint_color.r, _hint_color.g, _hint_color.b, 0.36 + pulse * 0.28), 2.2)

			# Crisp pill badge above player signaling Pokemon switch
			var badge_c: Vector2 = _hint_world + Vector2(0.0, -half - 16.0 - bounce * 0.45)
			_draw_hint_pill(badge_c, "TAB", _hint_color, Color(1.0, 0.92, 0.36, 1.0))
			return

		# Move or Skill directional arrow
		var is_skill: bool = (_hint_mode == "skill")
		var main_col: Color = _hint_color if is_skill else Color(1.0, 0.90, 0.24, 0.98)
		var box_col: Color = Color(main_col.r, main_col.g, main_col.b, 0.38 + pulse * 0.38)
		var box: Rect2 = Rect2(_hint_world - Vector2(half - 4.0, half - 4.0), Vector2(_hint_tile_size - 8.0, _hint_tile_size - 8.0))
		draw_rect(box, box_col, false, 3.2 if is_skill else 3.0)

		var tip: Vector2 = _hint_world + _hint_dir * (half + 14.0 + bounce)
		var base: Vector2 = _hint_world + _hint_dir * (half - 2.0 + bounce)
		var perp: Vector2 = Vector2(-_hint_dir.y, _hint_dir.x)

		var outline_pts: PackedVector2Array = PackedVector2Array([
			tip + _hint_dir * 3.0,
			base + perp * 16.0 - _hint_dir * 2.0,
			base + perp * 7.0 - _hint_dir * 2.0,
			base + perp * 7.0 - _hint_dir * 12.0,
			base - perp * 7.0 - _hint_dir * 12.0,
			base - perp * 7.0 - _hint_dir * 2.0,
			base - perp * 16.0 - _hint_dir * 2.0,
		])
		draw_colored_polygon(outline_pts, Color(0.10, 0.08, 0.12, 0.94))

		var fill_pts: PackedVector2Array = PackedVector2Array([
			tip,
			base + perp * 12.5,
			base + perp * 4.5,
			base + perp * 4.5 - _hint_dir * 9.5,
			base - perp * 4.5 - _hint_dir * 9.5,
			base - perp * 4.5,
			base - perp * 12.5,
		])
		draw_colored_polygon(fill_pts, main_col)

		if is_skill:
			# Pulsing star crest at arrow tip + "SPACE" badge above player
			_draw_star(tip + _hint_dir * 6.0, 6.5 + pulse * 2.2, main_col.lightened(0.45))
			var badge_pos: Vector2 = _hint_world + Vector2(0.0, -half - 16.0 - bounce * 0.4)
			_draw_hint_pill(badge_pos, "SPACE", main_col, main_col.lightened(0.50))

	func _draw_facing_indicator() -> void:
		var pulse: float = 0.5 + 0.5 * sin(_time * 5.2)
		var half: float = _facing_tile_size * 0.5
		var bob: float = sin(_time * 5.2) * 2.2
		var perp: Vector2 = Vector2(-_facing_dir.y, _facing_dir.x)
		var tip: Vector2 = _facing_world + _facing_dir * (half + 6.5 + bob)
		var base: Vector2 = _facing_world + _facing_dir * (half - 1.5 + bob)
		var col: Color = _facing_color
		var alpha: float = 0.68 + pulse * 0.24

		var outline: PackedVector2Array = PackedVector2Array([
			tip + _facing_dir * 2.0,
			base + perp * 8.5 - _facing_dir * 1.5,
			base - perp * 8.5 - _facing_dir * 1.5,
		])
		draw_colored_polygon(outline, Color(0.06, 0.08, 0.14, alpha * 0.88))

		var tri: PackedVector2Array = PackedVector2Array([
			tip,
			base + perp * 6.0,
			base - perp * 6.0,
		])
		draw_colored_polygon(tri, Color(col.r, col.g, col.b, alpha))
		draw_circle(tip - _facing_dir * 3.8, 2.0, Color(1.0, 1.0, 1.0, alpha * 0.85))

	func _draw_hint_pill(center: Vector2, label: String, border_col: Color, star_col: Color) -> void:
		var w: float = 70.0 if label.length() > 3 else 54.0
		var h: float = 22.0
		var rect: Rect2 = Rect2(center - Vector2(w * 0.5, h * 0.5), Vector2(w, h))
		draw_rect(Rect2(rect.position + Vector2(0.0, 2.0), rect.size).grow(1.0), Color(0.08, 0.14, 0.26, 0.22), true)
		draw_rect(rect, Color(1.0, 1.0, 1.0, 0.97), true)
		draw_rect(rect, border_col, false, 2.2)
		_draw_star(Vector2(rect.position.x + 10.0, center.y), 4.8, star_col)
		var font: Font = ThemeDB.fallback_font
		if font != null:
			draw_string(
				font,
				Vector2(rect.position.x + 14.0, center.y + 4.5),
				label,
				HORIZONTAL_ALIGNMENT_CENTER,
				w - 16.0,
				12,
				Color(0.11, 0.15, 0.23, 1.0)
			)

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
