class_name SaveManager
extends RefCounted

const SAVE_PATH: String = "user://poke_sokoban_save.json"
const SAVE_VERSION: int = 3
const TOTAL_REACTION_COUNT: int = 34

var save_path: String = SAVE_PATH
var persistence_enabled: bool = true
var save_version: int = SAVE_VERSION
var selected_pokemon_id: String = "0025"
var bgm_enabled: bool = true
var sfx_enabled: bool = true
var discovered_reactions: Array[String] = []
var cleared: Dictionary = {}

var _last_clear_summary: Dictionary = {}


func _to_sorted_unique_string_array(raw: Variant) -> Array[String]:
	var out: Array[String] = []
	if not (raw is Array):
		return out
	var seen: Dictionary = {}
	for item_var: Variant in (raw as Array):
		if not (item_var is String or item_var is StringName):
			continue
		var s: String = str(item_var).strip_edges()
		if s.is_empty() or seen.has(s):
			continue
		seen[s] = true
		out.append(s)
	out.sort()
	return out


func _copy_string_array(src: Array[String]) -> Array[String]:
	var copy: Array[String] = []
	for item: String in src:
		copy.append(item)
	return copy


func _merge_discovered_reactions(reactions: Array) -> Array[String]:
	var newly_discovered: Array[String] = []
	if reactions.is_empty():
		return newly_discovered
	var existing: Dictionary = {}
	for tag: String in discovered_reactions:
		existing[tag] = true
	var added_any: bool = false
	for item_var: Variant in reactions:
		if not (item_var is String or item_var is StringName):
			continue
		var tag: String = str(item_var).strip_edges()
		if tag.is_empty() or existing.has(tag):
			continue
		existing[tag] = true
		discovered_reactions.append(tag)
		newly_discovered.append(tag)
		added_any = true
	if added_any:
		discovered_reactions.sort()
		newly_discovered.sort()
	return newly_discovered


func _get_raw_record(level_id: int) -> Dictionary:
	var key: String = str(level_id)
	if cleared.has(key) and cleared[key] is Dictionary:
		return cleared[key] as Dictionary
	if cleared.has(level_id) and cleared[level_id] is Dictionary:
		return cleared[level_id] as Dictionary
	return {}


func load_save() -> void:
	save_version = SAVE_VERSION
	selected_pokemon_id = "0025"
	bgm_enabled = true
	sfx_enabled = true
	discovered_reactions.clear()
	cleared.clear()
	_last_clear_summary.clear()

	if not FileAccess.file_exists(save_path):
		return

	var file: FileAccess = FileAccess.open(save_path, FileAccess.READ)
	if file == null:
		return

	var raw_text: String = file.get_as_text()
	file.close()
	if raw_text.strip_edges().is_empty():
		return

	var parsed: Variant = JSON.parse_string(raw_text)
	if not (parsed is Dictionary):
		return

	var data: Dictionary = parsed as Dictionary
	var raw_ver: Variant = data.get("save_version", 1)
	var parsed_ver: int = int(raw_ver) if (raw_ver is int or raw_ver is float) else 1
	save_version = maxi(SAVE_VERSION, parsed_ver)

	var poke_val: Variant = data.get("selected_pokemon_id", "0025")
	if poke_val is String and not (poke_val as String).is_empty():
		selected_pokemon_id = poke_val as String

	bgm_enabled = bool(data.get("bgm_enabled", true))
	sfx_enabled = bool(data.get("sfx_enabled", true))

	discovered_reactions = _to_sorted_unique_string_array(data.get("discovered_reactions", []))

	var cleared_raw: Variant = data.get("cleared", {})
	if cleared_raw is Dictionary:
		var cleared_dict: Dictionary = cleared_raw as Dictionary
		for key_var: Variant in cleared_dict.keys():
			var rec_var: Variant = cleared_dict[key_var]
			if not (rec_var is Dictionary):
				continue
			var rec: Dictionary = rec_var as Dictionary
			var key_str: String = str(key_var)
			var best_stars: int = clampi(int(rec.get("stars", 1)), 1, 3)
			var best_steps: int = maxi(0, int(rec.get("steps", rec.get("best_steps", 0))))
			var best_pushes: int = maxi(0, int(rec.get("pushes", rec.get("best_pushes", 0))))
			var best_skills: int = maxi(0, int(rec.get("best_skills", 0)))
			var level_reactions: Array[String] = _to_sorted_unique_string_array(rec.get("reactions", []))
			var approaches_found: Array[String] = _to_sorted_unique_string_array(rec.get("approaches_found", []))
			cleared[key_str] = {
				"stars": best_stars,
				"steps": best_steps,
				"pushes": best_pushes,
				"best_steps": best_steps,
				"best_pushes": best_pushes,
				"best_skills": best_skills,
				"reactions": level_reactions,
				"approaches_found": approaches_found,
			}
			if not level_reactions.is_empty():
				_merge_discovered_reactions(level_reactions)


func save() -> void:
	if not persistence_enabled:
		return
	var payload: Dictionary = {
		"save_version": save_version,
		"selected_pokemon_id": selected_pokemon_id,
		"bgm_enabled": bgm_enabled,
		"sfx_enabled": sfx_enabled,
		"discovered_reactions": discovered_reactions,
		"cleared": cleared,
	}
	var json_text: String = JSON.stringify(payload, "  ")
	var file: FileAccess = FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		push_warning("SaveManager: failed to open save file for writing: %s" % save_path)
		return
	file.store_string(json_text)
	file.close()


