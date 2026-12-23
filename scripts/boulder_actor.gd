class_name BoulderActor
extends Node2D

## Visual V2.0 Crate / Strength Boulder actor with ground shadow, 4 material types
## (wood / metal / ice / prism), ignited wood torch flames, squash-and-stretch push
## feedback, golden goal-lock burst, psychic warp flash, wind-shield & prism refraction
## flashes, and smooth 0.24s consumption animations.

const SHADOW_TEX_PATH: String = "assets/tiles/shadow_small.png"
const BASE_TILE_PX: float = 32.0
const VALID_KINDS: Array[String] = ["wood", "metal", "ice", "prism"]

var crate_uid: int = 0:
	set(value):
		crate_uid = value
		if boulder_id != value:
			boulder_id = value

var boulder_id: int = 0:
	set(value):
		boulder_id = value
		if crate_uid != value:
			crate_uid = value

var crate_kind: String = "wood"
var ignited: bool = false
var biome: String = "viridian_forest"
var tile_size: float = 64.0
var is_on_goal: bool = false

var _nodes_ready: bool = false
var _base_scale: float = 2.0
var _normal_tex: Texture2D = null
var _goal_tex: Texture2D = null
var _ignited_tex: Texture2D = null

var _shadow_sprite: Sprite2D = null
var _visual_root: Node2D = null
var _boulder_sprite: Sprite2D = null
var _fx_overlay: _BoulderFxOverlay = null
var _squash_tween: Tween = null
var _flash_tween: Tween = null
var _consume_tween: Tween = null


func _ready() -> void:
	_ensure_nodes()


func _ensure_nodes() -> void:
	if _nodes_ready:
		return
	_nodes_ready = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	_shadow_sprite = Sprite2D.new()
	_shadow_sprite.name = "ShadowSprite"
	_shadow_sprite.centered = true
	_shadow_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_shadow_sprite.z_index = -1
	_shadow_sprite.modulate = Color(0.05, 0.06, 0.12, 0.52)
	var shadow_tex: Texture2D = PokemonActor.load_tex(SHADOW_TEX_PATH)
	if shadow_tex != null:
		_shadow_sprite.texture = shadow_tex
	add_child(_shadow_sprite)

	_visual_root = Node2D.new()
	_visual_root.name = "VisualRoot"
	_visual_root.z_index = 0
	add_child(_visual_root)

	_boulder_sprite = Sprite2D.new()
	_boulder_sprite.name = "BoulderSprite"
	_boulder_sprite.centered = true
	_boulder_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_visual_root.add_child(_boulder_sprite)

	_fx_overlay = _BoulderFxOverlay.new()
	_fx_overlay.name = "FxOverlay"
	_fx_overlay.z_index = 2
	_fx_overlay.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_fx_overlay)


func setup(p_boulder_id: int, p_biome: String, p_tile_size: float = 64.0) -> void:
	setup_crate(p_boulder_id, "wood", p_biome, false, p_tile_size)


func setup_crate(p_uid: int, p_kind: String, p_biome: String, p_ignited: bool = false, p_tile_size: float = 64.0) -> void:
	_ensure_nodes()
	if _consume_tween != null and _consume_tween.is_valid():
		_consume_tween.kill()
		_consume_tween = null

	crate_uid = p_uid
	var norm_kind: String = p_kind.strip_edges().to_lower()
	crate_kind = norm_kind if norm_kind in VALID_KINDS else "wood"
	biome = p_biome if not p_biome.is_empty() else "viridian_forest"
	tile_size = maxf(16.0, p_tile_size)
	_base_scale = tile_size / BASE_TILE_PX

	_load_material_textures()

	_boulder_sprite.scale = Vector2(_base_scale, _base_scale)
	_boulder_sprite.position = Vector2(0.0, -2.0 * (_base_scale * 0.5))

	# Scale shadow cleanly under the 32x32 boulder footprint
	var shadow_scale: float = _base_scale * 0.72
	_shadow_sprite.scale = Vector2(shadow_scale, shadow_scale * 0.78)
	_shadow_sprite.position = Vector2(0.0, tile_size * 0.28)

	_fx_overlay.set_tile_size(tile_size)
	_fx_overlay.set_crate_kind(crate_kind)

	ignited = p_ignited if crate_kind == "wood" else false
	_fx_overlay.set_ignited(ignited)
	set_on_goal(is_on_goal, false)


