class_name LevelRules
extends RefCounted

const INVALID_POS: Vector2i = Vector2i(-1, -1)

const POKE_PIKACHU: String = "0025"
const POKE_CHARMANDER: String = "0004"
const POKE_BULBASAUR: String = "0001"
const POKE_SQUIRTLE: String = "0007"
const POKE_EEVEE: String = "0133"
const POKE_MACHOP: String = "0066"
const POKE_GENGAR: String = "0094"
const POKE_LUCARIO: String = "0448"
const POKE_MEW: String = "0151"
const POKE_GLACEON: String = "0471"

const CRATE_WOOD: String = "wood"
const CRATE_METAL: String = "metal"
const CRATE_ICE: String = "ice"
const CRATE_PRISM: String = "prism"

const MAX_MOTION_STEPS: int = 20
const MAX_SQUIRTLE_PUDDLES: int = 3
const MAX_BFS_STATES: int = 2500

const DIR_CHARS: Array[String] = ["U", "D", "L", "R"]
const DIR_VECS: Array[Vector2i] = [
	Vector2i(0, -1),
	Vector2i(0, 1),
	Vector2i(-1, 0),
	Vector2i(1, 0),
]

const WIND_DIRS: Dictionary = {
	"^": Vector2i(0, -1),
	"v": Vector2i(0, 1),
	"<": Vector2i(-1, 0),
	">": Vector2i(1, 0),
}

const LEDGE_DIRS: Dictionary = {
	"d": Vector2i(0, 1),
	"u": Vector2i(0, -1),
	"l": Vector2i(-1, 0),
	"r": Vector2i(1, 0),
}

# ---------------------------------------------------------------------------
# Public State Properties
# ---------------------------------------------------------------------------

var level_data: Dictionary = {}
var width: int = 0
var height: int = 0
var biome: String = ""
var party: Array[String] = []
var active_pokemon: String = ""

var static_grid: Array = []
var terrain_overrides: Dictionary = {}  # Vector2i -> String

var player_pos: Vector2i = Vector2i.ZERO
var crates: Array[Dictionary] = []  # {"uid": int, "pos": Vector2i, "kind": String, "ignited": bool}

var goals: Array[Vector2i] = []
var coils: Array[Vector2i] = []
var elec_gates: Array[Vector2i] = []
var braziers: Array[Vector2i] = []
var fire_gates: Array[Vector2i] = []
var plates: Array[Vector2i] = []
var gates: Array[Vector2i] = []

var warp1: Vector2i = INVALID_POS
var warp2: Vector2i = INVALID_POS
var warp3: Vector2i = INVALID_POS
var warp4: Vector2i = INVALID_POS

var energized_coils: Dictionary = {}  # Vector2i -> true
var squirtle_puddles: Array[Vector2i] = []  # FIFO max 3

# V3.0 Squad Co-op, Skill PP & Parity Phase Gates
var is_squad_mode: bool = false
var squad_positions: Dictionary = {}  # pid: String -> Vector2i
var has_pp_limit: bool = false
var skill_pp: Dictionary = {}  # pid: String -> int current PP
var initial_skill_pp: Dictionary = {}  # pid: String -> int starting PP
var has_phase_gates: bool = false
var phase_parity: int = 0  # 0 = '(' open / ')' closed; 1 = ')' open / '(' closed
var phase_even_gates: Array[Vector2i] = []
var phase_odd_gates: Array[Vector2i] = []

var step_count: int = 0
var push_count: int = 0
var skill_count: int = 0
var action_history: Array[String] = []
var reactions_triggered: Array[String] = []
var undo_stack: Array[Dictionary] = []
var initial_reactions: Array[String] = []

# ---------------------------------------------------------------------------
# Internal Cached Level Metadata
# ---------------------------------------------------------------------------

var _party_set: Dictionary = {}
var _goal_set: Dictionary = {}
var _coil_idx: Dictionary = {}  # Vector2i -> int
var _initial_player: Vector2i = Vector2i.ZERO
var _initial_squad_positions: Dictionary = {}  # pid: String -> Vector2i
var _initial_crates: Array[Dictionary] = []
var _perm_dead_corners: Dictionary = {}  # Vector2i -> true
var _solution_tokens: Array[String] = []
var _solution_waypoints: Dictionary = {}  # state_key -> {"token": String, "remaining_steps": int, "poke": String}


# ---------------------------------------------------------------------------
# Loading & Reset
# ---------------------------------------------------------------------------

func load_level(data: Dictionary) -> void:
	level_data = data
	biome = str(data.get("biome", ""))

	party.clear()
	_party_set.clear()
	var raw_party: Variant = data.get("party", [POKE_PIKACHU])
	if raw_party is Array and not (raw_party as Array).is_empty():
		for pid_var: Variant in (raw_party as Array):
			var pid: String = str(pid_var)
			party.append(pid)
			_party_set[pid] = true
	else:
		party.append(POKE_PIKACHU)
		_party_set[POKE_PIKACHU] = true

	static_grid.clear()
	goals.clear()
	_goal_set.clear()
	coils.clear()
	_coil_idx.clear()
	elec_gates.clear()
	braziers.clear()
	fire_gates.clear()
	plates.clear()
	gates.clear()
	phase_even_gates.clear()
	phase_odd_gates.clear()
	_initial_crates.clear()
	_initial_squad_positions.clear()
	initial_skill_pp.clear()
	_perm_dead_corners.clear()
	_solution_tokens.clear()
	_solution_waypoints.clear()

	warp1 = INVALID_POS
	warp2 = INVALID_POS
	warp3 = INVALID_POS
	warp4 = INVALID_POS
	_initial_player = Vector2i.ZERO
	has_phase_gates = false
	is_squad_mode = false
	has_pp_limit = false
	phase_parity = 0

	var grid_rows: Array = data.get("grid", [])
	height = grid_rows.size()
	width = str(grid_rows[0]).length() if height > 0 else 0

	var has_initial_player: bool = false
	var next_uid: int = 0
	for r: int in range(height):
		var row_str: String = str(grid_rows[r])
		var srow: Array = []
		for c: int in range(width):
			var ch: String = row_str.substr(c, 1) if c < row_str.length() else " "
			var pos: Vector2i = Vector2i(c, r)
			match ch:
				" ", "#", ".", "=", "I", "W", "T", "L", "^", "v", "<", ">", "~", "o", "d", "u", "l", "r":
					srow.append(ch)
				"(":
					srow.append("(")
					has_phase_gates = true
					phase_even_gates.append(pos)
				")":
					srow.append(")")
					has_phase_gates = true
					phase_odd_gates.append(pos)
				"G":
					srow.append("G")
					goals.append(pos)
					_goal_set[pos] = true
				"E":
					srow.append("E")
					_coil_idx[pos] = coils.size()
					coils.append(pos)
				"C":
					srow.append("C")
					elec_gates.append(pos)
				"a":
					srow.append("a")
					braziers.append(pos)
				"A":
					srow.append("A")
					braziers.append(pos)
				"R":
					srow.append("R")
					fire_gates.append(pos)
				"p":
					srow.append("p")
					plates.append(pos)
				"D":
					srow.append("D")
					gates.append(pos)
				"1":
					srow.append("1")
					warp1 = pos
				"2":
					srow.append("2")
					warp2 = pos
				"3":
					srow.append("3")
					warp3 = pos
				"4":
					srow.append("4")
					warp4 = pos
				"@":
					srow.append(".")
					_initial_player = pos
					has_initial_player = true
				"+":
					srow.append("G")
					goals.append(pos)
					_goal_set[pos] = true
					_initial_player = pos
					has_initial_player = true
				"B":
					srow.append(".")
					_initial_crates.append({"uid": next_uid, "pos": pos, "kind": CRATE_WOOD, "ignited": false})
					next_uid += 1
				"X":
					srow.append("G")
					goals.append(pos)
					_goal_set[pos] = true
					_initial_crates.append({"uid": next_uid, "pos": pos, "kind": CRATE_WOOD, "ignited": false})
					next_uid += 1
				"b":
					srow.append(".")
					_initial_crates.append({"uid": next_uid, "pos": pos, "kind": CRATE_WOOD, "ignited": true})
					next_uid += 1
				"M":
					srow.append(".")
					_initial_crates.append({"uid": next_uid, "pos": pos, "kind": CRATE_METAL, "ignited": false})
					next_uid += 1
				"K":
					srow.append("G")
					goals.append(pos)
					_goal_set[pos] = true
					_initial_crates.append({"uid": next_uid, "pos": pos, "kind": CRATE_METAL, "ignited": false})
					next_uid += 1
				"F":
					srow.append(".")
					_initial_crates.append({"uid": next_uid, "pos": pos, "kind": CRATE_ICE, "ignited": false})
					next_uid += 1
				"Q":
					srow.append("G")
					goals.append(pos)
					_goal_set[pos] = true
					_initial_crates.append({"uid": next_uid, "pos": pos, "kind": CRATE_ICE, "ignited": false})
					next_uid += 1
				"P":
					srow.append(".")
					_initial_crates.append({"uid": next_uid, "pos": pos, "kind": CRATE_PRISM, "ignited": false})
					next_uid += 1
				"O":
					srow.append("G")
					goals.append(pos)
					_goal_set[pos] = true
					_initial_crates.append({"uid": next_uid, "pos": pos, "kind": CRATE_PRISM, "ignited": false})
					next_uid += 1
				_:
					srow.append(ch)
		static_grid.append(srow)

	# V3.0 Squad Co-op Spawns (JSON stores [row, col] -> Vector2i(col, row))
	var raw_spawns: Variant = data.get("spawns", {})
	if raw_spawns is Dictionary and not (raw_spawns as Dictionary).is_empty():
		is_squad_mode = true
		var spawns_dict: Dictionary = raw_spawns as Dictionary
		var norm_spawns: Dictionary = {}
		for pid_var: Variant in spawns_dict.keys():
			var pid: String = str(pid_var)
			var coords: Variant = spawns_dict[pid_var]
			if coords is Array and (coords as Array).size() >= 2:
				var sr: int = int((coords as Array)[0])
				var sc: int = int((coords as Array)[1])
				norm_spawns[pid] = Vector2i(sc, sr)
		for pid: String in party:
			if norm_spawns.has(pid):
				_initial_squad_positions[pid] = norm_spawns[pid] as Vector2i
			elif has_initial_player:
				_initial_squad_positions[pid] = _initial_player
			else:
				_initial_squad_positions[pid] = _initial_player
		if not party.is_empty() and _initial_squad_positions.has(party[0]):
			_initial_player = _initial_squad_positions[party[0]] as Vector2i

	# V3.0 Per-Pokemon Skill PP Limits
	var raw_pp: Variant = data.get("skill_pp", {})
	if raw_pp is Dictionary and not (raw_pp as Dictionary).is_empty():
		has_pp_limit = true
		var pp_dict: Dictionary = raw_pp as Dictionary
		for pid: String in party:
			initial_skill_pp[pid] = maxi(0, int(pp_dict.get(pid, 99)))

	# 100% mathematically lossless dead corners for '.' tiles bounded by '#'/' ' on 2 orthogonal sides
	for r: int in range(height):
		for c: int in range(width):
			if str(static_grid[r][c]) == ".":
				var up_w: bool = (r == 0) or _is_base_wall_or_void(r - 1, c)
				var dn_w: bool = (r == height - 1) or _is_base_wall_or_void(r + 1, c)
				var lt_w: bool = (c == 0) or _is_base_wall_or_void(r, c - 1)
				var rt_w: bool = (c == width - 1) or _is_base_wall_or_void(r, c + 1)
				if (up_w or dn_w) and (lt_w or rt_w):
					_perm_dead_corners[Vector2i(c, r)] = true

	var raw_sol: Variant = data.get("solution", [])
	if raw_sol is Array:
		for tok_var: Variant in (raw_sol as Array):
			_solution_tokens.append(str(tok_var))
	elif raw_sol is String:
		var sol_str: String = raw_sol as String
		for i: int in range(sol_str.length()):
			_solution_tokens.append(sol_str.substr(i, 1))

	reset()
	_build_solution_waypoints()


func reset() -> void:
	active_pokemon = party[0] if not party.is_empty() else POKE_PIKACHU

	if is_squad_mode:
		squad_positions = _initial_squad_positions.duplicate()
		if squad_positions.has(active_pokemon):
			player_pos = squad_positions[active_pokemon] as Vector2i
		else:
			player_pos = _initial_player
	else:
		squad_positions.clear()
		player_pos = _initial_player

	if has_pp_limit:
		skill_pp = initial_skill_pp.duplicate()
	else:
		skill_pp.clear()

	phase_parity = 0

	crates.clear()
	for c_dict: Dictionary in _initial_crates:
		crates.append(c_dict.duplicate())

	terrain_overrides.clear()
	energized_coils.clear()
	squirtle_puddles.clear()

	step_count = 0
	push_count = 0
	skill_count = 0
	action_history.clear()
	undo_stack.clear()

	# Initial passive Mobile Torch reaction for any pre-ignited 'b' crates
	var init_react_set: Dictionary = {}
	var dummy_tc: Array[Dictionary] = []
	for c_dict: Dictionary in crates:
		if str(c_dict["kind"]) == CRATE_WOOD and bool(c_dict["ignited"]):
			_trigger_mobile_torch(c_dict["pos"] as Vector2i, terrain_overrides, init_react_set, dummy_tc, false)

	initial_reactions = _sorted_string_keys(init_react_set)
	reactions_triggered = initial_reactions.duplicate()


# ---------------------------------------------------------------------------
# Public Query API
# ---------------------------------------------------------------------------

func is_in_bounds(pos: Vector2i) -> bool:
	return pos.x >= 0 and pos.x < width and pos.y >= 0 and pos.y < height


func get_tile(pos: Vector2i) -> String:
	if not is_in_bounds(pos):
		return " "
	if terrain_overrides.has(pos):
		return str(terrain_overrides[pos])
	return str(static_grid[pos.y][pos.x])


func is_goal(pos: Vector2i) -> bool:
	return _goal_set.has(pos)


func is_gate_open() -> bool:
	var crate_pos_set: Dictionary = _crates_to_pos_set(crates)
	var parked_map: Dictionary = _build_parked_pos_map(squad_positions, active_pokemon)
	return _is_pressure_open_in(player_pos, crate_pos_set, parked_map)


func is_elec_gate_open() -> bool:
	return energized_coils.size() == coils.size()


func is_fire_gate_open() -> bool:
	return _is_fire_open_in(terrain_overrides)


func is_phase_even_open() -> bool:
	return phase_parity == 0


func is_phase_odd_open() -> bool:
	return phase_parity == 1


func get_pokemon_pos(pid: String) -> Vector2i:
	if is_squad_mode and squad_positions.has(pid):
		return squad_positions[pid] as Vector2i
	return player_pos


func find_parked_teammate_at(pos: Vector2i) -> String:
	if not is_squad_mode:
		return ""
	for pid_var: Variant in squad_positions.keys():
		var pid: String = str(pid_var)
		if pid != active_pokemon and (squad_positions[pid] as Vector2i) == pos:
			return pid
	return ""


func get_pokemon_pp(pid: String) -> int:
	if not has_pp_limit:
		return -1
	return int(skill_pp.get(pid, 99))


func can_cast_skill(pid: String = "") -> bool:
	if not has_pp_limit:
		return true
	var target_pid: String = active_pokemon if pid.is_empty() else pid
	return int(skill_pp.get(target_pid, 99)) > 0


func is_coil_energized(pos: Vector2i) -> bool:
	return energized_coils.has(pos)


func get_coil_counts() -> Vector2i:
	return Vector2i(energized_coils.size(), coils.size())


func get_brazier_counts() -> Vector2i:
	var lit: int = 0
	for bpos: Vector2i in braziers:
		if get_tile(bpos) == "A":
			lit += 1
	return Vector2i(lit, braziers.size())


func get_puddle_count() -> int:
	return squirtle_puddles.size()


func get_goals_filled_count() -> int:
	var filled: int = 0
	for g: Vector2i in goals:
		if find_crate_index_at(g) != -1:
			filled += 1
	return filled


func is_solved() -> bool:
	if goals.is_empty() or crates.size() < goals.size():
		return false
	return get_goals_filled_count() == goals.size()


func has_deadlock() -> bool:
	return _is_crates_deadlocked(crates)


func find_crate_index_at(pos: Vector2i) -> int:
	for i: int in range(crates.size()):
		if (crates[i]["pos"] as Vector2i) == pos:
			return i
	return -1


func find_crate_at(pos: Vector2i) -> Dictionary:
	var idx: int = find_crate_index_at(pos)
	if idx == -1:
		return {}
	return crates[idx]


func get_boulders_positions() -> Array[Vector2i]:
	var positions: Array[Vector2i] = []
	for c_dict: Dictionary in crates:
		positions.append(c_dict["pos"] as Vector2i)
	return positions


func can_switch_to(pokemon_id: String) -> Dictionary:
	if not _party_set.has(pokemon_id):
		return {"ok": false, "reason": "not_in_party"}
	if pokemon_id == active_pokemon:
		return {"ok": false, "reason": "already_active"}
	if not is_squad_mode and active_pokemon == POKE_SQUIRTLE and get_tile(player_pos) == "W":
		return {"ok": false, "reason": "cannot_switch_on_water"}
	return {"ok": true, "reason": ""}


# ---------------------------------------------------------------------------
# Public Action API
# ---------------------------------------------------------------------------

func switch_pokemon(pokemon_id: String) -> Dictionary:
	var prev_poke: String = active_pokemon
	var chk: Dictionary = can_switch_to(pokemon_id)
	if not bool(chk["ok"]):
		return {
			"switched": false,
			"prev_pokemon": prev_poke,
			"active_pokemon": active_pokemon,
			"reason": str(chk["reason"]),
		}
	_push_undo_snapshot()
	active_pokemon = pokemon_id
	if is_squad_mode and squad_positions.has(pokemon_id):
		player_pos = squad_positions[pokemon_id] as Vector2i
	action_history.append("P:" + pokemon_id)
	return {
		"switched": true,
		"prev_pokemon": prev_poke,
		"active_pokemon": active_pokemon,
		"reason": "",
	}


func try_move(dir_vec: Vector2i) -> Dictionary:
	var dir_char: String = _dir_to_char(dir_vec)
	if dir_char.is_empty():
		return _make_failed_event("move", dir_vec, "invalid_dir")
	return _execute_action_live(dir_char, "move", dir_vec)


