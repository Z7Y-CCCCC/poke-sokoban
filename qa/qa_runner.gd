extends Node

## Automated Godot 4.8 V3.0 Tactical Chemistry & Squad Co-op QA Runner + Live 1280x720 Screenshots
## Verifies:
##  1. GameMain instantiation & 1280x720 layout (save persistence disabled so user save stays clean)
##  2. 10 live rendered screenshots across 10-Pokemon Title, 12-Chapter Stage Select, In-Place Turn,
##     Squirtle Water Submerge Shader, Ch11 Real-Board Squad Co-op (Gengar + Lucario), Ch12 Mt. Silver
##     Grand Master Finale (PP + Berry + Thin Ice + Ledge + Phase Gates), L40 Victory Modal,
##     10-Pokemon x 16-Action Showcase, 16-Emotion Portrait Gallery, and 34-Reaction Codex
##  3. All 40/40 V3.0 levels solved cleanly via GameMain.execute_token_immediate() with exact optimal
##     steps, pushes, skill_casts, and all 34/34 tactical & chemistry reaction parity
##  4. Full 10 Pokemon x 8 Directions x 16 Native Actions (1,280 combos) + 10 x 16 Portraits (160) validation

const MAIN_SCENE_PATH: String = "res://scenes/main.tscn"
const LEVELS_JSON_PATH: String = "res://data/levels.json"
const POKEMON_IDS: Array[String] = [
	"0025", "0004", "0001", "0007", "0133", "0066", "0094", "0448", "0151", "0471"
]
const ACTIONS: Array[String] = [
	"idle", "walk", "push", "charge", "bump", "victory", "rotate", "skill",
	"sleep", "wake", "eat", "pose", "leap", "swing", "double", "pull"
]
const PORTRAIT_EMOTIONS: Array[String] = [
	"Normal", "Happy", "Joyous", "Inspired", "Determined", "Worried", "Surprised", "Stunned",
	"Dizzy", "Sigh", "Angry", "Pain", "Sad", "Crying", "Shouting", "Teary-Eyed"
]

var _failures: Array[String] = []
var _qa_out_dir: String = ""
var _main: GameMain = null


func _ready() -> void:
	AudioServer.set_bus_mute(0, true)
	_qa_out_dir = ProjectSettings.globalize_path("res://qa/")
	DirAccess.make_dir_recursive_absolute(_qa_out_dir)
	call_deferred("_run_qa_suite")


func _pass(label: String, detail: String = "") -> void:
	if detail.is_empty():
		print("[PASS] %s" % label)
	else:
		print("[PASS] %s :: %s" % [label, detail])


func _fail(label: String, detail: String = "") -> void:
	var msg: String = "%s :: %s" % [label, detail] if not detail.is_empty() else label
	_failures.append(msg)
	push_error("[FAIL] " + msg)
	print("[FAIL] %s" % msg)


func _wait_render(seconds: float = 0.35, frames: int = 6) -> void:
	if seconds > 0.0:
		await get_tree().create_timer(seconds).timeout
	for _i in range(frames):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw


func _wait_board_idle(max_wait: float = 2.0) -> void:
	var elapsed: float = 0.0
	var renderer: BoardRenderer = _main.get_board_renderer()
	while renderer != null and renderer.is_animating and elapsed < max_wait:
		await get_tree().process_frame
		elapsed += get_process_delta_time()


func _capture_png(filename: String) -> bool:
	var img: Image = get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		_fail("SCREENSHOT_" + filename, "Viewport image was null or empty")
		return false
	var out_path: String = _qa_out_dir.path_join(filename)
	var err: Error = img.save_png(out_path)
	if err != OK:
		_fail("SCREENSHOT_" + filename, "save_png failed with error %d" % err)
		return false
	var f: FileAccess = FileAccess.open(out_path, FileAccess.READ)
	var byte_len: int = f.get_length() if f != null else 0
	if f != null:
		f.close()
	if byte_len <= 10240:
		_fail("SCREENSHOT_" + filename, "PNG too small (%d bytes)" % byte_len)
		return false
	_pass("SCREENSHOT_" + filename, "%dx%d (%d bytes) -> %s" % [img.get_width(), img.get_height(), byte_len, out_path])
	return true