func _load_material_textures() -> void:
	var normal_path: String = ""
	var goal_path: String = ""
	_ignited_tex = null

	match crate_kind:
		"wood":
			normal_path = "assets/tiles/wood_crate.png"
			goal_path = "assets/tiles/wood_crate_goal.png"
			_ignited_tex = PokemonActor.load_tex("assets/tiles/wood_crate_ignited.png")
		"metal":
			normal_path = "assets/tiles/heavy_boulder.png"
			goal_path = "assets/tiles/heavy_boulder_goal.png"
		"ice":
			normal_path = "assets/tiles/frozen_boulder.png"
			goal_path = "assets/tiles/frozen_boulder_goal.png"
		"prism":
			normal_path = "assets/tiles/prism_crate.png"
			goal_path = "assets/tiles/prism_crate_goal.png"

	_normal_tex = PokemonActor.load_tex(normal_path) if not normal_path.is_empty() else null
	if _normal_tex == null:
		_normal_tex = PokemonActor.load_tex("assets/tiles/%s_boulder.png" % biome)
	if _normal_tex == null:
		_normal_tex = PokemonActor.load_tex("assets/tiles/viridian_forest_boulder.png")

	_goal_tex = PokemonActor.load_tex(goal_path) if not goal_path.is_empty() else null
	if _goal_tex == null:
		_goal_tex = PokemonActor.load_tex("assets/tiles/%s_boulder_goal.png" % biome)
	if _goal_tex == null:
		_goal_tex = PokemonActor.load_tex("assets/tiles/viridian_forest_boulder_goal.png")
	if _goal_tex == null:
		_goal_tex = _normal_tex

	if _ignited_tex == null and crate_kind == "wood":
		_ignited_tex = _normal_tex


func _refresh_sprite_texture() -> void:
	if _boulder_sprite == null:
		return
	if crate_kind == "wood" and ignited and _ignited_tex != null:
		_boulder_sprite.texture = _ignited_tex
	elif is_on_goal and _goal_tex != null:
		_boulder_sprite.texture = _goal_tex
	else:
		_boulder_sprite.texture = _normal_tex


func set_on_goal(on_goal: bool, animate: bool = true) -> void:
	_ensure_nodes()
	var was_on_goal: bool = is_on_goal
	is_on_goal = on_goal

	_refresh_sprite_texture()
	_fx_overlay.set_goal_glow(is_on_goal)

	if is_on_goal and animate and not was_on_goal:
		_fx_overlay.trigger_goal_burst()
		_play_goal_pop()