func try_skill(dir_vec: Vector2i) -> Dictionary:
	var dir_char: String = _dir_to_char(dir_vec)
	if dir_char.is_empty():
		return _make_failed_event("skill", dir_vec, "invalid_dir")
	return _execute_action_live("S" + dir_char, "skill", dir_vec)


func apply_token(token: String) -> Dictionary:
	if token.begins_with("P:"):
		var target_poke: String = token.substr(2)
		var sw: Dictionary = switch_pokemon(target_poke)
		sw["ok"] = bool(sw["switched"])
		sw["action_kind"] = "switch"
		return sw
	if token.length() == 2 and token.begins_with("S"):
		var d_vec: Vector2i = _char_to_dir(token.substr(1, 1))
		if d_vec == Vector2i.ZERO:
			return _make_failed_event("skill", Vector2i.ZERO, "invalid_token")
		return try_skill(d_vec)
	var m_vec: Vector2i = _char_to_dir(token)
	if m_vec != Vector2i.ZERO:
		return try_move(m_vec)
	return _make_failed_event("move", Vector2i.ZERO, "invalid_token")


func undo() -> Dictionary:
	if undo_stack.is_empty():
		return {
			"undone": false,
			"step_count": step_count,
			"push_count": push_count,
			"skill_count": skill_count,
			"active_pokemon": active_pokemon,
		}

	var snap: Dictionary = undo_stack.pop_back() as Dictionary
	player_pos = snap["player_pos"] as Vector2i
	active_pokemon = str(snap["active_pokemon"])

	crates.clear()
	var saved_crates: Array = snap["crates"] as Array
	for c_var: Variant in saved_crates:
		crates.append((c_var as Dictionary).duplicate())

	terrain_overrides = (snap["terrain_overrides"] as Dictionary).duplicate()
	energized_coils = (snap["energized_coils"] as Dictionary).duplicate()

	squirtle_puddles.clear()
	for p_var: Variant in (snap["squirtle_puddles"] as Array):
		squirtle_puddles.append(p_var as Vector2i)

	squad_positions = (snap["squad_positions"] as Dictionary).duplicate()
	skill_pp = (snap["skill_pp"] as Dictionary).duplicate()
	phase_parity = int(snap["phase_parity"])

	step_count = int(snap["step_count"])
	push_count = int(snap["push_count"])
	skill_count = int(snap["skill_count"])

	action_history.clear()
	for h_var: Variant in (snap["action_history"] as Array):
		action_history.append(str(h_var))

	reactions_triggered.clear()
	for r_var: Variant in (snap["reactions_triggered"] as Array):
		reactions_triggered.append(str(r_var))

	return {
		"undone": true,
		"step_count": step_count,
		"push_count": push_count,
		"skill_count": skill_count,
		"active_pokemon": active_pokemon,
	}


func get_hint_direction() -> Dictionary:
	return get_hint_action()


func get_hint_action() -> Dictionary:
	if is_solved():
		return {
			"has_hint": false,
			"token": "",
			"kind": "",
			"dir_vec": Vector2i.ZERO,
			"target_pokemon": "",
			"remaining_steps": 0,
			"on_optimal": false,
			"reason": "already_solved",
		}

	# 1. Exact prefix of stored optimal solution
	if not _solution_tokens.is_empty() and action_history.size() < _solution_tokens.size():
		var is_prefix: bool = true
		for i: int in range(action_history.size()):
			if action_history[i] != _solution_tokens[i]:
				is_prefix = false
				break
		if is_prefix:
			var next_tok: String = _solution_tokens[action_history.size()]
			var rem: int = _count_remaining_steps_from(action_history.size())
			return _make_hint_from_token(next_tok, rem, true, "optimal_prefix")

	# 2. Current state directly matches a precomputed solution waypoint
	var cur_state: Dictionary = _capture_sim_state()
	var cur_key: String = _encode_sim_state(cur_state)
	if _solution_waypoints.has(cur_key):
		var wp: Dictionary = _solution_waypoints[cur_key] as Dictionary
		return _make_hint_from_token(str(wp["token"]), int(wp["remaining_steps"]), false, "solution_waypoint")

	# 3. Deadlock fast check
	if has_deadlock():
		return {
			"has_hint": false,
			"token": "",
			"kind": "undo",
			"dir_vec": Vector2i.ZERO,
			"target_pokemon": "",
			"remaining_steps": 0,
			"on_optimal": false,
			"reason": "deadlock",
		}

	# 4. Bounded live 0-1 BFS toward solved state or any solution waypoint
	return _bfs_live_hint(cur_state, cur_key)


# ---------------------------------------------------------------------------
# Live Execution Wrapper
# ---------------------------------------------------------------------------

func _execute_action_live(token: String, action_kind: String, dir_vec: Vector2i) -> Dictionary:
	var gate_before: bool = is_gate_open()
	var elec_before: bool = is_elec_gate_open()
	var fire_before: bool = is_fire_gate_open()
	var phase_before: int = phase_parity

	var sim_state: Dictionary = _capture_sim_state()
	var res: Dictionary = _simulate_action_on_state(sim_state, token, true)
	if not bool(res["ok"]):
		return _make_failed_event(action_kind, dir_vec, str(res.get("fail_reason", "blocked")))

	_push_undo_snapshot()

	var next_state: Dictionary = res["state"] as Dictionary
	player_pos = next_state["player_pos"] as Vector2i
	active_pokemon = str(next_state["active_pokemon"])

	crates.clear()
	for c_var: Variant in (next_state["crates"] as Array):
		crates.append((c_var as Dictionary).duplicate())

	terrain_overrides = (next_state["terrain_overrides"] as Dictionary).duplicate()
	energized_coils = (next_state["energized_coils"] as Dictionary).duplicate()

	squirtle_puddles.clear()
	for p_var: Variant in (next_state["squirtle_puddles"] as Array):
		squirtle_puddles.append(p_var as Vector2i)

	squad_positions = (next_state["squad_positions"] as Dictionary).duplicate()
	skill_pp = (next_state["skill_pp"] as Dictionary).duplicate()
	phase_parity = int(next_state["phase_parity"])

	var ev: Dictionary = res["event"] as Dictionary
	step_count += int(ev["cost"])
	if bool(ev["pushed"]):
		push_count += 1
	if bool(ev["skill_used"]):
		skill_count += 1
	action_history.append(token)

	var step_reactions: Array[String] = ev["reactions"] as Array[String]
	var prev_react_set: Dictionary = {}
	for r_existing: String in reactions_triggered:
		prev_react_set[r_existing] = true

	var new_reactions: Array[String] = []
	for r_tag: String in step_reactions:
		if not prev_react_set.has(r_tag):
			prev_react_set[r_tag] = true
			new_reactions.append(r_tag)
	new_reactions.sort()
	reactions_triggered = _sorted_string_keys(prev_react_set)

	var gate_after: bool = is_gate_open()
	var elec_after: bool = is_elec_gate_open()
	var fire_after: bool = is_fire_gate_open()

	ev["new_reactions"] = new_reactions
	ev["gate_changed"] = gate_before != gate_after
	ev["gate_open_now"] = gate_after
	ev["elec_gate_changed"] = elec_before != elec_after
	ev["elec_gate_open_now"] = elec_after
	ev["fire_gate_changed"] = fire_before != fire_after
	ev["fire_gate_open_now"] = fire_after
	ev["phase_flipped"] = phase_before != phase_parity
	ev["phase_parity_now"] = phase_parity
	ev["solved"] = is_solved()
	ev["deadlocked"] = has_deadlock()
	ev.erase("cost")
	return ev


# ---------------------------------------------------------------------------
# Pure Deterministic Chemistry Engine v3.0 (100% parity with chemistry_engine.py)
# ---------------------------------------------------------------------------