func record_clear_detailed(
	level_id: int,
	steps: int,
	pushes: int,
	par_steps: int,
	skill_casts: int = 0,
	reactions: Array = [],
	approach_sig: String = ""
) -> Dictionary:
	var safe_steps: int = maxi(0, steps)
	var safe_pushes: int = maxi(0, pushes)
	var safe_skills: int = maxi(0, skill_casts)

	var earned_stars: int = 1
	var two_star_limit: int = int(ceil(float(par_steps) * 1.35))
	if safe_steps <= par_steps:
		earned_stars = 3
	elif safe_steps <= two_star_limit:
		earned_stars = 2

	var key: String = str(level_id)
	var prev: Dictionary = _get_raw_record(level_id)
	var was_cleared: bool = not prev.is_empty()
	var prev_stars: int = int(prev.get("stars", 0))
	var prev_steps: int = int(prev.get("steps", prev.get("best_steps", 0)))
	var prev_pushes: int = int(prev.get("pushes", prev.get("best_pushes", 0)))

	var best_stars: int = maxi(prev_stars, earned_stars) if was_cleared else earned_stars
	var best_steps: int = safe_steps if (not was_cleared or prev_steps <= 0) else mini(prev_steps, safe_steps)
	var best_pushes: int = safe_pushes if (not was_cleared or prev_pushes <= 0) else mini(prev_pushes, safe_pushes)
	var best_skills: int = safe_skills
	if was_cleared and prev.has("best_skills"):
		best_skills = mini(maxi(0, int(prev.get("best_skills", safe_skills))), safe_skills)

	var combined_reactions: Array = []
	if was_cleared and prev.get("reactions", null) is Array:
		for prev_r: Variant in (prev["reactions"] as Array):
			combined_reactions.append(prev_r)
	var clean_run_reactions: Array[String] = _to_sorted_unique_string_array(reactions)
	for run_r: String in clean_run_reactions:
		combined_reactions.append(run_r)
	var level_reactions: Array[String] = _to_sorted_unique_string_array(combined_reactions)

	var approaches_found: Array[String] = []
	if was_cleared:
		approaches_found = _to_sorted_unique_string_array(prev.get("approaches_found", []))
	var clean_sig: String = approach_sig.strip_edges()
	var is_new_approach: bool = false
	if not clean_sig.is_empty() and not approaches_found.has(clean_sig):
		approaches_found.append(clean_sig)
		approaches_found.sort()
		is_new_approach = true

	if cleared.has(level_id) and not cleared.has(key):
		cleared.erase(level_id)
	cleared[key] = {
		"stars": best_stars,
		"steps": best_steps,
		"pushes": best_pushes,
		"best_steps": best_steps,
		"best_pushes": best_pushes,
		"best_skills": best_skills,
		"reactions": level_reactions,
		"approaches_found": approaches_found,
	}

	var new_reactions: Array[String] = _merge_discovered_reactions(clean_run_reactions)
	var is_new_record: bool = (not was_cleared) or (earned_stars > prev_stars) or (prev_steps > 0 and safe_steps < prev_steps)

	_last_clear_summary = {
		"level_id": level_id,
		"stars": earned_stars,
		"best_stars": best_stars,
		"is_new_record": is_new_record,
		"new_reactions": new_reactions,
		"approaches_found_count": approaches_found.size(),
		"is_new_approach": is_new_approach,
	}

	save()
	return _last_clear_summary.duplicate(true)


func record_clear(
	level_id: int,
	steps: int,
	pushes: int,
	par_steps: int,
	skill_casts: int = 0,
	reactions: Array = [],
	approach_sig: String = ""
) -> int:
	var summary: Dictionary = record_clear_detailed(
		level_id,
		steps,
		pushes,
		par_steps,
		skill_casts,
		reactions,
		approach_sig
	)
	return int(summary.get("stars", 1))


func get_last_clear_summary() -> Dictionary:
	return _last_clear_summary.duplicate(true)


func record_reactions(reactions: Array) -> Array[String]:
	var newly_discovered: Array[String] = _merge_discovered_reactions(reactions)
	if not newly_discovered.is_empty():
		save()
	return newly_discovered


func get_discovered_reactions() -> Array[String]:
	return _copy_string_array(discovered_reactions)


func get_discovered_reaction_count() -> int:
	return discovered_reactions.size()


func get_level_approaches_count(level_id: int) -> int:
	var rec: Dictionary = _get_raw_record(level_id)
	if rec.is_empty():
		return 0
	var approaches_var: Variant = rec.get("approaches_found", [])
	if approaches_var is Array:
		return (approaches_var as Array).size()
	return 0


func get_chapter_stars(level_ids: Array) -> Vector2i:
	var earned: int = 0
	for lid_var: Variant in level_ids:
		var rec: Dictionary = _get_raw_record(int(lid_var))
		if not rec.is_empty():
			earned += clampi(int(rec.get("stars", 0)), 0, 3)
	return Vector2i(earned, level_ids.size() * 3)


func get_level_record(level_id: int) -> Dictionary:
	var rec: Dictionary = _get_raw_record(level_id)
	if not rec.is_empty():
		return rec.duplicate(true)
	return {}


func get_total_stars() -> int:
	var total: int = 0
	for rec_var: Variant in cleared.values():
		if rec_var is Dictionary:
			total += int((rec_var as Dictionary).get("stars", 0))
	return total


func get_cleared_count() -> int:
	return cleared.size()