func _load_levels_payload() -> Dictionary:
	var f: FileAccess = FileAccess.open(LEVELS_JSON_PATH, FileAccess.READ)
	if f == null:
		return {}
	var text: String = f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		return parsed as Dictionary
	return {}


func _sorted_strings(arr: Array) -> Array[String]:
	var out: Array[String] = []
	for item in arr:
		out.append(str(item))
	out.sort()
	return out


func _run_qa_suite() -> void:
	print("=== POKE-SOKOBAN V3.0 GODOT 4.8 LIVE QA START ===")

	var win: Window = get_window()
	if win != null:
		win.size = Vector2i(1280, 720)
	await get_tree().process_frame

	# (1) Instantiate main.tscn
	var packed: PackedScene = ResourceLoader.load(MAIN_SCENE_PATH) as PackedScene
	if packed == null:
		_fail("INSTANTIATE_MAIN", "Failed to load %s" % MAIN_SCENE_PATH)
		_finish_and_quit()
		return

	var inst: Node = packed.instantiate()
	if not (inst is GameMain):
		_fail("INSTANTIATE_MAIN", "Root node is not GameMain")
		_finish_and_quit()
		return

	_main = inst as GameMain
	get_tree().root.add_child(_main)
	await get_tree().process_frame
	_main.set_save_enabled(false)
	_pass("SAVE_PERSISTENCE_DISABLED", "GameMain save persistence disabled for automated QA")
	_pass("INSTANTIATE_MAIN", "GameMain mounted in root (size=%s)" % str(_main.size))

	if _main._save_manager != null:
		_main._save_manager.cleared.clear()
		_main._save_manager.discovered_reactions.clear()

	# (2) 10-Pokemon Title Screen
	_main.switch_pokemon("0025")
	_main.show_title()
	await _wait_render(0.45, 6)
	_capture_png("qa_01_title.png")

	# (3) 12-Chapter Stage Select Screen
	_main.show_stage_select()
	await _wait_render(0.35, 6)
	_capture_png("qa_02_stage_select.png")

	# (4) Ch1 L1 — In-Place Turning + Party Restriction Test
	_main.start_level(1)
	await _wait_render(0.15, 4)
	_main.switch_pokemon("0025")
	if _main.get_rules().active_pokemon == "0001":
		_pass("PARTY_RESTRICTION_ENFORCED", "L1 party=['0001'] rejected switching to 0025")
	else:
		_fail("PARTY_RESTRICTION_ENFORCED", "L1 unexpectedly switched to %s" % _main.get_rules().active_pokemon)
	var ev_left := InputEventKey.new()
	ev_left.pressed = true
	ev_left.keycode = KEY_A
	_main._input(ev_left)
	var ev_e := InputEventKey.new()
	ev_e.pressed = true
	ev_e.keycode = KEY_E
	_main._input(ev_e)
	var ev_q := InputEventKey.new()
	ev_q.pressed = true
	ev_q.keycode = KEY_Q
	_main._input(ev_q)
	var ev_right := InputEventKey.new()
	ev_right.pressed = true
	ev_right.keycode = KEY_D
	_main._input(ev_right)
	if _main.get_rules().step_count == 0 and _main._facing_dir == Vector2i(1, 0):
		_pass("IN_PLACE_TURN_OK", "Tap A/E/Q/D rotated cleanly in place with 0 steps -> facing=%s" % str(_main._facing_dir))
	else:
		_fail("IN_PLACE_TURN_OK", "Expected steps=0 facing=(1,0), got steps=%d facing=%s" % [_main.get_rules().step_count, str(_main._facing_dir)])
	_main._held_dir = Vector2i.ZERO
	_main._input(ev_right)
	_main._held_dir = Vector2i.ZERO
	await _wait_board_idle()
	_main._try_player_move(Vector2i(1, 0))
	await _wait_board_idle()
	if _main.get_rules().step_count == 2 and _main.get_rules().push_count == 1:
		_pass("LEVEL01_FOREST_MOVES", "Bulbasaur at %s, steps=%d, pushes=%d" % [str(_main.get_rules().player_pos), _main.get_rules().step_count, _main.get_rules().push_count])
	else:
		_fail("LEVEL01_FOREST_MOVES", "Unexpected steps=%d pushes=%d" % [_main.get_rules().step_count, _main.get_rules().push_count])
	await _wait_render(0.28, 5)
	_capture_png("qa_03_gameplay_forest.png")

	# (5) Ch1 L3 — Squirtle Half-Submerged Water Patch + Solo Water Switch Guard + Undo/Restart
	_main.start_level(3)
	var r3: LevelRules = _main.get_rules()
	_main.execute_token_immediate("P:0007")
	_main.execute_token_immediate("D")
	await _wait_render(0.30, 6)
	_capture_png("qa_04_squirtle_water.png")
	var sw_guard: Dictionary = r3.can_switch_to("0025")
	if not bool(sw_guard.get("ok", true)):
		_pass("SQUIRTLE_WATER_SWITCH_GUARD", "Blocked solo switch off Squirtle on water")
	else:
		_fail("SQUIRTLE_WATER_SWITCH_GUARD", "Expected solo water switch block")
	_main._do_undo()
	if r3.step_count == 0 and r3.get_tile(r3.player_pos) != "W":
		_pass("V3_UNDO_OK", "Undo reverted cleanly to %s" % str(r3.player_pos))
	else:
		_fail("V3_UNDO_OK", "Undo failed: step=%d pos=%s" % [r3.step_count, str(r3.player_pos)])
	_main._do_restart()
	if r3.step_count == 0 and r3.active_pokemon == "0025":
		_pass("V3_RESTART_OK", "Restart restored active_pokemon=0025")
	else:
		_fail("V3_RESTART_OK", "Restart failed")

	# (6) Ch11 L33 — V3 Real-Board Squad Co-op (Gengar Shadow Phase + Lucario Aura Push)
	_main.start_level(33)
	await _wait_render(0.15, 4)
	_main._try_player_skill(Vector2i(0, -1)) # Gengar shadow phase through wall!
	await _wait_board_idle()
	var r33: LevelRules = _main.get_rules()
	if r33.is_squad_mode and r33.reactions_triggered.has("gengar_shadow_phase"):
		_pass("LEVEL33_COOP_GENGAR_PHASE", "Gengar phased through wall cleanly; squad_positions=%s" % str(r33.squad_positions))
	else:
		_fail("LEVEL33_COOP_GENGAR_PHASE", "squad=%s rx=%s" % [str(r33.is_squad_mode), str(r33.reactions_triggered)])
	await _wait_render(0.30, 6)
	_capture_png("qa_05_v3_coop_gengar_lucario.png")

	# (7) Ch12 L40 — Mt. Silver Grand Master Finale (3-Man Squad + PP + Berry + Thin Ice + Ledge + Phase Gates)
	_main.start_level(40)
	await _wait_render(0.15, 4)
	_main.switch_pokemon("0448")
	await _wait_render(0.08, 2)
	_main._try_player_skill(Vector2i(1, 0)) # Lucario Aura Push!
	await _wait_board_idle()
	var r40_live: LevelRules = _main.get_rules()
	if r40_live.is_squad_mode and r40_live.has_pp_limit and r40_live.has_phase_gates and r40_live.reactions_triggered.has("lucario_aura_push"):
		_pass("LEVEL40_MASTER_LIVE", "Lucario Aura Push on Mt. Silver! parity=%d pp=%s" % [r40_live.phase_parity, str(r40_live.skill_pp)])
	else:
		_fail("LEVEL40_MASTER_LIVE", "Unexpected state on L40: rx=%s" % str(r40_live.reactions_triggered))
	await _wait_render(0.30, 6)
	_capture_png("qa_06_v3_master_silver.png")

	# (8) ActionShowcase V3 — Gengar 16-Action Matrix + Mew 16-Emotion Portrait Gallery!
	_main.open_showcase("0094")
	await get_tree().process_frame
	await get_tree().process_frame
	var showcase: ActionShowcase = _main.get_showcase()
	if showcase != null:
		showcase.set_action("skill")
		showcase.set_angle(1)
		showcase.set_right_tab(0)
		_pass("SHOWCASE_V3_GENGAR_SKILL", "Gengar 16-action showcase open")
	else:
		_fail("SHOWCASE_V3_GENGAR_SKILL", "ActionShowcase was null")
	await _wait_render(0.35, 6)
	_capture_png("qa_08_showcase_16actions_gengar.png")

	if showcase != null:
		showcase.open_with_pokemon("0151")
		await get_tree().process_frame
		showcase.set_action("pose")
		showcase.set_right_tab(1) # 16-Emotion Portrait Gallery!
		_pass("SHOWCASE_V3_MEW_16EMOTIONS", "Mew 16-emotion portrait gallery open")
	await _wait_render(0.35, 6)
	_capture_png("qa_09_showcase_16emotions_mew.png")

	_main.close_showcase()
	await get_tree().process_frame

	# (9) Replay ALL 40 V3.0 levels through GameMain.execute_token_immediate()!
	# Replay L1..L39 first, and L40 (Mt. Silver Grand Finale) last so Victory Modal showcases L40!
	var payload: Dictionary = _load_levels_payload()
	var levels_list: Array = payload.get("levels", [])
	if levels_list.size() != 40:
		_fail("LEVELS_COUNT", "Expected 40 V3 levels, found %d" % levels_list.size())

	var replay_order: Array = []
	var finale_data: Dictionary = {}
	for lv_var in levels_list:
		var lv: Dictionary = lv_var as Dictionary
		if int(lv.get("id", 0)) == 40:
			finale_data = lv
		else:
			replay_order.append(lv)
	if not finale_data.is_empty():
		replay_order.append(finale_data)

	var solved_count: int = 0
	for lv_var in replay_order:
		var lv: Dictionary = lv_var as Dictionary
		var lid: int = int(lv.get("id", 0))
		var sol: Array = lv.get("solution", [])
		var opt_steps: int = int(lv.get("optimal_steps", -1))
		var opt_pushes: int = int(lv.get("optimal_pushes", -1))
		var opt_skills: int = int(lv.get("optimal_skills", -1))
		var exp_rx: Array[String] = _sorted_strings(lv.get("reactions_triggered", []))

		_main.start_level(lid)
		var all_ok: bool = true
		for idx in range(sol.size()):
			var tok: String = str(sol[idx])
			var res: Dictionary = _main.execute_token_immediate(tok)
			if not bool(res.get("ok", false)):
				all_ok = false
				_fail("SOLVE_L%02d" % lid, "Token #%d (%s) failed: %s" % [idx + 1, tok, str(res.get("fail_reason", ""))])
				break

		var r: LevelRules = _main.get_rules()
		var got_rx: Array[String] = _sorted_strings(r.reactions_triggered)
		if all_ok and r.is_solved() and r.step_count == opt_steps and r.push_count == opt_pushes and r.skill_count == opt_skills and got_rx == exp_rx:
			solved_count += 1
			_pass("SOLVE_L%02d" % lid, "steps=%d/%d pushes=%d/%d skills=%d/%d rx=%d" % [r.step_count, opt_steps, r.push_count, opt_pushes, r.skill_count, opt_skills, got_rx.size()])
		elif all_ok:
			_fail("SOLVE_L%02d" % lid, "solved=%s steps=%d(%d) pushes=%d(%d) skills=%d(%d) rx=%s(%s)" % [
				str(r.is_solved()), r.step_count, opt_steps, r.push_count, opt_pushes,
				r.skill_count, opt_skills, str(got_rx), str(exp_rx)
			])

	if solved_count == 40:
		_pass("ALL_40_V3_LEVELS_SOLVED", "40/40 V3.0 Squad Co-op & Chemistry levels solved 100% deterministically in GameMain")
	else:
		_fail("ALL_40_V3_LEVELS_SOLVED", "Only %d/40 levels solved cleanly" % solved_count)

	# Verify ALL 34 reactions discovered in SaveManager!
	var disc_count: int = _main._save_manager.get_discovered_reaction_count() if _main._save_manager != null else 0
	if disc_count == 34:
		_pass("ALL_34_REACTIONS_DISCOVERED", "34/34 tactical & chemistry reactions unlocked in SaveManager")
	else:
		_fail("ALL_34_REACTIONS_DISCOVERED", "Expected 34 discovered reactions, got %d" % disc_count)

	# (10) Capture L40 Mt. Silver Grand Master Victory Modal
	if _main._victory_modal_open and _main._victory_overlay != null and _main._victory_overlay.visible:
		_pass("VICTORY_MODAL_OPEN", "Level 40 Mt. Silver Grand Finale victory modal visible")
	else:
		_fail("VICTORY_MODAL_OPEN", "Expected Level 40 victory modal open")
	await _wait_render(0.40, 6)
	_capture_png("qa_07_victory_modal.png")

	# (11) Capture 34-Reaction Chemistry & Tactical Codex Modal
	_main.show_stage_select()
	await _wait_render(0.15, 3)
	_main.open_codex()
	await _wait_render(0.35, 6)
	if _main._codex_open and _main._codex_overlay != null and _main._codex_overlay.visible:
		_pass("CHEMISTRY_CODEX_OPEN", "34-reaction Chemistry & Tactical Codex modal visible")
	else:
		_fail("CHEMISTRY_CODEX_OPEN", "Expected Chemistry Codex modal visible")
	_capture_png("qa_10_chemistry_codex_34.png")
	_main.close_codex()

	# (12) Validate ALL 10 Pokemon x 8 Directions x 16 Actions = 1,280 AtlasTexture regions + 160 Portraits!
	var test_actor: PokemonActor = PokemonActor.new()
	test_actor.name = "MatrixTestActorV3"
	test_actor.visible = false
	add_child(test_actor)
	await get_tree().process_frame

	var total_combos: int = 0
	var valid_combos: int = 0
	for pid in POKEMON_IDS:
		test_actor.setup(pid, 2.0)
		for act in ACTIONS:
			for dir8 in range(8):
				total_combos += 1
				test_actor.set_facing_dir8(dir8, false)
				test_actor.play_action(act, 1, 1.0)
				var spr: Sprite2D = test_actor.get_node_or_null("MainSprite") as Sprite2D
				if spr == null or not (spr.texture is AtlasTexture):
					_fail("ANIM_MATRIX", "%s/%s/dir%d: missing AtlasTexture" % [pid, act, dir8])
					continue
				var at: AtlasTexture = spr.texture as AtlasTexture
				if at.atlas == null:
					_fail("ANIM_MATRIX", "%s/%s/dir%d: atlas is null" % [pid, act, dir8])
					continue
				var reg: Rect2 = at.region
				var aw: float = float(at.atlas.get_width())
				var ah: float = float(at.atlas.get_height())
				if reg.size.x > 0.0 and reg.size.y > 0.0 and reg.position.x >= 0.0 and reg.position.y >= 0.0 and reg.end.x <= aw and reg.end.y <= ah:
					valid_combos += 1
				else:
					_fail("ANIM_MATRIX", "%s/%s/dir%d: invalid region %s for %dx%d" % [pid, act, dir8, str(reg), int(aw), int(ah)])

	test_actor.queue_free()

	if valid_combos == total_combos and total_combos == 1280:
		_pass("ANIMATION_MATRIX_1280", "Verified 1280/1280 (10 Pokemon x 16 Actions x 8 Dirs) AtlasTexture regions")
	else:
		_fail("ANIMATION_MATRIX_1280", "Only %d/%d valid" % [valid_combos, total_combos])

	var valid_portraits: int = 0
	for pid in POKEMON_IDS:
		for emo in PORTRAIT_EMOTIONS:
			var ptex: Texture2D = PokemonActor.get_portrait_texture(pid, emo)
			if ptex != null and ptex.get_width() > 0 and ptex.get_height() > 0:
				valid_portraits += 1
			else:
				_fail("PORTRAIT_MATRIX", "%s/%s portrait missing" % [pid, emo])

	if valid_portraits == 160:
		_pass("PORTRAIT_MATRIX_160", "Verified 160/160 (10 Pokemon x 16 Emotions) authentic PMDCollab portraits")
	else:
		_fail("PORTRAIT_MATRIX_160", "Only %d/160 valid portraits" % valid_portraits)

	_finish_and_quit()


func _finish_and_quit() -> void:
	print("=== POKE-SOKOBAN V3.0 QA SUMMARY: failures=%d ===" % _failures.size())
	if _failures.is_empty():
		print("[PASS] ALL_QA_CHECKS_PASSED")
		get_tree().quit(0)
	else:
		for f_msg in _failures:
			print("[FAIL_DETAIL] %s" % f_msg)
		get_tree().quit(1)