func _simulate_action_on_state(state: Dictionary, token: String, track_vfx: bool) -> Dictionary:
	var p_pos: Vector2i = state["player_pos"] as Vector2i
	var poke: String = str(state["active_pokemon"])
	var cur_crates: Array = state["crates"] as Array
	var cur_overrides: Dictionary = state["terrain_overrides"] as Dictionary
	var cur_energized: Dictionary = state["energized_coils"] as Dictionary
	var cur_puddles: Array = state["squirtle_puddles"] as Array
	var cur_squad: Dictionary = state["squad_positions"] as Dictionary
	var cur_pp: Dictionary = state["skill_pp"] as Dictionary
	var cur_phase_parity: int = int(state["phase_parity"])

	var squad_map: Dictionary = cur_squad.duplicate() if is_squad_mode else {}
	var parked_positions: Dictionary = _build_parked_pos_map(squad_map, poke)  # Vector2i -> pid: String

	# 1. POKEMON SWITCH ("P:<id>", cost = 0; does NOT flip phase_parity)
	if token.begins_with("P:"):
		var target_poke: String = token.substr(2)
		if not _party_set.has(target_poke) or target_poke == poke:
			return {"ok": false, "fail_reason": "invalid_switch"}
		var new_active_pos: Vector2i = p_pos
		if not is_squad_mode:
			if poke == POKE_SQUIRTLE and _eff_tile(p_pos, cur_overrides) == "W":
				return {"ok": false, "fail_reason": "cannot_switch_on_water"}
		else:
			if squad_map.has(target_poke):
				new_active_pos = squad_map[target_poke] as Vector2i
		var next_state_sw: Dictionary = {
			"player_pos": new_active_pos,
			"active_pokemon": target_poke,
			"crates": _clone_crates(cur_crates),
			"terrain_overrides": cur_overrides.duplicate(),
			"energized_coils": cur_energized.duplicate(),
			"squirtle_puddles": cur_puddles.duplicate(),
			"squad_positions": cur_squad.duplicate(),
			"skill_pp": cur_pp.duplicate(),
			"phase_parity": cur_phase_parity,
		}
		return {"ok": true, "state": next_state_sw, "cost": 0, "reactions": {}}

	var overrides: Dictionary = cur_overrides.duplicate()
	var crate_map: Dictionary = _crates_to_pos_map(cur_crates)  # Vector2i -> crate dict (cloned)
	var electric_open: bool = cur_energized.size() == coils.size()
	var reactions_set: Dictionary = {}
	var next_parity: int = (cur_phase_parity ^ 1) if has_phase_gates else 0

	# VFX collectors (only populated when track_vfx == true)
	var crate_moves: Array[Dictionary] = []
	var beam_segments: Array[Dictionary] = []
	var conducted_cells: Array[Vector2i] = []
	var prism_hits: Array[Vector2i] = []
	var terrain_changes: Array[Dictionary] = []
	var ignited_uids: Array[int] = []
	var extinguished_uids: Array[int] = []
	var wind_shield_uids: Array[int] = []

	# 2. MOVE / PUSH / LEDGE HOP ("U", "D", "L", "R", cost = 1)
	var dir_vec: Vector2i = _char_to_dir(token)
	if dir_vec != Vector2i.ZERO:
		var nxt: Vector2i = p_pos + dir_vec
		if not is_in_bounds(nxt):
			return {"ok": false, "fail_reason": "out_of_bounds"}

		var pp_map_mv: Dictionary = cur_pp.duplicate() if has_pp_limit else {}

		# Push crate?
		if crate_map.has(nxt):
			var c_dict: Dictionary = crate_map[nxt] as Dictionary
			var ckind: String = str(c_dict["kind"])
			var cignited: bool = bool(c_dict["ignited"])
			var cuid: int = int(c_dict["uid"])
			if ckind == CRATE_METAL and poke != POKE_MACHOP:
				return {"ok": false, "fail_reason": "heavy_metal_requires_machop"}

			var other_crate_map: Dictionary = crate_map.duplicate()
			other_crate_map.erase(nxt)
			var p_open: bool = _is_pressure_open_in(nxt, other_crate_map, parked_positions)
			var fire_open: bool = _is_fire_open_in(overrides)

			var b_next: Vector2i = nxt + dir_vec
			if not _can_crate_enter(
				b_next, ckind, other_crate_map, overrides,
				p_open, electric_open, fire_open, INVALID_POS,
				parked_positions, cur_phase_parity
			):
				return {"ok": false, "fail_reason": "crate_blocked"}

			var was_on_water: bool = _eff_tile(p_pos, overrides) == "W"
			_crack_if_thin_ice(p_pos, overrides, reactions_set, terrain_changes, track_vfx)

			var init_c_path: Array[Vector2i] = []
			if track_vfx:
				init_c_path.append(nxt)
				init_c_path.append(b_next)
			var c_res: Dictionary = _resolve_crate_motion(
				b_next,
				cuid,
				ckind,
				cignited,
				nxt,
				dir_vec,
				nxt,
				other_crate_map,
				overrides,
				electric_open,
				reactions_set,
				true,
				init_c_path,
				terrain_changes,
				wind_shield_uids,
				parked_positions,
				cur_phase_parity,
				track_vfx
			)
			if track_vfx:
				crate_moves.append(c_res["move_info"] as Dictionary)

			var new_crate_map: Dictionary = other_crate_map.duplicate()
			if not bool(c_res["consumed"]):
				var final_c: Dictionary = c_res["crate"] as Dictionary
				new_crate_map[final_c["pos"] as Vector2i] = final_c

			var p_init_path: Array[Vector2i] = []
			if track_vfx:
				p_init_path.append(p_pos)
				p_init_path.append(nxt)
			var p_res: Dictionary = _resolve_player_motion(
				nxt,
				poke,
				dir_vec,
				new_crate_map,
				overrides,
				electric_open,
				reactions_set,
				p_init_path,
				wind_shield_uids,
				terrain_changes,
				parked_positions,
				cur_phase_parity,
				pp_map_mv,
				true,
				true,
				track_vfx
			)

			if ckind == CRATE_METAL:
				reactions_set["machop_heavy_push"] = true
			var p_surf: bool = bool(p_res["surfed"])
			if was_on_water:
				reactions_set["squirtle_surf"] = true
				p_surf = true

			var p_final_push: Vector2i = p_res["pos"] as Vector2i
			if is_squad_mode:
				squad_map[poke] = p_final_push

			var next_state_push: Dictionary = {
				"player_pos": p_final_push,
				"active_pokemon": poke,
				"crates": _pos_map_to_crates(new_crate_map),
				"terrain_overrides": overrides,
				"energized_coils": cur_energized.duplicate(),
				"squirtle_puddles": cur_puddles.duplicate(),
				"squad_positions": squad_map,
				"skill_pp": pp_map_mv,
				"phase_parity": next_parity,
			}
			if not track_vfx:
				return {"ok": true, "state": next_state_push, "cost": 1, "reactions": reactions_set}

			var ev_push: Dictionary = _build_success_event(
				"move", "", poke, dir_vec, true, true, false,
				p_res, false, p_surf,
				crate_moves, beam_segments, conducted_cells, prism_hits,
				terrain_changes, ignited_uids, extinguished_uids, wind_shield_uids,
				reactions_set
			)
			return {"ok": true, "state": next_state_push, "event": ev_push}

		# One-way Jump Ledge Hop? ('d', 'u', 'l', 'r')
		var nxt_tile: String = _eff_tile(nxt, overrides)
		if not parked_positions.has(nxt) and LEDGE_DIRS.has(nxt_tile):
			if dir_vec != (LEDGE_DIRS[nxt_tile] as Vector2i):
				return {"ok": false, "fail_reason": "ledge_wrong_dir"}
			var land_l: Vector2i = p_pos + dir_vec * 2
			if not is_in_bounds(land_l):
				return {"ok": false, "fail_reason": "out_of_bounds"}
			var p_open_l: bool = _is_pressure_open_in(land_l, crate_map, parked_positions)
			var fire_open_l: bool = _is_fire_open_in(overrides)
			if not _can_player_enter(
				land_l, poke, crate_map, overrides,
				p_open_l, electric_open, fire_open_l,
				parked_positions, cur_phase_parity
			):
				return {"ok": false, "fail_reason": "ledge_landing_blocked"}

			_crack_if_thin_ice(p_pos, overrides, reactions_set, terrain_changes, track_vfx)
			reactions_set["ledge_hop"] = true

			var l_init_path: Array[Vector2i] = []
			if track_vfx:
				l_init_path.append(p_pos)
				l_init_path.append(land_l)
			var l_res: Dictionary = _resolve_player_motion(
				land_l,
				poke,
				dir_vec,
				crate_map,
				overrides,
				electric_open,
				reactions_set,
				l_init_path,
				wind_shield_uids,
				terrain_changes,
				parked_positions,
				cur_phase_parity,
				pp_map_mv,
				true,
				true,
				track_vfx
			)
			var p_final_ledge: Vector2i = l_res["pos"] as Vector2i
			if is_squad_mode:
				squad_map[poke] = p_final_ledge

			var next_state_ledge: Dictionary = {
				"player_pos": p_final_ledge,
				"active_pokemon": poke,
				"crates": _clone_crates(cur_crates),
				"terrain_overrides": overrides,
				"energized_coils": cur_energized.duplicate(),
				"squirtle_puddles": cur_puddles.duplicate(),
				"squad_positions": squad_map,
				"skill_pp": pp_map_mv,
				"phase_parity": next_parity,
			}
			if not track_vfx:
				return {"ok": true, "state": next_state_ledge, "cost": 1, "reactions": reactions_set}

			var ev_ledge: Dictionary = _build_success_event(
				"move", "", poke, dir_vec, true, false, false,
				l_res, false, bool(l_res["surfed"]),
				crate_moves, beam_segments, conducted_cells, prism_hits,
				terrain_changes, ignited_uids, extinguished_uids, wind_shield_uids,
				reactions_set,
				{"player_ledge_hopped": true}
			)
			return {"ok": true, "state": next_state_ledge, "event": ev_ledge}

		# Walk
		var p_open_w: bool = _is_pressure_open_in(nxt, crate_map, parked_positions)
		var fire_open_w: bool = _is_fire_open_in(overrides)
		if not _can_player_enter(
			nxt, poke, crate_map, overrides,
			p_open_w, electric_open, fire_open_w,
			parked_positions, cur_phase_parity
		):
			var nt: String = _eff_tile(nxt, overrides)
			var reason_w: String = "water_requires_squirtle" if nt == "W" else "blocked"
			return {"ok": false, "fail_reason": reason_w}

		_crack_if_thin_ice(p_pos, overrides, reactions_set, terrain_changes, track_vfx)

		var w_init_path: Array[Vector2i] = []
		if track_vfx:
			w_init_path.append(p_pos)
			w_init_path.append(nxt)
		var w_res: Dictionary = _resolve_player_motion(
			nxt,
			poke,
			dir_vec,
			crate_map,
			overrides,
			electric_open,
			reactions_set,
			w_init_path,
			wind_shield_uids,
			terrain_changes,
			parked_positions,
			cur_phase_parity,
			pp_map_mv,
			true,
			true,
			track_vfx
		)
		var p_final_walk: Vector2i = w_res["pos"] as Vector2i
		if is_squad_mode:
			squad_map[poke] = p_final_walk

		var next_state_walk: Dictionary = {
			"player_pos": p_final_walk,
			"active_pokemon": poke,
			"crates": _clone_crates(cur_crates),
			"terrain_overrides": overrides,
			"energized_coils": cur_energized.duplicate(),
			"squirtle_puddles": cur_puddles.duplicate(),
			"squad_positions": squad_map,
			"skill_pp": pp_map_mv,
			"phase_parity": next_parity,
		}
		if not track_vfx:
			return {"ok": true, "state": next_state_walk, "cost": 1, "reactions": reactions_set}

		var ev_walk: Dictionary = _build_success_event(
			"move", "", poke, dir_vec, true, false, false,
			w_res, false, bool(w_res["surfed"]),
			crate_moves, beam_segments, conducted_cells, prism_hits,
			terrain_changes, ignited_uids, extinguished_uids, wind_shield_uids,
			reactions_set
		)
		return {"ok": true, "state": next_state_walk, "event": ev_walk}

	# 3. SKILL CAST ("SU", "SD", "SL", "SR", cost = 1)
	if token.length() == 2 and token.begins_with("S"):
		var s_dir: Vector2i = _char_to_dir(token.substr(1, 1))
		if s_dir == Vector2i.ZERO:
			return {"ok": false, "fail_reason": "invalid_skill_dir"}

		var pp_map_sk: Dictionary = cur_pp.duplicate() if has_pp_limit else {}
		if has_pp_limit:
			var cur_poke_pp: int = int(pp_map_sk.get(poke, 99))
			if cur_poke_pp <= 0:
				return {"ok": false, "fail_reason": "no_pp"}
			pp_map_sk[poke] = cur_poke_pp - 1

		# --- PIKACHU ("0025"): 十万伏特 ---
		if poke == POKE_PIKACHU:
			var new_energized: Dictionary = cur_energized.duplicate()
			var bolt_ok: bool = _cast_pikachu_bolt(
				p_pos,
				s_dir,
				crate_map,
				overrides,
				new_energized,
				reactions_set,
				beam_segments,
				conducted_cells,
				prism_hits,
				parked_positions,
				cur_phase_parity,
				track_vfx
			)
			if not bolt_ok:
				return {"ok": false, "fail_reason": "no_coil_energized"}
			var next_state_pika: Dictionary = {
				"player_pos": p_pos,
				"active_pokemon": poke,
				"crates": _clone_crates(cur_crates),
				"terrain_overrides": cur_overrides.duplicate(),
				"energized_coils": new_energized,
				"squirtle_puddles": cur_puddles.duplicate(),
				"squad_positions": squad_map,
				"skill_pp": pp_map_sk,
				"phase_parity": next_parity,
			}
			if not track_vfx:
				return {"ok": true, "state": next_state_pika, "cost": 1, "reactions": reactions_set}
			var ev_pika: Dictionary = _build_success_event(
				"skill", POKE_PIKACHU, poke, s_dir, false, false, true,
				_empty_player_motion(p_pos), false, false,
				crate_moves, beam_segments, conducted_cells, prism_hits,
				terrain_changes, ignited_uids, extinguished_uids, wind_shield_uids,
				reactions_set
			)
			return {"ok": true, "state": next_state_pika, "event": ev_pika}

		# --- CHARMANDER ("0004"): 喷射火焰 ---
		if poke == POKE_CHARMANDER:
			var visited_prisms_f: Dictionary = {}
			var changed_f: bool = _apply_fire_beam(
				p_pos,
				s_dir,
				2,
				visited_prisms_f,
				p_pos,
				crate_map,
				overrides,
				electric_open,
				reactions_set,
				beam_segments,
				prism_hits,
				terrain_changes,
				crate_moves,
				ignited_uids,
				parked_positions,
				cur_phase_parity,
				track_vfx
			)
			if not changed_f:
				return {"ok": false, "fail_reason": "no_fire_target"}
			var next_state_char: Dictionary = {
				"player_pos": p_pos,
				"active_pokemon": poke,
				"crates": _pos_map_to_crates(crate_map),
				"terrain_overrides": overrides,
				"energized_coils": cur_energized.duplicate(),
				"squirtle_puddles": cur_puddles.duplicate(),
				"squad_positions": squad_map,
				"skill_pp": pp_map_sk,
				"phase_parity": next_parity,
			}
			if not track_vfx:
				return {"ok": true, "state": next_state_char, "cost": 1, "reactions": reactions_set}
			var ev_char: Dictionary = _build_success_event(
				"skill", POKE_CHARMANDER, poke, s_dir, false, false, true,
				_empty_player_motion(p_pos), false, false,
				crate_moves, beam_segments, conducted_cells, prism_hits,
				terrain_changes, ignited_uids, extinguished_uids, wind_shield_uids,
				reactions_set
			)
			return {"ok": true, "state": next_state_char, "event": ev_char}

		# --- BULBASAUR ("0001"): 藤鞭牵引 (Light Crates OR Parked Teammates) ---
		if poke == POKE_BULBASAUR:
			var front: Vector2i = p_pos + s_dir
			var d2: Vector2i = p_pos + s_dir * 2
			var d3: Vector2i = p_pos + s_dir * 3
			if not is_in_bounds(front) or not is_in_bounds(d2):
				return {"ok": false, "fail_reason": "out_of_bounds"}
			if crate_map.has(front) or parked_positions.has(front):
				return {"ok": false, "fail_reason": "front_occupied"}

			var fire_open_b: bool = _is_fire_open_in(overrides)
			var ft: String = _eff_tile(front, overrides)
			var d2t: String = _eff_tile(d2, overrides)

			var target: Vector2i = INVALID_POS
			var target_is_teammate: bool = false
			var target_pid: String = ""

			if crate_map.has(d2):
				var c_d2: Dictionary = crate_map[d2] as Dictionary
				if _is_light_crate(str(c_d2["kind"])):
					target = d2
				else:
					return {"ok": false, "fail_reason": "heavy_metal_cannot_pull"}
			elif parked_positions.has(d2):
				target = d2
				target_is_teammate = true
				target_pid = str(parked_positions[d2])
			else:
				if (
					d2t == " " or d2t == "#" or d2t == "T" or d2t == "L"
					or d2t == "E" or d2t == "a" or d2t == "A" or LEDGE_DIRS.has(d2t)
				):
					return {"ok": false, "fail_reason": "line_blocked"}
				if d2t == "C" and not electric_open:
					return {"ok": false, "fail_reason": "line_blocked"}
				if d2t == "R" and not fire_open_b:
					return {"ok": false, "fail_reason": "line_blocked"}
				if _is_phase_gate_closed(d2t, cur_phase_parity):
					return {"ok": false, "fail_reason": "line_blocked"}
				if not is_in_bounds(d3):
					return {"ok": false, "fail_reason": "no_pull_target"}
				if crate_map.has(d3):
					var c_d3: Dictionary = crate_map[d3] as Dictionary
					if _is_light_crate(str(c_d3["kind"])):
						target = d3
					else:
						return {"ok": false, "fail_reason": "heavy_metal_cannot_pull"}
				elif parked_positions.has(d3):
					target = d3
					target_is_teammate = true
					target_pid = str(parked_positions[d3])
				else:
					return {"ok": false, "fail_reason": "no_pull_target"}

			if target_is_teammate:
				var other_parked: Dictionary = parked_positions.duplicate()
				other_parked.erase(target)
				var other_squad: Dictionary = other_parked.duplicate()
				other_squad[p_pos] = poke
				var p_open_mid: bool = _is_pressure_open_in(p_pos, crate_map, other_parked)
				if target == d3 and d2t == "D" and not p_open_mid:
					return {"ok": false, "fail_reason": "gate_closed"}
				var p_open_front: bool = _is_pressure_open_in(front, crate_map, other_squad)
				if not _can_player_enter(
					front, target_pid, crate_map, overrides,
					p_open_front, electric_open, fire_open_b,
					other_squad, cur_phase_parity
				):
					return {"ok": false, "fail_reason": "front_blocked"}

				if target == d3 and (d2t == "(" or d2t == ")"):
					reactions_set["phase_gate_sync"] = true
				_crack_if_thin_ice(target, overrides, reactions_set, terrain_changes, track_vfx)
				reactions_set["vine_pull_teammate"] = true
				if track_vfx:
					beam_segments.append({"from": p_pos, "to": target, "element": "vine"})

				var tm_init_path: Array[Vector2i] = []
				if track_vfx:
					if target == d3:
						tm_init_path.append(d3)
						tm_init_path.append(d2)
						tm_init_path.append(front)
					else:
						tm_init_path.append(d2)
						tm_init_path.append(front)

				var tm_res: Dictionary = _resolve_player_motion(
					front,
					target_pid,
					-s_dir,
					crate_map,
					overrides,
					electric_open,
					reactions_set,
					tm_init_path,
					wind_shield_uids,
					terrain_changes,
					other_squad,
					cur_phase_parity,
					pp_map_sk,
					false,
					false,
					track_vfx
				)
				var t_final: Vector2i = tm_res["pos"] as Vector2i
				squad_map[target_pid] = t_final

				var next_state_bt: Dictionary = {
					"player_pos": p_pos,
					"active_pokemon": poke,
					"crates": _clone_crates(cur_crates),
					"terrain_overrides": overrides,
					"energized_coils": cur_energized.duplicate(),
					"squirtle_puddles": cur_puddles.duplicate(),
					"squad_positions": squad_map,
					"skill_pp": pp_map_sk,
					"phase_parity": next_parity,
				}
				if not track_vfx:
					return {"ok": true, "state": next_state_bt, "cost": 1, "reactions": reactions_set}

				var tm_moves: Array[Dictionary] = [{
					"pid": target_pid,
					"from_pos": target,
					"to_pos": t_final,
					"path": tm_res["path"] as Array[Vector2i],
					"warped": bool(tm_res["warped"]),
					"warp_from": tm_res["warp_from"] as Vector2i,
					"warp_to": tm_res["warp_to"] as Vector2i,
					"pulled": true,
					"swapped": false,
					"ate_berry": bool(tm_res["ate_berry"]),
				}]
				var bt_fx: Dictionary = {"teammate_moves": tm_moves}
				if bool(tm_res["ate_berry"]):
					bt_fx["ate_berry"] = true
					bt_fx["berry_pos"] = tm_res["berry_pos"] as Vector2i
					bt_fx["berry_pid"] = str(tm_res["berry_pid"])

				var ev_bt: Dictionary = _build_success_event(
					"skill", POKE_BULBASAUR, poke, s_dir, false, false, true,
					_empty_player_motion(p_pos), false, false,
					crate_moves, beam_segments, conducted_cells, prism_hits,
					terrain_changes, ignited_uids, extinguished_uids, wind_shield_uids,
					reactions_set, bt_fx
				)
				return {"ok": true, "state": next_state_bt, "event": ev_bt}

			# Crate vine pull
			if (
				ft == " " or ft == "#" or ft == "W" or ft == "T" or ft == "L"
				or ft == "E" or ft == "a" or ft == "A" or LEDGE_DIRS.has(ft)
			):
				return {"ok": false, "fail_reason": "front_blocked"}
			if ft == "C" and not electric_open:
				return {"ok": false, "fail_reason": "front_blocked"}
			if ft == "R" and not fire_open_b:
				return {"ok": false, "fail_reason": "front_blocked"}
			if _is_phase_gate_closed(ft, cur_phase_parity):
				return {"ok": false, "fail_reason": "front_blocked"}

			var other_map_b: Dictionary = crate_map.duplicate()
			var target_crate: Dictionary = other_map_b[target] as Dictionary
			other_map_b.erase(target)
			var p_open_b: bool = _is_pressure_open_in(p_pos, other_map_b, parked_positions)
			if ft == "D" and not p_open_b:
				return {"ok": false, "fail_reason": "gate_closed"}
			if target == d3 and d2t == "D" and not p_open_b:
				return {"ok": false, "fail_reason": "gate_closed"}

			if target == d3 and d2t == "D" and _has_parked_on_plate(parked_positions):
				reactions_set["teammate_plate"] = true
			if target == d3 and (d2t == "(" or d2t == ")"):
				reactions_set["phase_gate_sync"] = true

			_crack_if_thin_ice(target, overrides, reactions_set, terrain_changes, track_vfx)
			reactions_set["vine_pull"] = true
			if track_vfx:
				beam_segments.append({"from": p_pos, "to": target, "element": "vine"})

			var vine_init_path: Array[Vector2i] = []
			if track_vfx:
				if target == d3:
					vine_init_path.append(d3)
					vine_init_path.append(d2)
					vine_init_path.append(front)
				else:
					vine_init_path.append(d2)
					vine_init_path.append(front)

			var b_res: Dictionary = _resolve_crate_motion(
				front,
				int(target_crate["uid"]),
				str(target_crate["kind"]),
				bool(target_crate["ignited"]),
				target,
				-s_dir,
				p_pos,
				other_map_b,
				overrides,
				electric_open,
				reactions_set,
				false,  # Held by vine on 'I'; resolves wind/warp/torch
				vine_init_path,
				terrain_changes,
				wind_shield_uids,
				parked_positions,
				cur_phase_parity,
				track_vfx
			)
			if track_vfx:
				crate_moves.append(b_res["move_info"] as Dictionary)

			var new_map_b: Dictionary = other_map_b.duplicate()
			if not bool(b_res["consumed"]):
				var fc_b: Dictionary = b_res["crate"] as Dictionary
				new_map_b[fc_b["pos"] as Vector2i] = fc_b

			var next_state_bulba: Dictionary = {
				"player_pos": p_pos,
				"active_pokemon": poke,
				"crates": _pos_map_to_crates(new_map_b),
				"terrain_overrides": overrides,
				"energized_coils": cur_energized.duplicate(),
				"squirtle_puddles": cur_puddles.duplicate(),
				"squad_positions": squad_map,
				"skill_pp": pp_map_sk,
				"phase_parity": next_parity,
			}
			if not track_vfx:
				return {"ok": true, "state": next_state_bulba, "cost": 1, "reactions": reactions_set}
			var ev_bulba: Dictionary = _build_success_event(
				"skill", POKE_BULBASAUR, poke, s_dir, false, false, true,
				_empty_player_motion(p_pos), false, false,
				crate_moves, beam_segments, conducted_cells, prism_hits,
				terrain_changes, ignited_uids, extinguished_uids, wind_shield_uids,
				reactions_set
			)
			return {"ok": true, "state": next_state_bulba, "event": ev_bulba}

		# --- SQUIRTLE ("0007"): 水枪 ---
		if poke == POKE_SQUIRTLE:
			var visited_prisms_w: Dictionary = {}
			var puddles_list: Array[Vector2i] = []
			for pv: Variant in cur_puddles:
				puddles_list.append(pv as Vector2i)
			var changed_w: bool = _apply_water_beam(
				p_pos,
				s_dir,
				2,
				visited_prisms_w,
				p_pos,
				crate_map,
				overrides,
				puddles_list,
				electric_open,
				reactions_set,
				beam_segments,
				prism_hits,
				terrain_changes,
				extinguished_uids,
				parked_positions,
				cur_phase_parity,
				track_vfx
			)
			if not changed_w:
				return {"ok": false, "fail_reason": "no_water_target"}
			var next_state_sq: Dictionary = {
				"player_pos": p_pos,
				"active_pokemon": poke,
				"crates": _pos_map_to_crates(crate_map),
				"terrain_overrides": overrides,
				"energized_coils": cur_energized.duplicate(),
				"squirtle_puddles": puddles_list,
				"squad_positions": squad_map,
				"skill_pp": pp_map_sk,
				"phase_parity": next_parity,
			}
			if not track_vfx:
				return {"ok": true, "state": next_state_sq, "cost": 1, "reactions": reactions_set}
			var ev_sq: Dictionary = _build_success_event(
				"skill", POKE_SQUIRTLE, poke, s_dir, false, false, true,
				_empty_player_motion(p_pos), false, false,
				crate_moves, beam_segments, conducted_cells, prism_hits,
				terrain_changes, ignited_uids, extinguished_uids, wind_shield_uids,
				reactions_set
			)
			return {"ok": true, "state": next_state_sq, "event": ev_sq}

		# --- EEVEE ("0133"): 电光一闪 ---
		if poke == POKE_EEVEE:
			var mid: Vector2i = p_pos + s_dir
			var land: Vector2i = p_pos + s_dir * 2
			if not is_in_bounds(mid) or not is_in_bounds(land):
				return {"ok": false, "fail_reason": "out_of_bounds"}
			var mid_t: String = _eff_tile(mid, overrides)
			var over_teammate: bool = parked_positions.has(mid)
			var over_classic: bool = crate_map.has(mid) or mid_t == "W" or mid_t == "L"
			if not (over_teammate or over_classic):
				return {"ok": false, "fail_reason": "nothing_to_vault"}

			var p_open_e: bool = _is_pressure_open_in(land, crate_map, parked_positions)
			var fire_open_e: bool = _is_fire_open_in(overrides)
			if not _can_player_enter(
				land, POKE_EEVEE, crate_map, overrides,
				p_open_e, electric_open, fire_open_e,
				parked_positions, cur_phase_parity
			):
				return {"ok": false, "fail_reason": "landing_blocked"}

			_crack_if_thin_ice(p_pos, overrides, reactions_set, terrain_changes, track_vfx)
			reactions_set["eevee_vault_teammate" if over_teammate else "eevee_vault"] = true

			var e_init_path: Array[Vector2i] = []
			if track_vfx:
				e_init_path.append(p_pos)
				e_init_path.append(land)
			var e_res: Dictionary = _resolve_player_motion(
				land,
				POKE_EEVEE,
				s_dir,
				crate_map,
				overrides,
				electric_open,
				reactions_set,
				e_init_path,
				wind_shield_uids,
				terrain_changes,
				parked_positions,
				cur_phase_parity,
				pp_map_sk,
				true,
				true,
				track_vfx
			)
			var p_final_eevee: Vector2i = e_res["pos"] as Vector2i
			if is_squad_mode:
				squad_map[POKE_EEVEE] = p_final_eevee

			var next_state_eevee: Dictionary = {
				"player_pos": p_final_eevee,
				"active_pokemon": poke,
				"crates": _clone_crates(cur_crates),
				"terrain_overrides": overrides,
				"energized_coils": cur_energized.duplicate(),
				"squirtle_puddles": cur_puddles.duplicate(),
				"squad_positions": squad_map,
				"skill_pp": pp_map_sk,
				"phase_parity": next_parity,
			}
			if not track_vfx:
				return {"ok": true, "state": next_state_eevee, "cost": 1, "reactions": reactions_set}
			var ev_eevee: Dictionary = _build_success_event(
				"skill", POKE_EEVEE, poke, s_dir, true, false, true,
				e_res, true, bool(e_res["surfed"]),
				crate_moves, beam_segments, conducted_cells, prism_hits,
				terrain_changes, ignited_uids, extinguished_uids, wind_shield_uids,
				reactions_set
			)
			return {"ok": true, "state": next_state_eevee, "event": ev_eevee}

		# --- MACHOP ("0066"): 怪力双推 (Double Shove / Power Launch) ---
		if poke == POKE_MACHOP:
			var p1: Vector2i = p_pos + s_dir
			var p2: Vector2i = p_pos + s_dir * 2
			var p3: Vector2i = p_pos + s_dir * 3
			if not crate_map.has(p1):
				return {"ok": false, "fail_reason": "no_crate_ahead"}
			if not is_in_bounds(p2) or not is_in_bounds(p3):
				return {"ok": false, "fail_reason": "out_of_bounds"}

			var c1: Dictionary = crate_map[p1] as Dictionary
			var c1_uid: int = int(c1["uid"])
			var c1_kind: String = str(c1["kind"])
			var c1_ignited: bool = bool(c1["ignited"])
			var fire_open_m: bool = _is_fire_open_in(overrides)

			# Case A: Double Shove (p1 and p2 both hold crates)
			if crate_map.has(p2):
				var c2: Dictionary = crate_map[p2] as Dictionary
				var c2_uid: int = int(c2["uid"])
				var c2_kind: String = str(c2["kind"])
				var c2_ignited: bool = bool(c2["ignited"])

				var rest_map: Dictionary = crate_map.duplicate()
				rest_map.erase(p1)
				rest_map.erase(p2)

				var rest_plus_p2: Dictionary = rest_map.duplicate()
				rest_plus_p2[p2] = c1

				var p_open_m: bool = _is_pressure_open_in(p1, rest_plus_p2, parked_positions)
				if not _can_crate_enter(
					p2, c1_kind, rest_map, overrides,
					p_open_m, electric_open, fire_open_m, INVALID_POS,
					parked_positions, cur_phase_parity
				):
					return {"ok": false, "fail_reason": "double_shove_blocked"}
				if not _can_crate_enter(
					p3, c2_kind, rest_plus_p2, overrides,
					p_open_m, electric_open, fire_open_m, INVALID_POS,
					parked_positions, cur_phase_parity
				):
					return {"ok": false, "fail_reason": "double_shove_blocked"}

				_crack_if_thin_ice(p_pos, overrides, reactions_set, terrain_changes, track_vfx)
				reactions_set["machop_double_shove"] = true

				# Resolve front crate c2 entering p3
				var c2_init_path: Array[Vector2i] = []
				if track_vfx:
					c2_init_path.append(p2)
					c2_init_path.append(p3)
				var c2_res: Dictionary = _resolve_crate_motion(
					p3,
					c2_uid,
					c2_kind,
					c2_ignited,
					p2,
					s_dir,
					p1,
					rest_plus_p2,
					overrides,
					electric_open,
					reactions_set,
					true,
					c2_init_path,
					terrain_changes,
					wind_shield_uids,
					parked_positions,
					cur_phase_parity,
					track_vfx
				)
				if track_vfx:
					crate_moves.append(c2_res["move_info"] as Dictionary)

				# Resolve back crate c1 entering p2
				var other_for_c1: Dictionary = rest_map.duplicate()
				if not bool(c2_res["consumed"]):
					var fc2: Dictionary = c2_res["crate"] as Dictionary
					other_for_c1[fc2["pos"] as Vector2i] = fc2

				var c1_init_path: Array[Vector2i] = []
				if track_vfx:
					c1_init_path.append(p1)
					c1_init_path.append(p2)
				var c1_res: Dictionary = _resolve_crate_motion(
					p2,
					c1_uid,
					c1_kind,
					c1_ignited,
					p1,
					s_dir,
					p1,
					other_for_c1,
					overrides,
					electric_open,
					reactions_set,
					true,
					c1_init_path,
					terrain_changes,
					wind_shield_uids,
					parked_positions,
					cur_phase_parity,
					track_vfx
				)
				if track_vfx:
					crate_moves.append(c1_res["move_info"] as Dictionary)

				var new_map_ma: Dictionary = other_for_c1.duplicate()
				if not bool(c1_res["consumed"]):
					var fc1: Dictionary = c1_res["crate"] as Dictionary
					new_map_ma[fc1["pos"] as Vector2i] = fc1

				var mp_init_path: Array[Vector2i] = []
				if track_vfx:
					mp_init_path.append(p_pos)
					mp_init_path.append(p1)
				var mp_res: Dictionary = _resolve_player_motion(
					p1,
					POKE_MACHOP,
					s_dir,
					new_map_ma,
					overrides,
					electric_open,
					reactions_set,
					mp_init_path,
					wind_shield_uids,
					terrain_changes,
					parked_positions,
					cur_phase_parity,
					pp_map_sk,
					true,
					true,
					track_vfx
				)
				var p_final_ma: Vector2i = mp_res["pos"] as Vector2i
				if is_squad_mode:
					squad_map[POKE_MACHOP] = p_final_ma

				var next_state_ma: Dictionary = {
					"player_pos": p_final_ma,
					"active_pokemon": poke,
					"crates": _pos_map_to_crates(new_map_ma),
					"terrain_overrides": overrides,
					"energized_coils": cur_energized.duplicate(),
					"squirtle_puddles": cur_puddles.duplicate(),
					"squad_positions": squad_map,
					"skill_pp": pp_map_sk,
					"phase_parity": next_parity,
				}
				if not track_vfx:
					return {"ok": true, "state": next_state_ma, "cost": 1, "reactions": reactions_set}
				var ev_ma: Dictionary = _build_success_event(
					"skill", POKE_MACHOP, poke, s_dir, true, true, true,
					mp_res, false, bool(mp_res["surfed"]),
					crate_moves, beam_segments, conducted_cells, prism_hits,
					terrain_changes, ignited_uids, extinguished_uids, wind_shield_uids,
					reactions_set
				)
				return {"ok": true, "state": next_state_ma, "event": ev_ma}

			# Case B: Power Launch 1 crate forward 2 tiles cleanly over unobstructed p2
			if parked_positions.has(p2):
				return {"ok": false, "fail_reason": "launch_path_blocked"}

			var other_map_mb: Dictionary = crate_map.duplicate()
			other_map_mb.erase(p1)
			var p_open_mb: bool = _is_pressure_open_in(p1, other_map_mb, parked_positions)

			var t2: String = _eff_tile(p2, overrides)
			if (
				t2 == " " or t2 == "#" or t2 == "W" or t2 == "T" or t2 == "L"
				or t2 == "E" or t2 == "a" or t2 == "A"
				or t2 == "1" or t2 == "2" or t2 == "3" or t2 == "4"
				or LEDGE_DIRS.has(t2)
			):
				return {"ok": false, "fail_reason": "launch_path_blocked"}
			if t2 == "C" and not electric_open:
				return {"ok": false, "fail_reason": "launch_path_blocked"}
			if t2 == "R" and not fire_open_m:
				return {"ok": false, "fail_reason": "launch_path_blocked"}
			if t2 == "D" and not p_open_mb:
				return {"ok": false, "fail_reason": "launch_path_blocked"}
			if _is_phase_gate_closed(t2, cur_phase_parity):
				return {"ok": false, "fail_reason": "launch_path_blocked"}

			if not _can_crate_enter(
				p3, c1_kind, other_map_mb, overrides,
				p_open_mb, electric_open, fire_open_m, INVALID_POS,
				parked_positions, cur_phase_parity
			):
				return {"ok": false, "fail_reason": "launch_landing_blocked"}

			if t2 == "D" and _has_parked_on_plate(parked_positions):
				reactions_set["teammate_plate"] = true
			if t2 == "(" or t2 == ")":
				reactions_set["phase_gate_sync"] = true

			_crack_if_thin_ice(p_pos, overrides, reactions_set, terrain_changes, track_vfx)
			reactions_set["machop_power_launch"] = true
			var launch_init_path: Array[Vector2i] = []
			if track_vfx:
				launch_init_path.append(p1)
				launch_init_path.append(p2)
				launch_init_path.append(p3)
			var lc_res: Dictionary = _resolve_crate_motion(
				p3,
				c1_uid,
				c1_kind,
				c1_ignited,
				p1,
				s_dir,
				p1,
				other_map_mb,
				overrides,
				electric_open,
				reactions_set,
				true,
				launch_init_path,
				terrain_changes,
				wind_shield_uids,
				parked_positions,
				cur_phase_parity,
				track_vfx
			)
			if track_vfx:
				crate_moves.append(lc_res["move_info"] as Dictionary)

			var new_map_mb: Dictionary = other_map_mb.duplicate()
			if not bool(lc_res["consumed"]):
				var flc: Dictionary = lc_res["crate"] as Dictionary
				new_map_mb[flc["pos"] as Vector2i] = flc

			var lmp_init_path: Array[Vector2i] = []
			if track_vfx:
				lmp_init_path.append(p_pos)
				lmp_init_path.append(p1)
			var lmp_res: Dictionary = _resolve_player_motion(
				p1,
				POKE_MACHOP,
				s_dir,
				new_map_mb,
				overrides,
				electric_open,
				reactions_set,
				lmp_init_path,
				wind_shield_uids,
				terrain_changes,
				parked_positions,
				cur_phase_parity,
				pp_map_sk,
				true,
				true,
				track_vfx
			)
			var p_final_mb: Vector2i = lmp_res["pos"] as Vector2i
			if is_squad_mode:
				squad_map[POKE_MACHOP] = p_final_mb

			var next_state_mb: Dictionary = {
				"player_pos": p_final_mb,
				"active_pokemon": poke,
				"crates": _pos_map_to_crates(new_map_mb),
				"terrain_overrides": overrides,
				"energized_coils": cur_energized.duplicate(),
				"squirtle_puddles": cur_puddles.duplicate(),
				"squad_positions": squad_map,
				"skill_pp": pp_map_sk,
				"phase_parity": next_parity,
			}
			if not track_vfx:
				return {"ok": true, "state": next_state_mb, "cost": 1, "reactions": reactions_set}
			var ev_mb: Dictionary = _build_success_event(
				"skill", POKE_MACHOP, poke, s_dir, true, true, true,
				lmp_res, false, bool(lmp_res["surfed"]),
				crate_moves, beam_segments, conducted_cells, prism_hits,
				terrain_changes, ignited_uids, extinguished_uids, wind_shield_uids,
				reactions_set
			)
			return {"ok": true, "state": next_state_mb, "event": ev_mb}

		# --- GENGAR ("0094"): 暗影穿行 ---
		if poke == POKE_GENGAR:
			return _skill_gengar(
				p_pos, s_dir, cur_crates, crate_map, overrides,
				cur_energized, cur_puddles, squad_map, parked_positions,
				electric_open, reactions_set, pp_map_sk,
				cur_phase_parity, next_parity,
				crate_moves, beam_segments, conducted_cells, prism_hits,
				terrain_changes, ignited_uids, extinguished_uids, wind_shield_uids,
				track_vfx
			)

		# --- LUCARIO ("0448"): 波导弹 ---
		if poke == POKE_LUCARIO:
			return _skill_lucario(
				p_pos, s_dir, crate_map, overrides,
				cur_energized, cur_puddles, squad_map, parked_positions,
				electric_open, reactions_set, pp_map_sk,
				cur_phase_parity, next_parity,
				crate_moves, beam_segments, conducted_cells, prism_hits,
				terrain_changes, ignited_uids, extinguished_uids, wind_shield_uids,
				track_vfx
			)

		# --- MEW ("0151"): 念力互换 ---
		if poke == POKE_MEW:
			return _skill_mew(
				p_pos, s_dir, cur_crates, crate_map, overrides,
				cur_energized, cur_puddles, squad_map, parked_positions,
				electric_open, reactions_set, pp_map_sk,
				cur_phase_parity, next_parity,
				crate_moves, beam_segments, conducted_cells, prism_hits,
				terrain_changes, ignited_uids, extinguished_uids, wind_shield_uids,
				track_vfx
			)

		# --- GLACEON ("0471"): 急冻光线 ---
		if poke == POKE_GLACEON:
			return _skill_glaceon(
				p_pos, s_dir, crate_map, overrides,
				cur_energized, cur_puddles, squad_map, parked_positions,
				electric_open, reactions_set, pp_map_sk,
				cur_phase_parity, next_parity,
				crate_moves, beam_segments, conducted_cells, prism_hits,
				terrain_changes, ignited_uids, extinguished_uids, wind_shield_uids,
				track_vfx
			)

	return {"ok": false, "fail_reason": "unknown_action"}