func set_ignited(p_ignited: bool, animate: bool = true) -> void:
	_ensure_nodes()
	var was_ignited: bool = ignited
	ignited = p_ignited
	_refresh_sprite_texture()
	_fx_overlay.set_ignited(ignited)

	if animate and ignited != was_ignited:
		if ignited:
			_fx_overlay.trigger_ignite_burst()
			if is_inside_tree():
				if _flash_tween != null and _flash_tween.is_valid():
					_flash_tween.kill()
				_boulder_sprite.modulate = Color(1.45, 0.92, 0.55, 1.0)
				_flash_tween = create_tween()
				_flash_tween.tween_property(_boulder_sprite, "modulate", Color.WHITE, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		else:
			_fx_overlay.trigger_extinguish_burst()
			if is_inside_tree():
				if _flash_tween != null and _flash_tween.is_valid():
					_flash_tween.kill()
				_boulder_sprite.modulate = Color(0.75, 0.92, 1.15, 1.0)
				_flash_tween = create_tween()
				_flash_tween.tween_property(_boulder_sprite, "modulate", Color.WHITE, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func play_push_squash(dir_vec: Vector2i) -> void:
	_ensure_nodes()
	if not is_inside_tree():
		return
	if _squash_tween != null and _squash_tween.is_valid():
		_squash_tween.kill()

	var horizontal: bool = absi(dir_vec.x) >= absi(dir_vec.y)
	var squashed: Vector2 = Vector2(0.86, 1.14) if horizontal else Vector2(1.14, 0.86)
	var rebound: Vector2 = Vector2(1.06, 0.95) if horizontal else Vector2(0.95, 1.06)

	_visual_root.scale = squashed
	_squash_tween = create_tween()
	_squash_tween.tween_property(_visual_root, "scale", rebound, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_squash_tween.tween_property(_visual_root, "scale", Vector2.ONE, 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func play_warp_flash() -> void:
	_ensure_nodes()
	_fx_overlay.trigger_warp_burst()
	if not is_inside_tree():
		return
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()

	_boulder_sprite.modulate = Color(1.35, 0.78, 1.65, 1.0)
	_visual_root.scale = Vector2(1.18, 0.86)
	_flash_tween = create_tween().set_parallel(true)
	_flash_tween.tween_property(_boulder_sprite, "modulate", Color.WHITE, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_flash_tween.tween_property(_visual_root, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func play_wind_shield_flash(wind_dir: Vector2i = Vector2i.ZERO) -> void:
	_ensure_nodes()
	var dir_v: Vector2 = Vector2(wind_dir)
	if dir_v.length_squared() > 0.01:
		dir_v = dir_v.normalized()
	_fx_overlay.trigger_wind_shield_burst(dir_v)
	if not is_inside_tree():
		return
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()

	_boulder_sprite.modulate = Color(1.15, 1.32, 1.45, 1.0)
	_visual_root.scale = Vector2(1.06, 0.94)
	_flash_tween = create_tween().set_parallel(true)
	_flash_tween.tween_property(_boulder_sprite, "modulate", Color.WHITE, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_flash_tween.tween_property(_visual_root, "scale", Vector2.ONE, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func play_prism_flash(beam_color: Color = Color(1.0, 0.95, 0.45, 1.0)) -> void:
	_ensure_nodes()
	_fx_overlay.trigger_prism_burst(beam_color)
	if not is_inside_tree():
		return
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()

	var boost: Color = beam_color.lightened(0.35)
	_boulder_sprite.modulate = Color(1.0 + boost.r * 0.55, 1.0 + boost.g * 0.55, 1.0 + boost.b * 0.55, 1.0)
	_visual_root.scale = Vector2(1.16, 1.16)
	_flash_tween = create_tween().set_parallel(true)
	_flash_tween.tween_property(_boulder_sprite, "modulate", Color.WHITE, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_flash_tween.tween_property(_visual_root, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func play_consume_fx(reason: String, on_done: Callable = Callable()) -> void:
	_ensure_nodes()
	if _squash_tween != null and _squash_tween.is_valid():
		_squash_tween.kill()
	_squash_tween = null
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_tween = null
	if _consume_tween != null and _consume_tween.is_valid():
		_consume_tween.kill()
	_consume_tween = null

	var key: String = reason.strip_edges().to_lower()
	_fx_overlay.trigger_consume_burst(key)

	if not is_inside_tree():
		visible = false
		if on_done.is_valid():
			on_done.call()
		return

	var dur: float = 0.24
	var s: float = tile_size / 64.0
	_consume_tween = create_tween().set_parallel(true)

	if key == "wood_bridge":
		# Splashes into water and settles flat into a plank bridge
		_consume_tween.tween_property(_visual_root, "position", Vector2(0.0, 6.0 * s), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_consume_tween.tween_property(_visual_root, "scale", Vector2(1.18, 0.42), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_consume_tween.tween_property(_visual_root, "rotation", 0.06, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_consume_tween.tween_property(_boulder_sprite, "modulate", Color(0.76, 0.92, 1.0, 0.0), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_consume_tween.tween_property(_shadow_sprite, "modulate:a", 0.0, dur * 0.7)
	elif key == "ice_bridge":
		# Frost-expands outward into a solid frozen bridge
		_consume_tween.tween_property(_visual_root, "scale", Vector2(1.34, 0.56), dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_consume_tween.tween_property(_visual_root, "position", Vector2(0.0, 4.0 * s), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_consume_tween.tween_property(_boulder_sprite, "modulate", Color(0.82, 0.98, 1.0, 0.0), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_consume_tween.tween_property(_shadow_sprite, "modulate:a", 0.0, dur * 0.7)
	elif key == "ice_cools_lava":
		# Thermal steam burst evaporating upward as lava cools to stone
		_consume_tween.tween_property(_visual_root, "position", Vector2(0.0, -5.0 * s), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_consume_tween.tween_property(_visual_root, "scale", Vector2(1.26, 1.22), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_consume_tween.tween_property(_boulder_sprite, "modulate", Color(1.35, 1.35, 1.40, 0.0), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_consume_tween.tween_property(_shadow_sprite, "modulate:a", 0.0, dur * 0.65)
	elif key == "ice_melts_to_water":
		# Melts smoothly downward into a conductive water puddle
		_consume_tween.tween_property(_visual_root, "position", Vector2(0.0, 12.0 * s), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_consume_tween.tween_property(_visual_root, "scale", Vector2(1.40, 0.16), dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		_consume_tween.tween_property(_boulder_sprite, "modulate", Color(0.55, 0.88, 1.0, 0.0), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_consume_tween.tween_property(_shadow_sprite, "modulate:a", 0.0, dur * 0.7)
	else:
		_consume_tween.tween_property(_visual_root, "scale", Vector2(0.45, 0.45), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_consume_tween.tween_property(_boulder_sprite, "modulate:a", 0.0, dur)
		_consume_tween.tween_property(_shadow_sprite, "modulate:a", 0.0, dur * 0.7)

	_consume_tween.chain().tween_callback(func() -> void:
		visible = false
		if on_done.is_valid():
			on_done.call()
	)


func reset_visual_fx() -> void:
	_ensure_nodes()
	if _squash_tween != null and _squash_tween.is_valid():
		_squash_tween.kill()
	_squash_tween = null
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_tween = null
	if _consume_tween != null and _consume_tween.is_valid():
		_consume_tween.kill()
	_consume_tween = null

	visible = true
	scale = Vector2.ONE
	rotation = 0.0
	modulate = Color.WHITE

	_visual_root.scale = Vector2.ONE
	_visual_root.position = Vector2.ZERO
	_visual_root.rotation = 0.0
	_visual_root.modulate = Color.WHITE

	_boulder_sprite.modulate = Color.WHITE
	_boulder_sprite.rotation = 0.0
	_shadow_sprite.modulate = Color(0.05, 0.06, 0.12, 0.52)
	if _fx_overlay != null:
		_fx_overlay.clear_bursts()


func _play_goal_pop() -> void:
	if not is_inside_tree():
		return
	if _squash_tween != null and _squash_tween.is_valid():
		_squash_tween.kill()
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()

	_visual_root.scale = Vector2(0.84, 1.20)
	_boulder_sprite.modulate = Color(1.35, 1.25, 0.82, 1.0)

	_squash_tween = create_tween()
	_squash_tween.tween_property(_visual_root, "scale", Vector2(1.16, 0.90), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_squash_tween.tween_property(_visual_root, "scale", Vector2(0.97, 1.03), 0.08).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_squash_tween.tween_property(_visual_root, "scale", Vector2.ONE, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	_flash_tween = create_tween()
	_flash_tween.tween_property(_boulder_sprite, "modulate", Color.WHITE, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


# =============================================================================
# INNER CLASS: MATERIAL AURAS, IGNITED FLAMES, GOAL/WARP/SHIELD/PRISM/CONSUME FX
# =============================================================================

class _BoulderFxOverlay extends Node2D:
	var _tile_size: float = 64.0
	var _crate_kind: String = "wood"
	var _goal_glow: bool = false
	var _ignited: bool = false
	var _time: float = 0.0
	var _bursts: Array[Dictionary] = []

	func set_tile_size(ts: float) -> void:
		_tile_size = ts
		queue_redraw()

	func set_crate_kind(kind: String) -> void:
		if _crate_kind != kind:
			_crate_kind = kind
			queue_redraw()

	func set_goal_glow(active: bool) -> void:
		if _goal_glow != active:
			_goal_glow = active
			queue_redraw()

	func set_ignited(active: bool) -> void:
		if _ignited != active:
			_ignited = active
			queue_redraw()

	func trigger_goal_burst() -> void:
		_bursts.append({
			"kind": "goal",
			"age": 0.0,
			"life": 0.48,
		})
		queue_redraw()

	func trigger_warp_burst() -> void:
		_bursts.append({
			"kind": "warp",
			"age": 0.0,
			"life": 0.42,
		})
		queue_redraw()

	func trigger_ignite_burst() -> void:
		_bursts.append({
			"kind": "ignite",
			"age": 0.0,
			"life": 0.40,
		})
		queue_redraw()

	func trigger_extinguish_burst() -> void:
		_bursts.append({
			"kind": "extinguish",
			"age": 0.0,
			"life": 0.34,
		})
		queue_redraw()

	func trigger_wind_shield_burst(wind_dir: Vector2) -> void:
		_bursts.append({
			"kind": "wind_shield",
			"dir": wind_dir,
			"age": 0.0,
			"life": 0.36,
		})
		queue_redraw()

	func trigger_prism_burst(beam_color: Color) -> void:
		_bursts.append({
			"kind": "prism",
			"color": beam_color,
			"age": 0.0,
			"life": 0.40,
		})
		queue_redraw()

	func trigger_consume_burst(reason: String) -> void:
		_bursts.append({
			"kind": "consume",
			"reason": reason,
			"age": 0.0,
			"life": 0.28,
		})
		queue_redraw()

	func clear_bursts() -> void:
		if not _bursts.is_empty():
			_bursts.clear()
			queue_redraw()

	func _process(delta: float) -> void:
		_time += delta
		var has_ambient: bool = _goal_glow or _ignited or _crate_kind == "metal" or _crate_kind == "ice" or _crate_kind == "prism"
		var dirty: bool = has_ambient
		if not _bursts.is_empty():
			var i: int = _bursts.size() - 1
			while i >= 0:
				var b: Dictionary = _bursts[i]
				b["age"] = float(b["age"]) + delta
				if float(b["age"]) >= float(b["life"]):
					_bursts.remove_at(i)
				i -= 1
			dirty = true
		if dirty and is_visible_in_tree():
			queue_redraw()

	func _draw() -> void:
		var s: float = _tile_size / 64.0

		# 1. Subtle material-specific ambient cues
		if _crate_kind == "metal":
			_draw_metal_glint(s)
		elif _crate_kind == "ice":
			_draw_ice_shimmer(s)
		elif _crate_kind == "prism":
			_draw_prism_shimmer(s)

		# 2. Soft breathing golden aura while locked onto a goal pad.
		if _goal_glow:
			var pulse: float = 0.5 + 0.5 * sin(_time * 4.2)
			var ring_col: Color = Color(1.0, 0.87, 0.28, 0.24 + pulse * 0.22)
			draw_arc(Vector2.ZERO, (24.0 + pulse * 3.0) * s, 0.0, TAU, 28, ring_col, 2.4 * s)
			# Twinkling corner star
			var star_phase: float = fmod(_time * 1.4, 1.0)
			var star_alpha: float = sin(star_phase * PI) * 0.85
			var corner: Vector2 = Vector2(16.0 * s, -15.0 * s)
			_draw_star(corner, (4.5 + pulse * 1.6) * s, Color(1.0, 0.96, 0.62, star_alpha))

		# 3. Continuous burning flame aura when ignited (always visible even on goal!)
		if _ignited:
			_draw_ignited_flames(s)

		# 4. Transient bursts
		for b in _bursts:
			var t: float = clampf(float(b["age"]) / maxf(0.01, float(b["life"])), 0.0, 1.0)
			var ease_out: float = 1.0 - pow(1.0 - t, 3.0)
			var kind: String = str(b["kind"])
			if kind == "goal":
				var rad: float = (14.0 + ease_out * 32.0) * s
				var col: Color = Color(1.0, 0.88, 0.26, (1.0 - t) * 0.95)
				draw_arc(Vector2.ZERO, rad, 0.0, TAU, 32, col, (4.2 - t * 2.8) * s)
				var inner_rad: float = (8.0 + ease_out * 22.0) * s
				draw_arc(Vector2.ZERO, inner_rad, 0.0, TAU, 24, Color(1.0, 0.98, 0.78, (1.0 - t) * 0.8), 2.0 * s)
				# 8 radiating golden pixel sparkles
				for k in range(8):
					var ang: float = float(k) * (TAU / 8.0) + t * 0.45
					var dist: float = (12.0 + ease_out * 30.0) * s
					var p: Vector2 = Vector2.from_angle(ang) * dist
					var sz: float = (5.5 * (1.0 - t * 0.65)) * s
					_draw_star(p, sz, Color(1.0, 0.92, 0.36, (1.0 - t) * 0.95))
			elif kind == "warp":
				var rad1: float = (10.0 + ease_out * 30.0) * s
				var rad2: float = (28.0 - ease_out * 18.0) * s
				draw_arc(Vector2.ZERO, rad1, _time * 8.0, _time * 8.0 + TAU * 0.8, 24, Color(0.76, 0.38, 1.0, (1.0 - t) * 0.95), 3.4 * s)
				draw_arc(Vector2.ZERO, maxf(3.0, rad2), -_time * 8.0, -_time * 8.0 + TAU * 0.8, 20, Color(0.42, 0.94, 1.0, (1.0 - t) * 0.85), 2.5 * s)
			elif kind == "ignite":
				var rad_ig: float = (10.0 + ease_out * 28.0) * s
				draw_arc(Vector2.ZERO, rad_ig, 0.0, TAU, 24, Color(1.0, 0.48, 0.14, (1.0 - t) * 0.92), (3.8 - t * 2.4) * s)
				for k in range(6):
					var ang: float = float(k) * (TAU / 6.0) + t * 0.7
					var p: Vector2 = Vector2.from_angle(ang) * ((10.0 + ease_out * 22.0) * s) + Vector2(0.0, -t * 10.0 * s)
					var sz: float = (4.2 * (1.0 - t * 0.5)) * s
					draw_rect(Rect2(p - Vector2(sz * 0.5, sz * 0.5), Vector2(sz, sz)), Color(1.0, 0.82, 0.25, (1.0 - t) * 0.92), true)
			elif kind == "extinguish":
				for k in range(5):
					var ang: float = float(k) * (TAU / 5.0) - PI * 0.5
					var p: Vector2 = Vector2(cos(ang) * (8.0 + ease_out * 14.0) * s, (-6.0 - ease_out * 18.0 + sin(ang) * 5.0) * s)
					draw_circle(p, (5.0 + ease_out * 4.0) * s, Color(0.84, 0.90, 0.96, (1.0 - t) * 0.55))
			elif kind == "wind_shield":
				_draw_wind_shield_burst(s, t, ease_out, b.get("dir", Vector2.ZERO) as Vector2)
			elif kind == "prism":
				_draw_prism_burst(s, t, ease_out, b.get("color", Color(1.0, 0.95, 0.45, 1.0)) as Color)
			elif kind == "consume":
				_draw_consume_burst(s, t, ease_out, str(b.get("reason", "")))

	func _draw_ignited_flames(s: float) -> void:
		var flicker: float = 0.5 + 0.5 * sin(_time * 16.0)
		var flicker2: float = 0.5 + 0.5 * cos(_time * 11.5)
		# Warm orange glow behind/around crate
		draw_circle(Vector2(0.0, -4.0 * s), (22.0 + flicker * 3.5) * s, Color(1.0, 0.42, 0.08, 0.16 + flicker * 0.08))
		draw_arc(Vector2(0.0, -2.0 * s), (21.0 + flicker2 * 2.5) * s, 0.0, TAU, 24, Color(1.0, 0.56, 0.14, 0.34 + flicker * 0.18), 2.0 * s)

		# 3 dancing layered flame tongues crowning the crate
		var bases: Array[Vector2] = [
			Vector2(-10.0 * s, -12.0 * s),
			Vector2(0.0, -15.0 * s),
			Vector2(10.0 * s, -12.0 * s),
		]
		var heights: Array[float] = [14.0, 19.0, 13.5]
		for idx in range(3):
			var base: Vector2 = bases[idx]
			var phase: float = _time * (13.0 + float(idx) * 2.7) + float(idx) * 1.9
			var sway: float = sin(phase) * 3.4 * s
			var h: float = (heights[idx] + sin(phase * 1.3) * 3.2) * s
			var w: float = (5.8 if idx == 1 else 4.6) * s
			# Outer fiery red-orange tongue
			var outer_pts: PackedVector2Array = PackedVector2Array([
				base + Vector2(-w, 4.0 * s),
				base + Vector2(-w * 0.6, -h * 0.45),
				base + Vector2(sway, -h),
				base + Vector2(w * 0.65, -h * 0.42),
				base + Vector2(w, 4.0 * s),
			])
			draw_colored_polygon(outer_pts, Color(0.98, 0.34, 0.08, 0.88))
			# Middle bright orange-gold tongue
			var mid_pts: PackedVector2Array = PackedVector2Array([
				base + Vector2(-w * 0.62, 3.0 * s),
				base + Vector2(sway * 0.75, -h * 0.72),
				base + Vector2(w * 0.62, 3.0 * s),
			])
			draw_colored_polygon(mid_pts, Color(1.0, 0.66, 0.12, 0.92))
			# Hot yellow-white core
			var core_pts: PackedVector2Array = PackedVector2Array([
				base + Vector2(-w * 0.32, 2.0 * s),
				base + Vector2(sway * 0.4, -h * 0.40),
				base + Vector2(w * 0.32, 2.0 * s),
			])
			draw_colored_polygon(core_pts, Color(1.0, 0.95, 0.56, 0.95))

		# 5 rising glowing ember sparks
		for k in range(5):
			var e_phase: float = fmod(_time * (1.25 + float(k) * 0.14) + float(k) * 0.21, 1.0)
			var ex: float = (float(k - 2) * 7.0 + sin(_time * 6.0 + float(k) * 2.3) * 4.5) * s
			var ey: float = (-10.0 - e_phase * 26.0) * s
			var esz: float = (3.4 - e_phase * 1.8) * s
			var ecol: Color = Color(1.0, 0.88, 0.32, (1.0 - e_phase) * 0.95) if (k % 2 == 0) else Color(1.0, 0.52, 0.14, (1.0 - e_phase) * 0.90)
			draw_rect(Rect2(Vector2(ex - esz * 0.5, ey - esz * 0.5), Vector2(esz, esz)), ecol, true)

	func _draw_metal_glint(s: float) -> void:
		var cycle: float = fmod(_time * 0.46, 1.0)
		if cycle < 0.28:
			var t: float = cycle / 0.28
			var alpha: float = sin(t * PI) * 0.55
			var sweep: float = lerpf(-14.0, 14.0, t) * s
			var p0: Vector2 = Vector2(sweep - 5.0 * s, -15.0 * s)
			var p1: Vector2 = Vector2(sweep + 7.0 * s, -3.0 * s)
			draw_line(p0, p1, Color(0.86, 0.95, 1.0, alpha), 2.4 * s)
			if t > 0.35 and t < 0.75:
				var st: float = sin(((t - 0.35) / 0.40) * PI)
				_draw_star(Vector2(10.0 * s, -11.0 * s), (3.8 * st) * s, Color(0.92, 0.97, 1.0, st * 0.78))

	func _draw_ice_shimmer(s: float) -> void:
		var pulse: float = 0.5 + 0.5 * sin(_time * 3.0)
		# Cool crystalline frost edge glow
		draw_arc(Vector2(0.0, -1.0 * s), 20.5 * s, 0.0, TAU, 20, Color(0.68, 0.94, 1.0, 0.12 + pulse * 0.10), 1.6 * s)
		# Two alternating frost crystal glints on opposite corners
		var spots: Array[Vector2] = [Vector2(-12.0 * s, -12.0 * s), Vector2(12.0 * s, 8.0 * s)]
		for idx in range(2):
			var phase: float = fmod(_time * 0.75 + float(idx) * 0.5, 1.0)
			if phase < 0.55:
				var a: float = sin((phase / 0.55) * PI) * 0.78
				_draw_star(spots[idx], (3.4 + a * 1.6) * s, Color(0.84, 0.98, 1.0, a))

	func _draw_prism_shimmer(s: float) -> void:
		var rot: float = _time * 1.15
		var rad: float = 21.0 * s
		var hue: float = fmod(_time * 0.28, 1.0)
		var c1: Color = Color.from_hsv(hue, 0.58, 1.0, 0.42)
		var c2: Color = Color.from_hsv(fmod(hue + 0.33, 1.0), 0.58, 1.0, 0.42)
		# Slowly rotating iridescent diamond shimmer frame
		var pts: PackedVector2Array = PackedVector2Array()
		for k in range(4):
			var ang: float = rot + float(k) * (PI * 0.5)
			pts.append(Vector2.from_angle(ang) * rad)
		for k in range(4):
			var seg_col: Color = c1 if (k % 2 == 0) else c2
			draw_line(pts[k], pts[(k + 1) % 4], seg_col, 1.6 * s)
		# Two orbiting prismatic sparkles
		for j in range(2):
			var ang2: float = rot + float(j) * PI
			var sp: Vector2 = Vector2.from_angle(ang2) * (17.5 * s)
			var scol: Color = Color.from_hsv(fmod(hue + float(j) * 0.45, 1.0), 0.48, 1.0, 0.75)
			_draw_star(sp, 3.6 * s, scol)

	func _draw_wind_shield_burst(s: float, t: float, ease_out: float, wind_dir: Vector2) -> void:
		var base_ang: float = (-wind_dir).angle() if wind_dir.length_squared() > 0.01 else -PI * 0.5
		var span: float = PI * 0.92 if wind_dir.length_squared() > 0.01 else TAU
		var rad: float = (18.0 + ease_out * 16.0) * s
		var alpha: float = (1.0 - t) * 0.95
		var silver_cyan: Color = Color(0.76, 0.95, 1.0, alpha)
		var bright_rim: Color = Color(0.95, 0.99, 1.0, alpha * 0.9)
		if span >= TAU - 0.01:
			draw_arc(Vector2.ZERO, rad, 0.0, TAU, 28, silver_cyan, (4.2 - t * 2.4) * s)
			draw_arc(Vector2.ZERO, rad * 0.84, 0.0, TAU, 24, bright_rim, (2.2 - t * 1.2) * s)
		else:
			draw_arc(Vector2.ZERO, rad, base_ang - span * 0.5, base_ang + span * 0.5, 20, silver_cyan, (4.4 - t * 2.5) * s)
			draw_arc(Vector2.ZERO, rad * 0.84, base_ang - span * 0.42, base_ang + span * 0.42, 16, bright_rim, (2.4 - t * 1.4) * s)
		# Deflected silver-cyan wind sparks
		for k in range(4):
			var ang: float = base_ang + (float(k) - 1.5) * 0.52
			var p0: Vector2 = Vector2.from_angle(ang) * (rad * 0.95)
			var p1: Vector2 = Vector2.from_angle(ang) * (rad * 1.28)
			draw_line(p0, p1, bright_rim, 2.0 * s)

	func _draw_prism_burst(s: float, t: float, ease_out: float, beam_color: Color) -> void:
		var alpha: float = (1.0 - t) * 0.96
		var light: Color = beam_color.lightened(0.50)
		# Central expanding iridescent diamond flash
		var d_rad: float = (10.0 + ease_out * 24.0) * s
		var d_pts: PackedVector2Array = PackedVector2Array([
			Vector2(0.0, -d_rad),
			Vector2(d_rad, 0.0),
			Vector2(0.0, d_rad),
			Vector2(-d_rad, 0.0),
		])
		draw_colored_polygon(d_pts, Color(light.r, light.g, light.b, (1.0 - t) * 0.34))
		for k in range(4):
			var c_edge: Color = Color.from_hsv(fmod(_time * 1.5 + float(k) * 0.25, 1.0), 0.65, 1.0, alpha)
			draw_line(d_pts[k], d_pts[(k + 1) % 4], c_edge, (3.2 - t * 1.8) * s)
		# 4-way cardinal prismatic starburst rays
		var dirs: Array[Vector2] = [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]
		for k in range(4):
			var d: Vector2 = dirs[k]
			var ray_len: float = (14.0 + ease_out * 36.0) * s
			var ray_col: Color = Color(beam_color.r, beam_color.g, beam_color.b, alpha)
			var core_col: Color = Color(1.0, 1.0, 1.0, alpha * 0.92)
			draw_line(d * (4.0 * s), d * ray_len, ray_col, (5.2 - t * 3.4) * s)
			draw_line(d * (4.0 * s), d * (ray_len * 0.92), core_col, (2.2 - t * 1.4) * s)
			_draw_star(d * ray_len, (5.5 * (1.0 - t * 0.55)) * s, Color.from_hsv(fmod(float(k) * 0.25 + t, 1.0), 0.55, 1.0, alpha))

	func _draw_consume_burst(s: float, t: float, ease_out: float, reason: String) -> void:
		var alpha: float = (1.0 - t) * 0.92
		if reason == "wood_bridge":
			# Water splash ripples + droplets
			draw_arc(Vector2(0.0, 4.0 * s), (12.0 + ease_out * 28.0) * s, 0.0, TAU, 24, Color(0.42, 0.86, 1.0, alpha), (3.4 - t * 2.0) * s)
			for k in range(6):
				var ang: float = float(k) * (TAU / 6.0)
				var p: Vector2 = Vector2(cos(ang) * (10.0 + ease_out * 22.0) * s, (4.0 + sin(ang) * 10.0 - sin(t * PI) * 14.0) * s)
				draw_circle(p, (3.2 * (1.0 - t * 0.5)) * s, Color(0.86, 0.97, 1.0, alpha))
		elif reason == "ice_bridge":
			# Frost crystal expansion ring + shards
			draw_arc(Vector2.ZERO, (14.0 + ease_out * 30.0) * s, 0.0, TAU, 24, Color(0.72, 0.96, 1.0, alpha), (3.6 - t * 2.2) * s)
			for k in range(8):
				var ang: float = float(k) * (TAU / 8.0)
				var p: Vector2 = Vector2.from_angle(ang) * ((12.0 + ease_out * 24.0) * s)
				_draw_star(p, (4.8 * (1.0 - t * 0.5)) * s, Color(0.88, 0.99, 1.0, alpha))
		elif reason == "ice_cools_lava":
			# Thermal steam burst clouds + orange/white hiss ring
			draw_arc(Vector2.ZERO, (10.0 + ease_out * 26.0) * s, 0.0, TAU, 24, Color(1.0, 0.78, 0.54, alpha * 0.8), (3.0 - t * 1.8) * s)
			for k in range(6):
				var ang: float = float(k) * (TAU / 6.0) + 0.3
				var p: Vector2 = Vector2(cos(ang) * (8.0 + ease_out * 18.0) * s, (-ease_out * 22.0 + sin(ang) * 8.0) * s)
				draw_circle(p, (6.0 + ease_out * 7.0) * s, Color(0.94, 0.96, 1.0, alpha * 0.65))
		elif reason == "ice_melts_to_water":
			# Expanding puddle ripple + falling water droplets
			draw_set_transform(Vector2(0.0, 12.0 * s), 0.0, Vector2(1.0, 0.52))
			draw_circle(Vector2.ZERO, (14.0 + ease_out * 18.0) * s, Color(0.28, 0.74, 0.98, alpha * 0.45))
			draw_arc(Vector2.ZERO, (12.0 + ease_out * 24.0) * s, 0.0, TAU, 24, Color(0.68, 0.94, 1.0, alpha), (3.0 - t * 1.8) * s)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			draw_arc(Vector2.ZERO, (10.0 + ease_out * 24.0) * s, 0.0, TAU, 24, Color(1.0, 1.0, 1.0, alpha), (2.8 - t * 1.6) * s)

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