# ---------------------------------------------------------------------------
# V3.0 Expanded Roster Skill Helpers (Gengar, Lucario, Mew, Glaceon)
# ---------------------------------------------------------------------------

func _skill_gengar(
	p_pos: Vector2i,
	s_dir: Vector2i,
	cur_crates: Array,
	crate_map: Dictionary,
	overrides: Dictionary,
	cur_energized: Dictionary,
	cur_puddles: Array,
	squad_map: Dictionary,
	parked_positions: Dictionary,
	electric_open: bool,
	reactions_set: Dictionary,
	pp_map_sk: Dictionary,
	cur_phase_parity: int,
	next_parity: int,
	crate_moves: Array[Dictionary],
	beam_segments: Array[Dictionary],
	conducted_cells: Array[Vector2i],
	prism_hits: Array[Vector2i],
	terrain_changes: Array[Dictionary],
	ignited_uids: Array[int],
	extinguished_uids: Array[int],
	wind_shield_uids: Array[int],
	track_vfx: bool
) -> Dictionary:
	var p1: Vector2i = p_pos + s_dir
	var p2: Vector2i = p_pos + s_dir * 2
	if not is_in_bounds(p1) or not is_in_bounds(p2):
		return {"ok": false, "fail_reason": "out_of_bounds"}

	var t1: String = _eff_tile(p1, overrides)
	if t1 == " ":
		return {"ok": false, "fail_reason": "cannot_phase_void"}

	var fire_open: bool = _is_fire_open_in(overrides)
	var p_open_p1: bool = _is_pressure_open_in(p_pos, crate_map, parked_positions)
	var is_closed_gate: bool = (
		(t1 == "C" and not electric_open)
		or (t1 == "R" and not fire_open)
		or (t1 == "D" and not p_open_p1)
		or _is_phase_gate_closed(t1, cur_phase_parity)
	)
	var is_phaseable: bool = (
		(t1 == "#" or t1 == "T" or t1 == "E" or t1 == "a" or t1 == "A")
		or LEDGE_DIRS.has(t1)
		or is_closed_gate
		or crate_map.has(p1)
		or parked_positions.has(p1)
	)
	if not is_phaseable:
		return {"ok": false, "fail_reason": "nothing_to_phase"}

	var p_open_p2: bool = _is_pressure_open_in(p2, crate_map, parked_positions)
	if not _can_player_enter(
		p2, POKE_GENGAR, crate_map, overrides,
		p_open_p2, electric_open, fire_open,
		parked_positions, cur_phase_parity
	):
		return {"ok": false, "fail_reason": "landing_blocked"}

	_crack_if_thin_ice(p_pos, overrides, reactions_set, terrain_changes, track_vfx)
	reactions_set["gengar_shadow_phase"] = true

	var g_init_path: Array[Vector2i] = []
	if track_vfx:
		g_init_path.append(p_pos)
		g_init_path.append(p2)
	var g_res: Dictionary = _resolve_player_motion(
		p2,
		POKE_GENGAR,
		s_dir,
		crate_map,
		overrides,
		electric_open,
		reactions_set,
		g_init_path,
		wind_shield_uids,
		terrain_changes,
		parked_positions,
		cur_phase_parity,
		pp_map_sk,
		true,
		true,
		track_vfx
	)
	var p_final: Vector2i = g_res["pos"] as Vector2i
	if is_squad_mode:
		squad_map[POKE_GENGAR] = p_final

	var next_state: Dictionary = {
		"player_pos": p_final,
		"active_pokemon": POKE_GENGAR,
		"crates": _clone_crates(cur_crates),
		"terrain_overrides": overrides,
		"energized_coils": cur_energized.duplicate(),
		"squirtle_puddles": cur_puddles.duplicate(),
		"squad_positions": squad_map,
		"skill_pp": pp_map_sk,
		"phase_parity": next_parity,
	}
	if not track_vfx:
		return {"ok": true, "state": next_state, "cost": 1, "reactions": reactions_set}

	var ev: Dictionary = _build_success_event(
		"skill", POKE_GENGAR, POKE_GENGAR, s_dir, true, false, true,
		g_res, false, bool(g_res["surfed"]),
		crate_moves, beam_segments, conducted_cells, prism_hits,
		terrain_changes, ignited_uids, extinguished_uids, wind_shield_uids,
		reactions_set,
		{"player_phased": true}
	)
	return {"ok": true, "state": next_state, "event": ev}


func _skill_lucario(
	p_pos: Vector2i,
	s_dir: Vector2i,
	crate_map: Dictionary,
	overrides: Dictionary,
	cur_energized: Dictionary,
	cur_puddles: Array,
	squad_map: Dictionary,
	parked_positions: Dictionary,
	electric_open: bool,
	reactions_set: Dictionary,
	pp_map_sk: Dictionary,
	cur_phase_parity: int,
	next_parity: int,
	crate_moves: Array[Dictionary],
	beam_segments: Array[Dictionary],
	conducted_cells: Array[Vector2i],
	prism_hits: Array[Vector2i],
	terrain_changes: Array[Dictionary],
	ignited_uids: Array[int],
	extinguished_uids: Array[int],
	wind_shield_uids: Array[int],
	track_vfx: bool
) -> Dictionary:
	var fire_open: bool = _is_fire_open_in(overrides)
	var p_open_ray: bool = _is_pressure_open_in(p_pos, crate_map, parked_positions)

	var target_pos: Vector2i = INVALID_POS
	for dist: int in range(1, 5):
		var pos: Vector2i = p_pos + s_dir * dist
		if not is_in_bounds(pos):
			break
		var t: String = _eff_tile(pos, overrides)
		if t == " " or t == "#" or t == "T" or t == "E" or t == "a" or t == "A":
			break
		if t == "C" and not electric_open:
			break
		if t == "R" and not fire_open:
			break
		if t == "D" and not p_open_ray:
			break
		if _is_phase_gate_closed(t, cur_phase_parity):
			break
		if crate_map.has(pos):
			target_pos = pos
			break

	if target_pos == INVALID_POS:
		return {"ok": false, "fail_reason": "no_crate_in_range"}

	var target_crate: Dictionary = crate_map[target_pos] as Dictionary
	var cuid: int = int(target_crate["uid"])
	var ckind: String = str(target_crate["kind"])
	var cignited: bool = bool(target_crate["ignited"])

	var next_pos: Vector2i = target_pos + s_dir
	var other_crate_map: Dictionary = crate_map.duplicate()
	other_crate_map.erase(target_pos)
	var p_open_push: bool = _is_pressure_open_in(p_pos, other_crate_map, parked_positions)

	if not _can_crate_enter(
		next_pos, ckind, other_crate_map, overrides,
		p_open_push, electric_open, fire_open, p_pos,
		parked_positions, cur_phase_parity
	):
		return {"ok": false, "fail_reason": "crate_blocked"}

	_crack_if_thin_ice(target_pos, overrides, reactions_set, terrain_changes, track_vfx)
	reactions_set["lucario_aura_push"] = true
	if track_vfx:
		beam_segments.append({"from": p_pos, "to": target_pos, "element": "aura"})

	var c_init_path: Array[Vector2i] = []
	if track_vfx:
		c_init_path.append(target_pos)
		c_init_path.append(next_pos)
	var c_res: Dictionary = _resolve_crate_motion(
		next_pos,
		cuid,
		ckind,
		cignited,
		target_pos,
		s_dir,
		p_pos,
		other_crate_map,
		overrides,
		electric_open,
		reactions_set,
		true,
		c_init_path,
		terrain_changes,
		wind_shield_uids,
		parked_positions,
		cur_phase_parity,
		track_vfx
	)
	if track_vfx:
		crate_moves.append(c_res["move_info"] as Dictionary)

	var new_crate_map: Dictionary = other_crate_map.duplicate()
	if not bool(c_res["consumed"]):
		var final_c: Dictionary = c_res["crate"] as Dictionary
		new_crate_map[final_c["pos"] as Vector2i] = final_c

	var next_state: Dictionary = {
		"player_pos": p_pos,
		"active_pokemon": POKE_LUCARIO,
		"crates": _pos_map_to_crates(new_crate_map),
		"terrain_overrides": overrides,
		"energized_coils": cur_energized.duplicate(),
		"squirtle_puddles": cur_puddles.duplicate(),
		"squad_positions": squad_map,
		"skill_pp": pp_map_sk,
		"phase_parity": next_parity,
	}
	if not track_vfx:
		return {"ok": true, "state": next_state, "cost": 1, "reactions": reactions_set}

	var ev: Dictionary = _build_success_event(
		"skill", POKE_LUCARIO, POKE_LUCARIO, s_dir, false, true, true,
		_empty_player_motion(p_pos), false, false,
		crate_moves, beam_segments, conducted_cells, prism_hits,
		terrain_changes, ignited_uids, extinguished_uids, wind_shield_uids,
		reactions_set
	)
	return {"ok": true, "state": next_state, "event": ev}


func _skill_mew(
	p_pos: Vector2i,
	s_dir: Vector2i,
	cur_crates: Array,
	crate_map: Dictionary,
	overrides: Dictionary,
	cur_energized: Dictionary,
	cur_puddles: Array,
	squad_map: Dictionary,
	parked_positions: Dictionary,
	electric_open: bool,
	reactions_set: Dictionary,
	pp_map_sk: Dictionary,
	cur_phase_parity: int,
	next_parity: int,
	crate_moves: Array[Dictionary],
	beam_segments: Array[Dictionary],
	conducted_cells: Array[Vector2i],
	prism_hits: Array[Vector2i],
	terrain_changes: Array[Dictionary],
	ignited_uids: Array[int],
	extinguished_uids: Array[int],
	wind_shield_uids: Array[int],
	track_vfx: bool
) -> Dictionary:
	var fire_open: bool = _is_fire_open_in(overrides)
	var p_open: bool = _is_pressure_open_in(p_pos, crate_map, parked_positions)

	var target_pos: Vector2i = INVALID_POS
	var target_is_teammate: bool = false
	var target_pid: String = ""

	for dist: int in range(1, 5):
		var pos: Vector2i = p_pos + s_dir * dist
		if not is_in_bounds(pos):
			break
		var t: String = _eff_tile(pos, overrides)
		if t == " " or t == "#" or t == "T" or t == "E" or t == "a" or t == "A":
			break
		if t == "C" and not electric_open:
			break
		if t == "R" and not fire_open:
			break
		if t == "D" and not p_open:
			break
		if _is_phase_gate_closed(t, cur_phase_parity):
			break
		if crate_map.has(pos):
			target_pos = pos
			break
		if parked_positions.has(pos):
			target_pos = pos
			target_is_teammate = true
			target_pid = str(parked_positions[pos])
			break

	if target_pos == INVALID_POS:
		return {"ok": false, "fail_reason": "no_swap_target"}

	if target_is_teammate:
		var other_parked: Dictionary = parked_positions.duplicate()
		other_parked.erase(target_pos)
		if not _can_player_enter(
			target_pos, POKE_MEW, crate_map, overrides,
			p_open, electric_open, fire_open,
			other_parked, cur_phase_parity
		):
			return {"ok": false, "fail_reason": "swap_blocked"}
		if not _can_player_enter(
			p_pos, target_pid, crate_map, overrides,
			p_open, electric_open, fire_open,
			other_parked, cur_phase_parity
		):
			return {"ok": false, "fail_reason": "swap_blocked"}

		var target_tile: String = _eff_tile(target_pos, overrides)
		var mew_tile: String = _eff_tile(p_pos, overrides)
		if target_tile == "(" or target_tile == ")" or mew_tile == "(" or mew_tile == ")":
			reactions_set["phase_gate_sync"] = true

		var mew_ate_berry: bool = false
		var tm_ate_berry: bool = false
		var b_pos: Vector2i = INVALID_POS
		var b_pid: String = ""

		if target_tile == "o":
			_set_tile_tracked(target_pos, ".", overrides, terrain_changes, "berry_pp_refill", track_vfx)
			if has_pp_limit:
				pp_map_sk[POKE_MEW] = int(pp_map_sk.get(POKE_MEW, 99)) + 1
			reactions_set["berry_pp_refill"] = true
			mew_ate_berry = true
			b_pos = target_pos
			b_pid = POKE_MEW

		if mew_tile == "o":
			_set_tile_tracked(p_pos, ".", overrides, terrain_changes, "berry_pp_refill", track_vfx)
			if has_pp_limit:
				pp_map_sk[target_pid] = int(pp_map_sk.get(target_pid, 99)) + 1
			reactions_set["berry_pp_refill"] = true
			tm_ate_berry = true
			if not mew_ate_berry:
				b_pos = p_pos
				b_pid = target_pid

		squad_map[POKE_MEW] = target_pos
		squad_map[target_pid] = p_pos
		reactions_set["mew_telekinetic_swap"] = true

		var next_state_tm: Dictionary = {
			"player_pos": target_pos,
			"active_pokemon": POKE_MEW,
			"crates": _clone_crates(cur_crates),
			"terrain_overrides": overrides,
			"energized_coils": cur_energized.duplicate(),
			"squirtle_puddles": cur_puddles.duplicate(),
			"squad_positions": squad_map,
			"skill_pp": pp_map_sk,
			"phase_parity": next_parity,
		}
		if not track_vfx:
			return {"ok": true, "state": next_state_tm, "cost": 1, "reactions": reactions_set}

		beam_segments.append({"from": p_pos, "to": target_pos, "element": "psychic"})
		var p_swap_path: Array[Vector2i] = [p_pos, target_pos]
		var tm_swap_path: Array[Vector2i] = [target_pos, p_pos]
		var p_res_tm: Dictionary = {
			"pos": target_pos,
			"path": p_swap_path,
			"slid_ice": false,
			"wind_drifted": false,
			"warped": false,
			"warp_from": INVALID_POS,
			"warp_to": INVALID_POS,
			"surfed": false,
			"ate_berry": mew_ate_berry or tm_ate_berry,
			"berry_pos": b_pos,
			"berry_pid": b_pid,
		}
		var tm_moves: Array[Dictionary] = [{
			"pid": target_pid,
			"from_pos": target_pos,
			"to_pos": p_pos,
			"path": tm_swap_path,
			"warped": false,
			"warp_from": INVALID_POS,
			"warp_to": INVALID_POS,
			"pulled": false,
			"swapped": true,
			"ate_berry": tm_ate_berry,
		}]
		var ev_tm: Dictionary = _build_success_event(
			"skill", POKE_MEW, POKE_MEW, s_dir, true, false, true,
			p_res_tm, false, false,
			crate_moves, beam_segments, conducted_cells, prism_hits,
			terrain_changes, ignited_uids, extinguished_uids, wind_shield_uids,
			reactions_set,
			{
				"player_swapped": true,
				"swap_from": p_pos,
				"swap_to": target_pos,
				"swap_target_kind": "teammate",
				"teammate_moves": tm_moves,
			}
		)
		return {"ok": true, "state": next_state_tm, "event": ev_tm}

	# Target is a crate
	var target_crate: Dictionary = crate_map[target_pos] as Dictionary
	var cuid: int = int(target_crate["uid"])
	var ckind: String = str(target_crate["kind"])
	var cignited: bool = bool(target_crate["ignited"])
	var other_crate_map: Dictionary = crate_map.duplicate()
	other_crate_map.erase(target_pos)

	if not _can_player_enter(
		target_pos, POKE_MEW, other_crate_map, overrides,
		p_open, electric_open, fire_open,
		parked_positions, cur_phase_parity
	):
		return {"ok": false, "fail_reason": "swap_blocked"}

	var mew_t: String = _eff_tile(p_pos, overrides)
	if mew_t == "W" or mew_t == "L":
		return {"ok": false, "fail_reason": "swap_blocked"}
	if not _can_crate_enter(
		p_pos, ckind, other_crate_map, overrides,
		p_open, electric_open, fire_open, INVALID_POS,
		parked_positions, cur_phase_parity
	):
		return {"ok": false, "fail_reason": "swap_blocked"}

	var target_t: String = _eff_tile(target_pos, overrides)
	if target_t == "(" or target_t == ")" or mew_t == "(" or mew_t == ")":
		reactions_set["phase_gate_sync"] = true
	if (target_t == "D" or mew_t == "D") and _has_parked_on_plate(parked_positions):
		reactions_set["teammate_plate"] = true

	# Instantaneous swap: neither cell becomes empty so '~' does NOT crack
	var moved_crate: Dictionary = {"uid": cuid, "pos": p_pos, "kind": ckind, "ignited": cignited}
	other_crate_map[p_pos] = moved_crate
	if ckind == CRATE_WOOD and cignited:
		_trigger_mobile_torch(p_pos, overrides, reactions_set, terrain_changes, track_vfx)

	var ate_berry_c: bool = false
	var berry_pos_c: Vector2i = INVALID_POS
	var berry_pid_c: String = ""
	if _eff_tile(target_pos, overrides) == "o":
		_set_tile_tracked(target_pos, ".", overrides, terrain_changes, "berry_pp_refill", track_vfx)
		if has_pp_limit:
			pp_map_sk[POKE_MEW] = int(pp_map_sk.get(POKE_MEW, 99)) + 1
		reactions_set["berry_pp_refill"] = true
		ate_berry_c = true
		berry_pos_c = target_pos
		berry_pid_c = POKE_MEW

	if is_squad_mode:
		squad_map[POKE_MEW] = target_pos
	reactions_set["mew_telekinetic_swap"] = true

	var next_state_c: Dictionary = {
		"player_pos": target_pos,
		"active_pokemon": POKE_MEW,
		"crates": _pos_map_to_crates(other_crate_map),
		"terrain_overrides": overrides,
		"energized_coils": cur_energized.duplicate(),
		"squirtle_puddles": cur_puddles.duplicate(),
		"squad_positions": squad_map,
		"skill_pp": pp_map_sk,
		"phase_parity": next_parity,
	}
	if not track_vfx:
		return {"ok": true, "state": next_state_c, "cost": 1, "reactions": reactions_set}

	beam_segments.append({"from": p_pos, "to": target_pos, "element": "psychic"})
	var c_swap_path: Array[Vector2i] = [target_pos, p_pos]
	crate_moves.append({
		"uid": cuid,
		"kind": ckind,
		"from_pos": target_pos,
		"to_pos": p_pos,
		"path": c_swap_path,
		"warped": false,
		"warp_from": INVALID_POS,
		"warp_to": INVALID_POS,
		"slid_ice": false,
		"wind_drifted": false,
		"locked_goal": is_goal(p_pos),
		"consumed": false,
		"consume_reason": "",
	})
	var p_swap_path_c: Array[Vector2i] = [p_pos, target_pos]
	var p_res_c: Dictionary = {
		"pos": target_pos,
		"path": p_swap_path_c,
		"slid_ice": false,
		"wind_drifted": false,
		"warped": false,
		"warp_from": INVALID_POS,
		"warp_to": INVALID_POS,
		"surfed": false,
		"ate_berry": ate_berry_c,
		"berry_pos": berry_pos_c,
		"berry_pid": berry_pid_c,
	}
	var ev_c: Dictionary = _build_success_event(
		"skill", POKE_MEW, POKE_MEW, s_dir, true, false, true,
		p_res_c, false, false,
		crate_moves, beam_segments, conducted_cells, prism_hits,
		terrain_changes, ignited_uids, extinguished_uids, wind_shield_uids,
		reactions_set,
		{
			"player_swapped": true,
			"swap_from": p_pos,
			"swap_to": target_pos,
			"swap_target_kind": "crate",
		}
	)
	return {"ok": true, "state": next_state_c, "event": ev_c}


func _skill_glaceon(
	p_pos: Vector2i,
	s_dir: Vector2i,
	crate_map: Dictionary,
	overrides: Dictionary,
	cur_energized: Dictionary,
	cur_puddles: Array,
	squad_map: Dictionary,
	parked_positions: Dictionary,
	electric_open: bool,
	reactions_set: Dictionary,
	pp_map_sk: Dictionary,
	cur_phase_parity: int,
	next_parity: int,
	crate_moves: Array[Dictionary],
	beam_segments: Array[Dictionary],
	conducted_cells: Array[Vector2i],
	prism_hits: Array[Vector2i],
	terrain_changes: Array[Dictionary],
	ignited_uids: Array[int],
	extinguished_uids: Array[int],
	wind_shield_uids: Array[int],
	track_vfx: bool
) -> Dictionary:
	var visited_prisms_g: Dictionary = {}
	var puddles_list: Array[Vector2i] = []
	for pv: Variant in cur_puddles:
		puddles_list.append(pv as Vector2i)
	var changed_g: bool = _apply_ice_beam(
		p_pos,
		s_dir,
		3,
		visited_prisms_g,
		p_pos,
		crate_map,
		overrides,
		puddles_list,
		electric_open,
		reactions_set,
		beam_segments,
		prism_hits,
		terrain_changes,
		extinguished_uids,
		parked_positions,
		cur_phase_parity,
		track_vfx
	)
	if not changed_g:
		return {"ok": false, "fail_reason": "no_ice_target"}

	var next_state: Dictionary = {
		"player_pos": p_pos,
		"active_pokemon": POKE_GLACEON,
		"crates": _pos_map_to_crates(crate_map),
		"terrain_overrides": overrides,
		"energized_coils": cur_energized.duplicate(),
		"squirtle_puddles": puddles_list,
		"squad_positions": squad_map,
		"skill_pp": pp_map_sk,
		"phase_parity": next_parity,
	}
	if not track_vfx:
		return {"ok": true, "state": next_state, "cost": 1, "reactions": reactions_set}

	var ev: Dictionary = _build_success_event(
		"skill", POKE_GLACEON, POKE_GLACEON, s_dir, false, false, true,
		_empty_player_motion(p_pos), false, false,
		crate_moves, beam_segments, conducted_cells, prism_hits,
		terrain_changes, ignited_uids, extinguished_uids, wind_shield_uids,
		reactions_set
	)
	return {"ok": true, "state": next_state, "event": ev}


# ---------------------------------------------------------------------------
# Motion Resolution (Crate & Player)
# ---------------------------------------------------------------------------

func _resolve_crate_motion(
	start_pos: Vector2i,
	uid: int,
	kind: String,
	ignited: bool,
	from_pos: Vector2i,
	dir_vec: Vector2i,
	player_block: Vector2i,
	other_crate_map: Dictionary,
	overrides: Dictionary,
	electric_open: bool,
	reactions_set: Dictionary,
	allow_ice_slide: bool,
	init_path: Array[Vector2i],
	terrain_changes: Array[Dictionary],
	wind_shield_uids: Array[int],
	parked_positions: Dictionary,
	cur_phase_parity: int,
	track_vfx: bool
) -> Dictionary:
	var cur: Vector2i = start_pos
	var cur_dir: Vector2i = dir_vec
	var can_slide_ice: bool = allow_ice_slide
	var slid_ice: bool = false
	var wind_drifted: bool = false
	var warped: bool = false
	var warp_from: Vector2i = INVALID_POS
	var warp_to: Vector2i = INVALID_POS
	var path: Array[Vector2i] = init_path

	for _step: int in range(MAX_MOTION_STEPS):
		var t: String = _eff_tile(cur, overrides)

		if t == "D" and _has_parked_on_plate(parked_positions):
			reactions_set["teammate_plate"] = true
		if t == "(" or t == ")":
			reactions_set["phase_gate_sync"] = true

		# 1. Destructive terrain reactions (checked BEFORE Mobile Torch!)
		if t == "W":
			if kind == CRATE_WOOD:
				_set_tile_tracked(cur, "=", overrides, terrain_changes, "wood_bridge", track_vfx)
				reactions_set["wood_bridge"] = true
				return _make_crate_motion_result(
					uid, kind, ignited, from_pos, cur, path,
					warped, warp_from, warp_to, slid_ice, wind_drifted,
					true, "wood_bridge", track_vfx
				)
			if kind == CRATE_ICE:
				_set_tile_tracked(cur, "I", overrides, terrain_changes, "ice_bridge", track_vfx)
				reactions_set["ice_bridge"] = true
				return _make_crate_motion_result(
					uid, kind, ignited, from_pos, cur, path,
					warped, warp_from, warp_to, slid_ice, wind_drifted,
					true, "ice_bridge", track_vfx
				)
		if t == "L" and kind == CRATE_ICE:
			_set_tile_tracked(cur, ".", overrides, terrain_changes, "ice_cools_lava", track_vfx)
			reactions_set["ice_cools_lava"] = true
			return _make_crate_motion_result(
				uid, kind, ignited, from_pos, cur, path,
				warped, warp_from, warp_to, slid_ice, wind_drifted,
				true, "ice_cools_lava", track_vfx
			)

		# 2. Mobile Torch passive reaction on non-water cell
		if kind == CRATE_WOOD and ignited:
			_trigger_mobile_torch(cur, overrides, reactions_set, terrain_changes, track_vfx)

		# Recompute dynamic fire gate state (torch may have just lit a brazier)
		var fire_open: bool = _is_fire_open_in(overrides)

		# 3. Slippery Ice 'I'
		if t == "I" and can_slide_ice:
			var nxt_i: Vector2i = cur + cur_dir
			var p_open_i: bool = _is_pressure_open_in(player_block, other_crate_map, parked_positions)
			if _can_crate_enter(
				nxt_i, kind, other_crate_map, overrides,
				p_open_i, electric_open, fire_open, player_block,
				parked_positions, cur_phase_parity
			):
				cur = nxt_i
				if track_vfx:
					path.append(cur)
				slid_ice = true
				continue
			if parked_positions.has(nxt_i):
				reactions_set["teammate_bumper"] = true
			break

		# 4. Wind Current Tiles '^', 'v', '<', '>'
		if WIND_DIRS.has(t):
			if kind == CRATE_METAL:
				reactions_set["wind_metal_shield"] = true
				if track_vfx and not wind_shield_uids.has(uid):
					wind_shield_uids.append(uid)
				break
			var w_dir: Vector2i = WIND_DIRS[t] as Vector2i
			var nxt_w: Vector2i = cur + w_dir
			var p_open_w: bool = _is_pressure_open_in(player_block, other_crate_map, parked_positions)
			if _can_crate_enter(
				nxt_w, kind, other_crate_map, overrides,
				p_open_w, electric_open, fire_open, player_block,
				parked_positions, cur_phase_parity
			):
				cur = nxt_w
				cur_dir = w_dir
				can_slide_ice = true
				if track_vfx:
					path.append(cur)
				wind_drifted = true
				continue
			# Blocked by a Metal crate acting as Wind Shield, or parked squad teammate?
			if other_crate_map.has(nxt_w):
				var blk: Dictionary = other_crate_map[nxt_w] as Dictionary
				if str(blk["kind"]) == CRATE_METAL:
					reactions_set["wind_metal_shield"] = true
					var blk_uid: int = int(blk["uid"])
					if track_vfx and not wind_shield_uids.has(blk_uid):
						wind_shield_uids.append(blk_uid)
			elif parked_positions.has(nxt_w):
				reactions_set["teammate_bumper"] = true
			break

		# 5. Paired Warps '1'/'2', '3'/'4'
		var w_dest: Vector2i = _warp_partner_in(cur, overrides)
		if (
			w_dest != INVALID_POS
			and w_dest != player_block
			and not other_crate_map.has(w_dest)
			and not parked_positions.has(w_dest)
		):
			warp_from = cur
			warp_to = w_dest
			cur = w_dest
			warped = true
			if kind == CRATE_WOOD and ignited:
				_trigger_mobile_torch(cur, overrides, reactions_set, terrain_changes, track_vfx)
			break

		break

	return _make_crate_motion_result(
		uid, kind, ignited, from_pos, cur, path,
		warped, warp_from, warp_to, slid_ice, wind_drifted,
		false, "", track_vfx
	)


func _make_crate_motion_result(
	uid: int,
	kind: String,
	ignited: bool,
	from_pos: Vector2i,
	to_pos: Vector2i,
	path: Array[Vector2i],
	warped: bool,
	warp_from: Vector2i,
	warp_to: Vector2i,
	slid_ice: bool,
	wind_drifted: bool,
	consumed: bool,
	consume_reason: String,
	track_vfx: bool
) -> Dictionary:
	var result: Dictionary = {
		"consumed": consumed,
		"crate": {"uid": uid, "pos": to_pos, "kind": kind, "ignited": ignited},
	}
	if track_vfx:
		result["move_info"] = {
			"uid": uid,
			"kind": kind,
			"from_pos": from_pos,
			"to_pos": to_pos,
			"path": path,
			"warped": warped,
			"warp_from": warp_from,
			"warp_to": warp_to,
			"slid_ice": slid_ice,
			"wind_drifted": wind_drifted,
			"locked_goal": (not consumed) and is_goal(to_pos),
			"consumed": consumed,
			"consume_reason": consume_reason,
		}
	return result


func _resolve_player_motion(
	start_pos: Vector2i,
	poke: String,
	dir_vec: Vector2i,
	crate_map: Dictionary,
	overrides: Dictionary,
	electric_open: bool,
	reactions_set: Dictionary,
	init_path: Array[Vector2i],
	wind_shield_uids: Array[int],
	terrain_changes: Array[Dictionary],
	other_squad_positions: Dictionary,
	cur_phase_parity: int,
	pp_map: Dictionary,
	allow_ice_slide: bool,
	is_active: bool,
	track_vfx: bool
) -> Dictionary:
	var cur: Vector2i = start_pos
	var cur_dir: Vector2i = dir_vec
	var can_slide_ice: bool = allow_ice_slide
	var slid_ice: bool = false
	var wind_drifted: bool = false
	var warped: bool = false
	var warp_from: Vector2i = INVALID_POS
	var warp_to: Vector2i = INVALID_POS
	var fire_open: bool = _is_fire_open_in(overrides)
	var surfed: bool = _eff_tile(cur, overrides) == "W"
	var ate_berry: bool = false
	var berry_pos: Vector2i = INVALID_POS
	var berry_pid: String = ""
	var path: Array[Vector2i] = init_path

	for _step: int in range(MAX_MOTION_STEPS):
		var t: String = _eff_tile(cur, overrides)
		if t == "W":
			surfed = true
		if t == "D" and is_active and _has_parked_on_plate(other_squad_positions):
			reactions_set["teammate_plate"] = true
		if t == "(" or t == ")":
			reactions_set["phase_gate_sync"] = true
		if t == "o":
			_set_tile_tracked(cur, ".", overrides, terrain_changes, "berry_pp_refill", track_vfx)
			if has_pp_limit:
				pp_map[poke] = int(pp_map.get(poke, 99)) + 1
			reactions_set["berry_pp_refill"] = true
			ate_berry = true
			berry_pos = cur
			berry_pid = poke
			t = "."

		if t == "I" and can_slide_ice:
			var nxt_i: Vector2i = cur + cur_dir
			var p_open_i: bool = _is_pressure_open_in(nxt_i, crate_map, other_squad_positions)
			if _can_player_enter(
				nxt_i, poke, crate_map, overrides,
				p_open_i, electric_open, fire_open,
				other_squad_positions, cur_phase_parity
			):
				cur = nxt_i
				if track_vfx:
					path.append(cur)
				slid_ice = true
				if _eff_tile(cur, overrides) == "W":
					surfed = true
				continue
			if other_squad_positions.has(nxt_i):
				reactions_set["teammate_bumper"] = true
			break

		if WIND_DIRS.has(t):
			var w_dir: Vector2i = WIND_DIRS[t] as Vector2i
			var nxt_w: Vector2i = cur + w_dir
			var p_open_w: bool = _is_pressure_open_in(nxt_w, crate_map, other_squad_positions)
			if _can_player_enter(
				nxt_w, poke, crate_map, overrides,
				p_open_w, electric_open, fire_open,
				other_squad_positions, cur_phase_parity
			):
				cur = nxt_w
				cur_dir = w_dir
				can_slide_ice = true
				if track_vfx:
					path.append(cur)
				wind_drifted = true
				if _eff_tile(cur, overrides) == "W":
					surfed = true
				continue
			if crate_map.has(nxt_w):
				var blk: Dictionary = crate_map[nxt_w] as Dictionary
				if str(blk["kind"]) == CRATE_METAL:
					reactions_set["wind_metal_shield"] = true
					var blk_uid: int = int(blk["uid"])
					if track_vfx and not wind_shield_uids.has(blk_uid):
						wind_shield_uids.append(blk_uid)
			elif other_squad_positions.has(nxt_w):
				reactions_set["teammate_bumper"] = true
			break

		var w_dest: Vector2i = _warp_partner_in(cur, overrides)
		if (
			w_dest != INVALID_POS
			and not crate_map.has(w_dest)
			and not other_squad_positions.has(w_dest)
		):
			warp_from = cur
			warp_to = w_dest
			cur = w_dest
			warped = true
			break

		break

	if surfed:
		reactions_set["squirtle_surf"] = true

	return {
		"pos": cur,
		"path": path,
		"slid_ice": slid_ice,
		"wind_drifted": wind_drifted,
		"warped": warped,
		"warp_from": warp_from,
		"warp_to": warp_to,
		"surfed": surfed,
		"ate_berry": ate_berry,
		"berry_pos": berry_pos,
		"berry_pid": berry_pid,
	}


# ---------------------------------------------------------------------------
# Beam & Chemical Reaction Helpers
# ---------------------------------------------------------------------------

func _chain_burn_thorns(
	start_pos: Vector2i,
	overrides: Dictionary,
	terrain_changes: Array[Dictionary],
	track_vfx: bool
) -> int:
	if _eff_tile(start_pos, overrides) != "T":
		return 0
	var q: Array[Vector2i] = [start_pos]
	var head: int = 0
	_set_tile_tracked(start_pos, ".", overrides, terrain_changes, "thorn_chain_burn", track_vfx)
	var burned: int = 1
	while head < q.size():
		var cur: Vector2i = q[head]
		head += 1
		for d_vec: Vector2i in DIR_VECS:
			var npos: Vector2i = cur + d_vec
			if is_in_bounds(npos) and _eff_tile(npos, overrides) == "T":
				_set_tile_tracked(npos, ".", overrides, terrain_changes, "thorn_chain_burn", track_vfx)
				burned += 1
				q.append(npos)
	return burned


func _trigger_mobile_torch(
	torch_pos: Vector2i,
	overrides: Dictionary,
	reactions_set: Dictionary,
	terrain_changes: Array[Dictionary],
	track_vfx: bool
) -> void:
	for d_vec: Vector2i in DIR_VECS:
		var npos: Vector2i = torch_pos + d_vec
		if not is_in_bounds(npos):
			continue
		var nt: String = _eff_tile(npos, overrides)
		if nt == "a":
			_set_tile_tracked(npos, "A", overrides, terrain_changes, "brazier_lit", track_vfx)
			reactions_set["brazier_lit"] = true
			reactions_set["ignited_torch"] = true
		elif nt == "T":
			if _chain_burn_thorns(npos, overrides, terrain_changes, track_vfx) > 0:
				reactions_set["thorn_chain_burn"] = true
				reactions_set["ignited_torch"] = true


func _cast_pikachu_bolt(
	player: Vector2i,
	dir_vec: Vector2i,
	crate_map: Dictionary,
	overrides: Dictionary,
	energized_out: Dictionary,
	reactions_set: Dictionary,
	beam_segments: Array[Dictionary],
	conducted_cells: Array[Vector2i],
	prism_hits: Array[Vector2i],
	parked_positions: Dictionary,
	cur_phase_parity: int,
	track_vfx: bool
) -> bool:
	var electric_open: bool = energized_out.size() == coils.size()
	var fire_open: bool = _is_fire_open_in(overrides)
	var p_open: bool = _is_pressure_open_in(player, crate_map, parked_positions)

	var visited_prisms: Dictionary = {}
	var network_seeds: Dictionary = {}
	var direct_coils: Dictionary = {}
	var flags: Array[bool] = [false]  # [0] = prism_hit_anything

	_trace_pikachu_ray(
		player, dir_vec, false,
		crate_map, overrides, electric_open, fire_open, p_open, cur_phase_parity,
		visited_prisms, network_seeds, direct_coils, flags,
		beam_segments, prism_hits, track_vfx
	)

	var orig_energized: Dictionary = energized_out.duplicate()
	var new_direct: bool = false
	var used_water_circuit: bool = false
	var used_metal_circuit: bool = false
	var newly_energized_count: int = 0
	var conducted_set: Dictionary = {}

	for cpos_var: Variant in direct_coils.keys():
		var cpos: Vector2i = cpos_var as Vector2i
		if not orig_energized.has(cpos):
			if not energized_out.has(cpos):
				energized_out[cpos] = true
				newly_energized_count += 1
			new_direct = true

	var visited_net: Dictionary = {}
	for seed_var: Variant in network_seeds.keys():
		var seed_pos: Vector2i = seed_var as Vector2i
		if visited_net.has(seed_pos):
			continue
		var comp_q: Array[Vector2i] = [seed_pos]
		var head: int = 0
		visited_net[seed_pos] = true
		var comp_has_water: bool = false
		var comp_has_metal: bool = false
		var comp_coils: Array[Vector2i] = []
		var comp_coil_set: Dictionary = {}

		while head < comp_q.size():
			var curr: Vector2i = comp_q[head]
			head += 1
			if _eff_tile(curr, overrides) == "W":
				comp_has_water = true
			if crate_map.has(curr) and str((crate_map[curr] as Dictionary)["kind"]) == CRATE_METAL:
				comp_has_metal = true

			for ndir: Vector2i in DIR_VECS:
				var npos: Vector2i = curr + ndir
				if not is_in_bounds(npos):
					continue
				var nt: String = _eff_tile(npos, overrides)
				if nt == "E":
					if not comp_coil_set.has(npos):
						comp_coil_set[npos] = true
						comp_coils.append(npos)
				elif not visited_net.has(npos):
					var is_metal: bool = crate_map.has(npos) and str((crate_map[npos] as Dictionary)["kind"]) == CRATE_METAL
					if nt == "W" or is_metal:
						visited_net[npos] = true
						comp_q.append(npos)

		var comp_newly_energized: bool = false
		for cpos: Vector2i in comp_coils:
			if not orig_energized.has(cpos):
				if not energized_out.has(cpos):
					energized_out[cpos] = true
					newly_energized_count += 1
				comp_newly_energized = true

		if comp_newly_energized:
			if comp_has_water:
				used_water_circuit = true
			if comp_has_metal:
				used_metal_circuit = true
			if track_vfx:
				for cell: Vector2i in comp_q:
					if not conducted_set.has(cell):
						conducted_set[cell] = true
						conducted_cells.append(cell)
				for cpos: Vector2i in comp_coils:
					if not conducted_set.has(cpos):
						conducted_set[cpos] = true
						conducted_cells.append(cpos)

	if newly_energized_count == 0:
		return false

	if used_water_circuit:
		reactions_set["electric_water_circuit"] = true
	if used_metal_circuit:
		reactions_set["electric_metal_circuit"] = true
	if new_direct and not used_water_circuit and not used_metal_circuit:
		reactions_set["electric_direct"] = true
	if not visited_prisms.is_empty() and flags[0]:
		reactions_set["prism_refraction"] = true

	return true


func _trace_pikachu_ray(
	origin: Vector2i,
	r_dir: Vector2i,
	from_prism: bool,
	crate_map: Dictionary,
	overrides: Dictionary,
	electric_open: bool,
	fire_open: bool,
	p_open: bool,
	cur_phase_parity: int,
	visited_prisms: Dictionary,
	network_seeds: Dictionary,
	direct_coils: Dictionary,
	flags: Array[bool],
	beam_segments: Array[Dictionary],
	prism_hits: Array[Vector2i],
	track_vfx: bool
) -> void:
	var cur: Vector2i = origin + r_dir
	var seg_end: Vector2i = origin
	var emitted_on_prism: bool = false

	while is_in_bounds(cur):
		var t: String = _eff_tile(cur, overrides)
		if t == " " or t == "#" or t == "T" or t == "L" or t == "a" or t == "A":
			break
		if t == "C" and not electric_open:
			break
		if t == "R" and not fire_open:
			break
		if t == "D" and not p_open:
			break
		if _is_phase_gate_closed(t, cur_phase_parity):
			break

		seg_end = cur

		if t == "E":
			direct_coils[cur] = true
			if from_prism:
				flags[0] = true
			break

		if crate_map.has(cur):
			var ckind: String = str((crate_map[cur] as Dictionary)["kind"])
			if ckind == CRATE_METAL:
				network_seeds[cur] = true
				if from_prism:
					flags[0] = true
				break
			if ckind == CRATE_PRISM:
				if track_vfx:
					beam_segments.append({"from": origin, "to": cur, "element": "electric"})
					emitted_on_prism = true
				if not visited_prisms.has(cur):
					visited_prisms[cur] = true
					if track_vfx:
						prism_hits.append(cur)
					for ndir: Vector2i in DIR_VECS:
						_trace_pikachu_ray(
							cur, ndir, true,
							crate_map, overrides, electric_open, fire_open, p_open, cur_phase_parity,
							visited_prisms, network_seeds, direct_coils, flags,
							beam_segments, prism_hits, track_vfx
						)
				break
			# 'wood' and 'ice' crates do not block lightning

		if t == "W":
			network_seeds[cur] = true
			if from_prism:
				flags[0] = true

		cur += r_dir

	if track_vfx and not emitted_on_prism and seg_end != origin:
		beam_segments.append({"from": origin, "to": seg_end, "element": "electric"})


func _apply_fire_beam(
	origin: Vector2i,
	dir_vec: Vector2i,
	max_dist: int,
	visited_prisms: Dictionary,
	player: Vector2i,
	crate_map: Dictionary,
	overrides: Dictionary,
	electric_open: bool,
	reactions_set: Dictionary,
	beam_segments: Array[Dictionary],
	prism_hits: Array[Vector2i],
	terrain_changes: Array[Dictionary],
	crate_moves: Array[Dictionary],
	ignited_uids: Array[int],
	parked_positions: Dictionary,
	cur_phase_parity: int,
	track_vfx: bool
) -> bool:
	var changed: bool = false
	var seg_end: Vector2i = origin
	var emitted_on_prism: bool = false

	for dist: int in range(1, max_dist + 1):
		var pos: Vector2i = origin + dir_vec * dist
		if not is_in_bounds(pos):
			break

		var t: String = _eff_tile(pos, overrides)
		var fire_open: bool = _is_fire_open_in(overrides)
		var p_open: bool = _is_pressure_open_in(player, crate_map, parked_positions)

		# Solid non-reactive blockers
		if t == " " or t == "#" or t == "L" or t == "E" or t == "A":
			break
		if t == "C" and not electric_open:
			break
		if t == "R" and not fire_open:
			break
		if t == "D" and not p_open:
			break
		if _is_phase_gate_closed(t, cur_phase_parity):
			break

		seg_end = pos

		# Reactive solid terrain
		if t == "T":
			if _chain_burn_thorns(pos, overrides, terrain_changes, track_vfx) > 0:
				reactions_set["thorn_chain_burn"] = true
				changed = true
			break
		if t == "a":
			_set_tile_tracked(pos, "A", overrides, terrain_changes, "brazier_lit", track_vfx)
			reactions_set["brazier_lit"] = true
			changed = true
			break

		# Crate hit?
		if crate_map.has(pos):
			var c_dict: Dictionary = crate_map[pos] as Dictionary
			var ckind: String = str(c_dict["kind"])
			var cignited: bool = bool(c_dict["ignited"])
			var cuid: int = int(c_dict["uid"])
			if ckind == CRATE_PRISM:
				if track_vfx:
					beam_segments.append({"from": origin, "to": pos, "element": "fire"})
					emitted_on_prism = true
				if not visited_prisms.has(pos):
					visited_prisms[pos] = true
					if track_vfx:
						prism_hits.append(pos)
					var sub_changed: bool = false
					for ndir: Vector2i in DIR_VECS:
						if _apply_fire_beam(
							pos, ndir, 3, visited_prisms, player, crate_map, overrides,
							electric_open, reactions_set, beam_segments, prism_hits,
							terrain_changes, crate_moves, ignited_uids,
							parked_positions, cur_phase_parity, track_vfx
						):
							sub_changed = true
					if sub_changed:
						reactions_set["prism_refraction"] = true
						changed = true
				break
			if ckind == CRATE_ICE:
				crate_map.erase(pos)
				if track_vfx:
					var melt_path: Array[Vector2i] = [pos]
					crate_moves.append({
						"uid": cuid,
						"kind": CRATE_ICE,
						"from_pos": pos,
						"to_pos": pos,
						"path": melt_path,
						"warped": false,
						"warp_from": INVALID_POS,
						"warp_to": INVALID_POS,
						"slid_ice": false,
						"wind_drifted": false,
						"locked_goal": false,
						"consumed": true,
						"consume_reason": "ice_melts_to_water",
					})
				if t == "." or t == "I" or t == "~":
					_set_tile_tracked(pos, "W", overrides, terrain_changes, "ice_melts_to_water", track_vfx)
				reactions_set["ice_melts_to_water"] = true
				changed = true
				break
			if ckind == CRATE_WOOD:
				if not cignited:
					c_dict["ignited"] = true
					crate_map[pos] = c_dict
					if track_vfx:
						ignited_uids.append(cuid)
					reactions_set["ignited_torch"] = true
					_trigger_mobile_torch(pos, overrides, reactions_set, terrain_changes, track_vfx)
					changed = true
				break
			# Heavy Metal crate blocks fire without reacting
			break

		# Ice floor (no crate) -> melts 'I' -> '.' and stops beam
		if t == "I":
			_set_tile_tracked(pos, ".", overrides, terrain_changes, "fire_brake_ice", track_vfx)
			reactions_set["fire_brake_ice"] = true
			changed = true
			break

		# Empty Cracked Thin Ice '~' (no crate, no parked teammate) -> melts '~' -> 'W' and stops beam
		if t == "~" and not parked_positions.has(pos):
			_set_tile_tracked(pos, "W", overrides, terrain_changes, "thin_ice_crack", track_vfx)
			reactions_set["thin_ice_crack"] = true
			changed = true
			break

	if track_vfx and not emitted_on_prism and seg_end != origin:
		beam_segments.append({"from": origin, "to": seg_end, "element": "fire"})

	return changed


func _apply_water_beam(
	origin: Vector2i,
	dir_vec: Vector2i,
	max_dist: int,
	visited_prisms: Dictionary,
	player: Vector2i,
	crate_map: Dictionary,
	overrides: Dictionary,
	puddles: Array[Vector2i],
	electric_open: bool,
	reactions_set: Dictionary,
	beam_segments: Array[Dictionary],
	prism_hits: Array[Vector2i],
	terrain_changes: Array[Dictionary],
	extinguished_uids: Array[int],
	parked_positions: Dictionary,
	cur_phase_parity: int,
	track_vfx: bool
) -> bool:
	# Pass 1: check primary targets along dist 1..max_dist
	for dist: int in range(1, max_dist + 1):
		var pos: Vector2i = origin + dir_vec * dist
		if not is_in_bounds(pos):
			break

		var t: String = _eff_tile(pos, overrides)
		var fire_open: bool = _is_fire_open_in(overrides)
		var p_open: bool = _is_pressure_open_in(player, crate_map, parked_positions)

		if t == " " or t == "#" or t == "T" or t == "E" or t == "a" or t == "A":
			break
		if t == "C" and not electric_open:
			break
		if t == "R" and not fire_open:
			break
		if t == "D" and not p_open:
			break
		if _is_phase_gate_closed(t, cur_phase_parity):
			break

		if t == "L":
			_set_tile_tracked(pos, ".", overrides, terrain_changes, "squirtle_cool_lava", track_vfx)
			reactions_set["squirtle_cool_lava"] = true
			if track_vfx:
				beam_segments.append({"from": origin, "to": pos, "element": "water"})
			return true

		if crate_map.has(pos):
			var c_dict: Dictionary = crate_map[pos] as Dictionary
			var ckind: String = str(c_dict["kind"])
			var cignited: bool = bool(c_dict["ignited"])
			var cuid: int = int(c_dict["uid"])
			if ckind == CRATE_PRISM:
				if track_vfx:
					beam_segments.append({"from": origin, "to": pos, "element": "water"})
				if not visited_prisms.has(pos):
					visited_prisms[pos] = true
					if track_vfx:
						prism_hits.append(pos)
					var sub_changed: bool = false
					for ndir: Vector2i in DIR_VECS:
						if _apply_water_beam(
							pos, ndir, 2, visited_prisms, player, crate_map, overrides,
							puddles, electric_open, reactions_set, beam_segments, prism_hits,
							terrain_changes, extinguished_uids,
							parked_positions, cur_phase_parity, track_vfx
						):
							sub_changed = true
					if sub_changed:
						reactions_set["prism_refraction"] = true
						return true
				return false
			if ckind == CRATE_WOOD and cignited:
				c_dict["ignited"] = false
				crate_map[pos] = c_dict
				if track_vfx:
					extinguished_uids.append(cuid)
					beam_segments.append({"from": origin, "to": pos, "element": "water"})
				reactions_set["squirtle_extinguish"] = true
				return true
			# Unignited wood, metal, or ice blocks water beam
			break

	# Pass 2: no primary target -> spray 'W' puddle on empty '.' at dist 1
	var d1: Vector2i = origin + dir_vec
	if (
		is_in_bounds(d1)
		and d1 != player
		and not crate_map.has(d1)
		and not parked_positions.has(d1)
		and _eff_tile(d1, overrides) == "."
	):
		if puddles.size() >= MAX_SQUIRTLE_PUDDLES:
			var oldest: Vector2i = puddles.pop_front() as Vector2i
			if _eff_tile(oldest, overrides) == "W" and oldest != player and not parked_positions.has(oldest):
				_set_tile_tracked(oldest, ".", overrides, terrain_changes, "squirtle_puddle_evaporate", track_vfx)
		_set_tile_tracked(d1, "W", overrides, terrain_changes, "squirtle_puddle", track_vfx)
		puddles.append(d1)
		reactions_set["squirtle_puddle"] = true
		if track_vfx:
			beam_segments.append({"from": origin, "to": d1, "element": "water"})
		return true

	return false


func _apply_ice_beam(
	origin: Vector2i,
	dir_vec: Vector2i,
	max_dist: int,
	visited_prisms: Dictionary,
	player: Vector2i,
	crate_map: Dictionary,
	overrides: Dictionary,
	puddles: Array[Vector2i],
	electric_open: bool,
	reactions_set: Dictionary,
	beam_segments: Array[Dictionary],
	prism_hits: Array[Vector2i],
	terrain_changes: Array[Dictionary],
	extinguished_uids: Array[int],
	parked_positions: Dictionary,
	cur_phase_parity: int,
	track_vfx: bool
) -> bool:
	var changed: bool = false
	var seg_end: Vector2i = origin
	var emitted_on_prism: bool = false

	for dist: int in range(1, max_dist + 1):
		var pos: Vector2i = origin + dir_vec * dist
		if not is_in_bounds(pos):
			break

		var t: String = _eff_tile(pos, overrides)
		var fire_open: bool = _is_fire_open_in(overrides)
		var p_open: bool = _is_pressure_open_in(player, crate_map, parked_positions)

		# Solid non-reactive blockers
		if t == " " or t == "#" or t == "T" or t == "E" or t == "a" or t == "A":
			break
		if t == "C" and not electric_open:
			break
		if t == "R" and not fire_open:
			break
		if t == "D" and not p_open:
			break
		if _is_phase_gate_closed(t, cur_phase_parity):
			break

		seg_end = pos

		# Lava 'L' -> cools to '.'
		if t == "L":
			_set_tile_tracked(pos, ".", overrides, terrain_changes, "glaceon_ice_beam", track_vfx)
			reactions_set["glaceon_ice_beam"] = true
			changed = true
			break

		# Crate hit?
		if crate_map.has(pos):
			var c_dict: Dictionary = crate_map[pos] as Dictionary
			var ckind: String = str(c_dict["kind"])
			var cignited: bool = bool(c_dict["ignited"])
			var cuid: int = int(c_dict["uid"])
			if ckind == CRATE_PRISM:
				if track_vfx:
					beam_segments.append({"from": origin, "to": pos, "element": "ice"})
					emitted_on_prism = true
				if not visited_prisms.has(pos):
					visited_prisms[pos] = true
					if track_vfx:
						prism_hits.append(pos)
					var sub_changed: bool = false
					for ndir: Vector2i in DIR_VECS:
						if _apply_ice_beam(
							pos, ndir, 3, visited_prisms, player, crate_map, overrides,
							puddles, electric_open, reactions_set, beam_segments, prism_hits,
							terrain_changes, extinguished_uids,
							parked_positions, cur_phase_parity, track_vfx
						):
							sub_changed = true
					if sub_changed:
						reactions_set["prism_refraction"] = true
						changed = true
				break
			if ckind == CRATE_WOOD and cignited:
				c_dict["ignited"] = false
				crate_map[pos] = c_dict
				if track_vfx:
					extinguished_uids.append(cuid)
				reactions_set["glaceon_ice_beam"] = true
				changed = true
				break
			# Non-ignited wood, metal, or ice crate blocks beam
			break

		# Water 'W' -> freezes to 'I' (and removes from squirtle_puddles if present)
		if t == "W":
			_set_tile_tracked(pos, "I", overrides, terrain_changes, "glaceon_ice_beam", track_vfx)
			if puddles.has(pos):
				puddles.erase(pos)
			reactions_set["glaceon_ice_beam"] = true
			changed = true
			break

		# Thin Ice '~' -> reinforces to 'I'
		if t == "~":
			_set_tile_tracked(pos, "I", overrides, terrain_changes, "glaceon_ice_beam", track_vfx)
			reactions_set["glaceon_ice_beam"] = true
			changed = true
			break

	if track_vfx and not emitted_on_prism and seg_end != origin:
		beam_segments.append({"from": origin, "to": seg_end, "element": "ice"})

	return changed


# ---------------------------------------------------------------------------
# Solution Waypoints & Bounded 0-1 BFS Live Hint
# ---------------------------------------------------------------------------

func _build_solution_waypoints() -> void:
	_solution_waypoints.clear()
	if _solution_tokens.is_empty():
		return
	var sim_state: Dictionary = _capture_sim_state()
	var total: int = _solution_tokens.size()
	for i: int in range(total):
		var tok: String = _solution_tokens[i]
		var key: String = _encode_sim_state(sim_state)
		if not _solution_waypoints.has(key):
			_solution_waypoints[key] = {
				"token": tok,
				"remaining_steps": _count_remaining_steps_from(i),
				"poke": str(sim_state["active_pokemon"]),
			}
		var res: Dictionary = _simulate_action_on_state(sim_state, tok, false)
		if not bool(res["ok"]):
			break
		sim_state = res["state"] as Dictionary


func _bfs_live_hint(start_state: Dictionary, start_key: String) -> Dictionary:
	var dist: Dictionary = {start_key: 0}
	# Two-bucket 0-1 BFS: current-cost queue (q0) and next-cost queue (q1)
	# Entry: [state_dict, first_token, prev_was_switch]
	var q0: Array = [[start_state, "", false]]
	var q1: Array = []
	var cur_cost: int = 0
	var move_and_skill: Array[String] = ["U", "D", "L", "R", "SU", "SD", "SL", "SR"]
	var has_switch: bool = party.size() > 1

	while (not q0.is_empty() or not q1.is_empty()) and dist.size() < MAX_BFS_STATES:
		if q0.is_empty():
			q0 = q1
			q1 = []
			cur_cost += 1

		var head: int = 0
		while head < q0.size() and dist.size() < MAX_BFS_STATES:
			var item: Array = q0[head] as Array
			head += 1

			var st: Dictionary = item[0] as Dictionary
			var first_tok: String = str(item[1])
			var prev_sw: bool = bool(item[2])
			var st_key: String = _encode_sim_state(st)
			if cur_cost > int(dist.get(st_key, 999999)):
				continue

			# 0-cost Pokemon switches
			if has_switch and not prev_sw:
				var cur_poke: String = str(st["active_pokemon"])
				for pid: String in party:
					if pid == cur_poke:
						continue
					var sw_tok: String = "P:" + pid
					var sw_res: Dictionary = _simulate_action_on_state(st, sw_tok, false)
					if not bool(sw_res["ok"]):
						continue
					var n_st: Dictionary = sw_res["state"] as Dictionary
					var step_first: String = sw_tok if first_tok.is_empty() else first_tok
					var n_key: String = _encode_sim_state(n_st)
					if _solution_waypoints.has(n_key):
						var hit_wp: Dictionary = _solution_waypoints[n_key] as Dictionary
						return _make_hint_from_token(step_first, cur_cost + int(hit_wp["remaining_steps"]), false, "bfs_waypoint")
					if cur_cost < int(dist.get(n_key, 999999)):
						dist[n_key] = cur_cost
						q0.append([n_st, step_first, true])
						if dist.size() >= MAX_BFS_STATES:
							break

			if dist.size() >= MAX_BFS_STATES:
				break

			# 1-cost moves and skills
			var next_cost: int = cur_cost + 1
			for tok: String in move_and_skill:
				var res: Dictionary = _simulate_action_on_state(st, tok, false)
				if not bool(res["ok"]):
					continue
				var n_st: Dictionary = res["state"] as Dictionary
				var n_crates: Array = n_st["crates"] as Array
				if _is_crates_deadlocked(n_crates):
					continue
				var step_first: String = tok if first_tok.is_empty() else first_tok

				if _is_crates_solved(n_crates):
					return _make_hint_from_token(step_first, next_cost, false, "bfs_solved")

				var n_key: String = _encode_sim_state(n_st)
				if _solution_waypoints.has(n_key):
					var hit_wp: Dictionary = _solution_waypoints[n_key] as Dictionary
					return _make_hint_from_token(step_first, next_cost + int(hit_wp["remaining_steps"]), false, "bfs_waypoint")

				if next_cost < int(dist.get(n_key, 999999)):
					dist[n_key] = next_cost
					q1.append([n_st, step_first, false])
					if dist.size() >= MAX_BFS_STATES:
						break
		q0.clear()

	return {
		"has_hint": false,
		"token": "",
		"kind": "undo",
		"dir_vec": Vector2i.ZERO,
		"target_pokemon": "",
		"remaining_steps": 0,
		"on_optimal": false,
		"reason": "suggest_undo",
	}


func _make_hint_from_token(token: String, remaining_steps: int, on_optimal: bool, reason: String) -> Dictionary:
	if token.begins_with("P:"):
		return {
			"has_hint": true,
			"token": token,
			"kind": "switch",
			"dir_vec": Vector2i.ZERO,
			"target_pokemon": token.substr(2),
			"remaining_steps": remaining_steps,
			"on_optimal": on_optimal,
			"reason": reason,
		}
	if token.length() == 2 and token.begins_with("S"):
		return {
			"has_hint": true,
			"token": token,
			"kind": "skill",
			"dir_vec": _char_to_dir(token.substr(1, 1)),
			"target_pokemon": active_pokemon,
			"remaining_steps": remaining_steps,
			"on_optimal": on_optimal,
			"reason": reason,
		}
	return {
		"has_hint": true,
		"token": token,
		"kind": "move",
		"dir_vec": _char_to_dir(token),
		"target_pokemon": active_pokemon,
		"remaining_steps": remaining_steps,
		"on_optimal": on_optimal,
		"reason": reason,
	}


func _count_remaining_steps_from(idx: int) -> int:
	var cnt: int = 0
	for i: int in range(idx, _solution_tokens.size()):
		if not _solution_tokens[i].begins_with("P:"):
			cnt += 1
	return cnt


# ---------------------------------------------------------------------------
# Event Builders & State Helpers
# ---------------------------------------------------------------------------

func _build_success_event(
	action_kind: String,
	skill_poke: String,
	cur_poke: String,
	dir_vec: Vector2i,
	moved: bool,
	pushed: bool,
	skill_used: bool,
	p_res: Dictionary,
	player_vaulted: bool,
	player_surfed: bool,
	crate_moves: Array[Dictionary],
	beam_segments: Array[Dictionary],
	conducted_cells: Array[Vector2i],
	prism_hits: Array[Vector2i],
	terrain_changes: Array[Dictionary],
	ignited_uids: Array[int],
	extinguished_uids: Array[int],
	wind_shield_uids: Array[int],
	reactions_set: Dictionary,
	v3_fx: Dictionary = {}
) -> Dictionary:
	var react_list: Array[String] = _sorted_string_keys(reactions_set)
	var empty_new_reacts: Array[String] = []
	var empty_tm_moves: Array[Dictionary] = []
	var tm_moves: Array[Dictionary] = v3_fx.get("teammate_moves", empty_tm_moves) as Array[Dictionary]

	var ate_berry_val: bool = bool(v3_fx.get("ate_berry", bool(p_res.get("ate_berry", false))))
	var berry_pos_val: Vector2i = v3_fx.get("berry_pos", p_res.get("berry_pos", INVALID_POS)) as Vector2i
	var berry_pid_val: String = str(v3_fx.get("berry_pid", str(p_res.get("berry_pid", ""))))

	return {
		"cost": 1,
		"ok": true,
		"moved": moved,
		"skill_used": skill_used,
		"action_kind": action_kind,
		"skill_poke": skill_poke,
		"active_pokemon": cur_poke,
		"dir_vec": dir_vec,
		"pushed": pushed,
		"player_path": p_res["path"] as Array[Vector2i],
		"player_warped": bool(p_res["warped"]),
		"player_warp_from": p_res["warp_from"] as Vector2i,
		"player_warp_to": p_res["warp_to"] as Vector2i,
		"player_slid_ice": bool(p_res["slid_ice"]),
		"player_wind_drifted": bool(p_res["wind_drifted"]),
		"player_vaulted": player_vaulted,
		"player_surfed": player_surfed,
		"player_ledge_hopped": bool(v3_fx.get("player_ledge_hopped", false)),
		"player_phased": bool(v3_fx.get("player_phased", false)),
		"player_swapped": bool(v3_fx.get("player_swapped", false)),
		"swap_from": v3_fx.get("swap_from", INVALID_POS) as Vector2i,
		"swap_to": v3_fx.get("swap_to", INVALID_POS) as Vector2i,
		"swap_target_kind": str(v3_fx.get("swap_target_kind", "")),
		"teammate_moves": tm_moves,
		"ate_berry": ate_berry_val,
		"berry_pos": berry_pos_val,
		"berry_pid": berry_pid_val,
		"crate_moves": crate_moves,
		"beam_segments": beam_segments,
		"conducted_cells": conducted_cells,
		"prism_hits": prism_hits,
		"terrain_changes": terrain_changes,
		"ignited_uids": ignited_uids,
		"extinguished_uids": extinguished_uids,
		"wind_shield_uids": wind_shield_uids,
		"gate_changed": false,
		"gate_open_now": false,
		"elec_gate_changed": false,
		"elec_gate_open_now": false,
		"fire_gate_changed": false,
		"fire_gate_open_now": false,
		"phase_flipped": false,
		"phase_parity_now": phase_parity,
		"reactions": react_list,
		"new_reactions": empty_new_reacts,
		"solved": false,
		"deadlocked": false,
		"fail_reason": "",
	}


func _make_failed_event(action_kind: String, dir_vec: Vector2i, fail_reason: String) -> Dictionary:
	var empty_p_path: Array[Vector2i] = []
	var empty_tm_moves: Array[Dictionary] = []
	var empty_crate_moves: Array[Dictionary] = []
	var empty_beams: Array[Dictionary] = []
	var empty_conducted: Array[Vector2i] = []
	var empty_prisms: Array[Vector2i] = []
	var empty_terrain: Array[Dictionary] = []
	var empty_ignited: Array[int] = []
	var empty_extinguished: Array[int] = []
	var empty_shields: Array[int] = []
	var empty_reacts: Array[String] = []
	var empty_new_reacts: Array[String] = []
	return {
		"ok": false,
		"moved": false,
		"skill_used": false,
		"action_kind": action_kind,
		"skill_poke": "",
		"active_pokemon": active_pokemon,
		"dir_vec": dir_vec,
		"pushed": false,
		"player_path": empty_p_path,
		"player_warped": false,
		"player_warp_from": INVALID_POS,
		"player_warp_to": INVALID_POS,
		"player_slid_ice": false,
		"player_wind_drifted": false,
		"player_vaulted": false,
		"player_surfed": false,
		"player_ledge_hopped": false,
		"player_phased": false,
		"player_swapped": false,
		"swap_from": INVALID_POS,
		"swap_to": INVALID_POS,
		"swap_target_kind": "",
		"teammate_moves": empty_tm_moves,
		"ate_berry": false,
		"berry_pos": INVALID_POS,
		"berry_pid": "",
		"crate_moves": empty_crate_moves,
		"beam_segments": empty_beams,
		"conducted_cells": empty_conducted,
		"prism_hits": empty_prisms,
		"terrain_changes": empty_terrain,
		"ignited_uids": empty_ignited,
		"extinguished_uids": empty_extinguished,
		"wind_shield_uids": empty_shields,
		"gate_changed": false,
		"gate_open_now": is_gate_open(),
		"elec_gate_changed": false,
		"elec_gate_open_now": is_elec_gate_open(),
		"fire_gate_changed": false,
		"fire_gate_open_now": is_fire_gate_open(),
		"phase_flipped": false,
		"phase_parity_now": phase_parity,
		"reactions": empty_reacts,
		"new_reactions": empty_new_reacts,
		"solved": is_solved(),
		"deadlocked": has_deadlock(),
		"fail_reason": fail_reason,
	}


func _empty_player_motion(p_pos: Vector2i) -> Dictionary:
	var empty_path: Array[Vector2i] = []
	return {
		"pos": p_pos,
		"path": empty_path,
		"slid_ice": false,
		"wind_drifted": false,
		"warped": false,
		"warp_from": INVALID_POS,
		"warp_to": INVALID_POS,
		"surfed": false,
		"ate_berry": false,
		"berry_pos": INVALID_POS,
		"berry_pid": "",
	}


func _capture_sim_state() -> Dictionary:
	return {
		"player_pos": player_pos,
		"active_pokemon": active_pokemon,
		"crates": _clone_crates(crates),
		"terrain_overrides": terrain_overrides.duplicate(),
		"energized_coils": energized_coils.duplicate(),
		"squirtle_puddles": squirtle_puddles.duplicate(),
		"squad_positions": squad_positions.duplicate(),
		"skill_pp": skill_pp.duplicate(),
		"phase_parity": phase_parity,
	}


func _push_undo_snapshot() -> void:
	undo_stack.append({
		"player_pos": player_pos,
		"active_pokemon": active_pokemon,
		"crates": _clone_crates(crates),
		"terrain_overrides": terrain_overrides.duplicate(),
		"energized_coils": energized_coils.duplicate(),
		"squirtle_puddles": squirtle_puddles.duplicate(),
		"squad_positions": squad_positions.duplicate(),
		"skill_pp": skill_pp.duplicate(),
		"phase_parity": phase_parity,
		"step_count": step_count,
		"push_count": push_count,
		"skill_count": skill_count,
		"action_history": action_history.duplicate(),
		"reactions_triggered": reactions_triggered.duplicate(),
	})


func _encode_sim_state(state: Dictionary) -> String:
	var p: Vector2i = state["player_pos"] as Vector2i
	var poke: String = str(state["active_pokemon"])
	var c_list: Array = state["crates"] as Array
	var ov: Dictionary = state["terrain_overrides"] as Dictionary
	var en: Dictionary = state["energized_coils"] as Dictionary
	var pud: Array = state["squirtle_puddles"] as Array
	var sq: Dictionary = state["squad_positions"] as Dictionary
	var pp: Dictionary = state["skill_pp"] as Dictionary
	var parity: int = int(state["phase_parity"])

	var c_parts: Array[String] = []
	for c_var: Variant in c_list:
		var c_dict: Dictionary = c_var as Dictionary
		var cp: Vector2i = c_dict["pos"] as Vector2i
		var k_code: String = str(c_dict["kind"]).substr(0, 1)
		var ig_code: String = "1" if bool(c_dict["ignited"]) else "0"
		c_parts.append("%04d:%s%s" % [cp.y * width + cp.x, k_code, ig_code])
	c_parts.sort()

	var ov_parts: Array[String] = []
	for pos_var: Variant in ov.keys():
		var op: Vector2i = pos_var as Vector2i
		var ch: String = str(ov[op])
		if ch != str(static_grid[op.y][op.x]):
			ov_parts.append("%04d:%s" % [op.y * width + op.x, ch])
	ov_parts.sort()

	var e_mask: int = 0
	for cpos_var: Variant in en.keys():
		var cpos: Vector2i = cpos_var as Vector2i
		if _coil_idx.has(cpos):
			e_mask |= (1 << int(_coil_idx[cpos]))

	var pud_parts: Array[String] = []
	for pv: Variant in pud:
		var pp_pos: Vector2i = pv as Vector2i
		pud_parts.append(str(pp_pos.y * width + pp_pos.x))

	var sq_parts: Array[String] = []
	if is_squad_mode:
		for pid: String in party:
			var sp: Vector2i = sq.get(pid, INVALID_POS) as Vector2i
			sq_parts.append("%s:%d" % [pid, sp.y * width + sp.x])

	var pp_parts: Array[String] = []
	if has_pp_limit:
		for pid: String in party:
			pp_parts.append(str(int(pp.get(pid, 99))))

	return "%d|%s|%s|%s|%d|%s|%s|%s|%d" % [
		p.y * width + p.x,
		poke,
		",".join(c_parts),
		",".join(ov_parts),
		e_mask,
		",".join(pud_parts),
		",".join(sq_parts),
		",".join(pp_parts),
		parity,
	]


# ---------------------------------------------------------------------------
# Low-level Terrain, Gate, Entry & Utility Helpers
# ---------------------------------------------------------------------------

func _is_base_wall_or_void(r: int, c: int) -> bool:
	var ch: String = str(static_grid[r][c])
	return ch == " " or ch == "#"


func _eff_tile(pos: Vector2i, overrides: Dictionary) -> String:
	if overrides.has(pos):
		return str(overrides[pos])
	return str(static_grid[pos.y][pos.x])


func _set_tile_tracked(
	pos: Vector2i,
	ch: String,
	overrides: Dictionary,
	terrain_changes: Array[Dictionary],
	reason: String,
	track_vfx: bool
) -> void:
	var prev: String = _eff_tile(pos, overrides)
	if ch == str(static_grid[pos.y][pos.x]):
		overrides.erase(pos)
	else:
		overrides[pos] = ch
	if track_vfx and prev != ch:
		terrain_changes.append({
			"pos": pos,
			"from_tile": prev,
			"to_tile": ch,
			"reason": reason,
		})


func _build_parked_pos_map(sq_map: Dictionary, active_poke: String) -> Dictionary:
	var out: Dictionary = {}
	if not is_squad_mode:
		return out
	for pid_var: Variant in sq_map.keys():
		var pid: String = str(pid_var)
		if pid != active_poke:
			out[sq_map[pid] as Vector2i] = pid
	return out


func _is_fire_open_in(overrides: Dictionary) -> bool:
	for bpos: Vector2i in braziers:
		if _eff_tile(bpos, overrides) != "A":
			return false
	return true


func _is_pressure_open_in(p_pos: Vector2i, crate_pos_dict: Dictionary, parked_positions: Dictionary = {}) -> bool:
	for p: Vector2i in plates:
		if p == p_pos or crate_pos_dict.has(p) or parked_positions.has(p):
			return true
	return false


func _has_parked_on_plate(parked_positions: Dictionary) -> bool:
	if parked_positions.is_empty() or plates.is_empty():
		return false
	for p: Vector2i in plates:
		if parked_positions.has(p):
			return true
	return false


func _is_phase_gate_closed(tile: String, cur_phase_parity: int) -> bool:
	if tile == "(" and cur_phase_parity != 0:
		return true
	if tile == ")" and cur_phase_parity != 1:
		return true
	return false


func _crack_if_thin_ice(
	pos: Vector2i,
	overrides: Dictionary,
	reactions_set: Dictionary,
	terrain_changes: Array[Dictionary],
	track_vfx: bool
) -> void:
	if _eff_tile(pos, overrides) == "~":
		_set_tile_tracked(pos, "W", overrides, terrain_changes, "thin_ice_crack", track_vfx)
		reactions_set["thin_ice_crack"] = true


func _warp_partner_in(pos: Vector2i, overrides: Dictionary) -> Vector2i:
	var t: String = _eff_tile(pos, overrides)
	match t:
		"1":
			return warp2
		"2":
			return warp1
		"3":
			return warp4
		"4":
			return warp3
		_:
			return INVALID_POS


func _can_player_enter(
	pos: Vector2i,
	poke: String,
	crate_pos_dict: Dictionary,
	overrides: Dictionary,
	pressure_open: bool,
	electric_open: bool,
	fire_open: bool,
	parked_positions: Dictionary = {},
	cur_phase_parity: int = 0
) -> bool:
	if not is_in_bounds(pos):
		return false
	if crate_pos_dict.has(pos):
		return false
	if parked_positions.has(pos):
		return false
	var t: String = _eff_tile(pos, overrides)
	if (
		t == " " or t == "#" or t == "T" or t == "L"
		or t == "E" or t == "a" or t == "A" or LEDGE_DIRS.has(t)
	):
		return false
	if t == "W" and poke != POKE_SQUIRTLE:
		return false
	if t == "D" and not pressure_open:
		return false
	if t == "C" and not electric_open:
		return false
	if t == "R" and not fire_open:
		return false
	if _is_phase_gate_closed(t, cur_phase_parity):
		return false
	return true


func _can_crate_enter(
	pos: Vector2i,
	kind: String,
	occupied_crates: Dictionary,
	overrides: Dictionary,
	pressure_open: bool,
	electric_open: bool,
	fire_open: bool,
	player_block: Vector2i,
	parked_positions: Dictionary = {},
	cur_phase_parity: int = 0
) -> bool:
	if not is_in_bounds(pos):
		return false
	if occupied_crates.has(pos):
		return false
	if player_block != INVALID_POS and pos == player_block:
		return false
	if parked_positions.has(pos):
		return false
	var t: String = _eff_tile(pos, overrides)
	if (
		t == " " or t == "#" or t == "T"
		or t == "E" or t == "a" or t == "A" or LEDGE_DIRS.has(t)
	):
		return false
	if t == "W":
		return kind == CRATE_WOOD or kind == CRATE_ICE
	if t == "L":
		return kind == CRATE_ICE
	if t == "D" and not pressure_open:
		return false
	if t == "C" and not electric_open:
		return false
	if t == "R" and not fire_open:
		return false
	if _is_phase_gate_closed(t, cur_phase_parity):
		return false
	return true


func _is_light_crate(kind: String) -> bool:
	return kind == CRATE_WOOD or kind == CRATE_ICE or kind == CRATE_PRISM


func _is_crates_solved(c_list: Array) -> bool:
	if goals.is_empty() or c_list.size() < goals.size():
		return false
	var pos_set: Dictionary = _crates_to_pos_set(c_list)
	for g: Vector2i in goals:
		if not pos_set.has(g):
			return false
	return true


func _is_crates_deadlocked(c_list: Array) -> bool:
	if c_list.size() < goals.size():
		return true
	if c_list.size() == goals.size() and not _perm_dead_corners.is_empty():
		if _party_set.has(POKE_MEW):
			return false
		var has_bulba: bool = _party_set.has(POKE_BULBASAUR)
		for c_var: Variant in c_list:
			var c_dict: Dictionary = c_var as Dictionary
			var cpos: Vector2i = c_dict["pos"] as Vector2i
			if _perm_dead_corners.has(cpos):
				if str(c_dict["kind"]) == CRATE_METAL or not has_bulba:
					return true
	return false


func _clone_crates(c_list: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for c_var: Variant in c_list:
		out.append((c_var as Dictionary).duplicate())
	return out


func _crates_to_pos_set(c_list: Array) -> Dictionary:
	var out: Dictionary = {}
	for c_var: Variant in c_list:
		var c_dict: Dictionary = c_var as Dictionary
		out[c_dict["pos"] as Vector2i] = true
	return out


func _crates_to_pos_map(c_list: Array) -> Dictionary:
	var out: Dictionary = {}
	for c_var: Variant in c_list:
		var dup: Dictionary = (c_var as Dictionary).duplicate()
		out[dup["pos"] as Vector2i] = dup
	return out


func _pos_map_to_crates(pos_map: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for c_var: Variant in pos_map.values():
		out.append((c_var as Dictionary).duplicate())
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["uid"]) < int(b["uid"]))
	return out


func _sorted_string_keys(d: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for k_var: Variant in d.keys():
		out.append(str(k_var))
	out.sort()
	return out


func _dir_to_char(dir_vec: Vector2i) -> String:
	if dir_vec == Vector2i(0, -1):
		return "U"
	if dir_vec == Vector2i(0, 1):
		return "D"
	if dir_vec == Vector2i(-1, 0):
		return "L"
	if dir_vec == Vector2i(1, 0):
		return "R"
	return ""


func _char_to_dir(dir_char: String) -> Vector2i:
	match dir_char:
		"U":
			return Vector2i(0, -1)
		"D":
			return Vector2i(0, 1)
		"L":
			return Vector2i(-1, 0)
		"R":
			return Vector2i(1, 0)
		_:
			return Vector2i.ZERO
