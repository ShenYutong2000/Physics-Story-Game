extends Node
## Story state, single-slot checkpoints, and first-play timing.

# The old combined openings note plus the clock still proves a complete round.
const HALL_NOTE_IDS := [&"archive-door", &"clock-housing"]
const ROUND_NAMES := ["Secure the Door", "Fasten the High Window", "Wind the Old Clock"]
const CASTLE_POSE_ORDER := [&"upright", &"tilted", &"inverted", &"restored"]
const CASTLE_POSE_ANGLES_DEGREES := {
	&"upright": 0.0,
	&"tilted": 12.0,
	&"inverted": 180.0,
	&"restored": 0.0,
}
const SAVE_VERSION := 2
const SAVE_PATH := "user://footnotes-chapter1-save.json"
const STORY_SCENES := [
	"res://scenes/library_hall.tscn",
	"res://scenes/machine_room.tscn",
	"res://scenes/upper_stacks.tscn",
	"res://scenes/kath_room.tscn",
	"res://scenes/service_road.tscn",
	"res://scenes/castle_control_walkway.tscn",
	"res://scenes/chapter1_inverted_room.tscn",
	"res://scenes/chapter1_maintenance_shaft.tscn",
	"res://scenes/chapter1_engine_room.tscn",
	"res://scenes/chapter1_observatory.tscn",
]

var notes: Array[Dictionary] = []
var flags: Dictionary = {}
var pending_spawn_tag: StringName = &""
var castle_pose: StringName = &"upright"
var persistence_enabled := false
var save_path_override := ""
var play_seconds := 0.0
var chapter1_start_seconds := -1.0
var chapter1_finish_seconds := -1.0
var guide_objective_id := ""
var guide_progress_signature := ""
var guide_hint_level := 0
var guide_idle_seconds := 0.0
var guide_reminder_shown := false
var _checkpoint_timer := 0.0
var _last_checkpoint_signature := ""


func _process(delta: float) -> void:
	if not persistence_enabled:
		return
	var scene := get_tree().current_scene
	if scene == null or not STORY_SCENES.has(scene.scene_file_path):
		return
	var mode: StringName = scene.get("mode")
	if mode != &"paused":
		play_seconds += delta
	if chapter1_start_seconds < 0.0 and scene.scene_file_path == "res://scenes/castle_control_walkway.tscn":
		chapter1_start_seconds = play_seconds
	if chapter1_finish_seconds < 0.0 and flags.get("chapter1_complete", false):
		chapter1_finish_seconds = play_seconds
		var elapsed := roundi(chapter1_elapsed_seconds())
		print("CHAPTER_I_PLAYTIME: %02d:%02d (excludes pauses)" % [floori(elapsed / 60.0), elapsed % 60])
		save_checkpoint(scene.scene_file_path)
	if mode not in [&"roam", &"paused", &"chapter_end"]:
		return
	_checkpoint_timer += delta
	if _checkpoint_timer >= 5.0:
		_checkpoint_timer = 0.0
		save_checkpoint(scene.scene_file_path)


func _input(event: InputEvent) -> void:
	if not persistence_enabled or not event is InputEventKey or not event.pressed or event.echo or event.keycode != KEY_Q:
		return
	var scene := get_tree().current_scene
	if scene == null or not STORY_SCENES.has(scene.scene_file_path) or scene.get("mode") != &"paused":
		return
	get_viewport().set_input_as_handled()
	if save_checkpoint(scene.scene_file_path):
		get_tree().quit()
	else:
		var ui := scene.get_node_or_null("HallUI")
		if ui != null:
			ui.show_save_error()


func start_new_game() -> void:
	notes.clear()
	flags.clear()
	flags["hall_checklist_discovered"] = false
	pending_spawn_tag = &""
	castle_pose = &"upright"
	play_seconds = 0.0
	chapter1_start_seconds = -1.0
	chapter1_finish_seconds = -1.0
	reset_guide_progress()
	_checkpoint_timer = 0.0
	_last_checkpoint_signature = ""
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_save_path() + suffix))
	persistence_enabled = true
	travel_to(STORY_SCENES[0], &"")


func has_checkpoint() -> bool:
	return not _read_checkpoint().is_empty()


func resume_checkpoint() -> bool:
	var saved := _read_checkpoint()
	if saved.is_empty():
		return false
	var restored_notes: Array[Dictionary] = []
	for entry in saved["notes"]:
		# Retire the separate engraved-cover page without disturbing other pages or winding progress.
		if entry["id"] == "clock-inner-cover":
			continue
		restored_notes.append({"id": StringName(entry["id"]), "title": entry["title"], "body": entry["body"]})
	notes = restored_notes
	flags = saved["flags"].duplicate(true)
	flags.erase("hall_clock_cover_open")
	flags.erase("line_O05")
	if flags.has("shaft_rescue_phase"):
		flags["shaft_rescue_phase"] = StringName(flags["shaft_rescue_phase"])
	castle_pose = StringName(saved["castle_pose"])
	play_seconds = float(saved["play_seconds"])
	chapter1_start_seconds = float(saved["chapter1_start_seconds"])
	chapter1_finish_seconds = float(saved["chapter1_finish_seconds"])
	reset_guide_progress()
	pending_spawn_tag = StringName(saved["spawn_tag"])
	_checkpoint_timer = 0.0
	_last_checkpoint_signature = ""
	persistence_enabled = true
	var error := get_tree().change_scene_to_file(saved["scene"])
	if error != OK:
		persistence_enabled = false
		pending_spawn_tag = &""
		push_error("Unable to resume scene '%s' (error %d)." % [saved["scene"], error])
		return false
	return true


func reset_guide_progress() -> void:
	guide_objective_id = ""
	guide_progress_signature = ""
	guide_hint_level = 0
	guide_idle_seconds = 0.0
	guide_reminder_shown = false


func chapter1_elapsed_seconds() -> float:
	if chapter1_start_seconds < 0.0:
		return 0.0
	return maxf(0.0, (chapter1_finish_seconds if chapter1_finish_seconds >= 0.0 else play_seconds) - chapter1_start_seconds)


func save_checkpoint(scene_path: String, spawn_tag: StringName = &"") -> bool:
	if not persistence_enabled or not STORY_SCENES.has(scene_path):
		return false
	var serialized_notes: Array[Dictionary] = []
	for entry in notes:
		serialized_notes.append({"id": String(entry["id"]), "title": entry["title"], "body": entry["body"]})
	var serialized_flags := flags.duplicate(true)
	for key in serialized_flags:
		if serialized_flags[key] is StringName:
			serialized_flags[key] = String(serialized_flags[key])
	var snapshot := {
		"version": SAVE_VERSION,
		"scene": scene_path,
		"spawn_tag": String(spawn_tag),
		"castle_pose": String(castle_pose),
		"flags": serialized_flags,
		"notes": serialized_notes,
		"play_seconds": play_seconds,
		"chapter1_start_seconds": chapter1_start_seconds,
		"chapter1_finish_seconds": chapter1_finish_seconds,
	}
	var encoded := JSON.stringify(snapshot)
	if encoded == _last_checkpoint_signature and FileAccess.file_exists(_save_path()):
		return true
	var temporary_path := _save_path() + ".tmp"
	var file := FileAccess.open(temporary_path, FileAccess.WRITE)
	if file == null:
		push_error("Could not write story checkpoint (error %d)." % FileAccess.get_open_error())
		return false
	file.store_string(encoded)
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		push_error("Could not finish story checkpoint (error %d)." % write_error)
		return false
	var target := ProjectSettings.globalize_path(_save_path())
	var temporary := ProjectSettings.globalize_path(temporary_path)
	var backup := ProjectSettings.globalize_path(_save_path() + ".bak")
	if FileAccess.file_exists(_save_path()):
		if _read_checkpoint_path(_save_path()).is_empty():
			# Keep the last good backup when replacing a damaged primary.
			var damaged_error := DirAccess.remove_absolute(target)
			if damaged_error != OK:
				push_error("Could not replace damaged checkpoint (error %d)." % damaged_error)
				return false
		else:
			DirAccess.remove_absolute(backup)
			var backup_error := DirAccess.rename_absolute(target, backup)
			if backup_error != OK:
				push_error("Could not protect previous checkpoint (error %d)." % backup_error)
				return false
	var replace_error := DirAccess.rename_absolute(temporary, target)
	if replace_error != OK:
		if FileAccess.file_exists(_save_path() + ".bak"):
			DirAccess.rename_absolute(backup, target)
		push_error("Could not replace story checkpoint (error %d)." % replace_error)
		return false
	_last_checkpoint_signature = encoded
	return true


func _read_checkpoint() -> Dictionary:
	var primary := _read_checkpoint_path(_save_path())
	if not primary.is_empty():
		return primary
	return _read_checkpoint_path(_save_path() + ".bak")


func _read_checkpoint_path(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary or parsed.get("version") != SAVE_VERSION:
		return {}
	if not parsed.get("scene") is String or not STORY_SCENES.has(parsed["scene"]) or not ResourceLoader.exists(parsed["scene"]):
		return {}
	if not parsed.get("spawn_tag") is String or not parsed.get("castle_pose") is String or not CASTLE_POSE_ORDER.has(StringName(parsed["castle_pose"])):
		return {}
	if not parsed.get("flags") is Dictionary or not parsed.get("notes") is Array:
		return {}
	for key in parsed["flags"]:
		if not key is String or typeof(parsed["flags"][key]) not in [TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING]:
			return {}
	for progress_key in ["shaft_basket_progress", "shaft_load_preload", "engine_return_progress"]:
		if parsed["flags"].has(progress_key):
			var progress: Variant = parsed["flags"][progress_key]
			if typeof(progress) not in [TYPE_INT, TYPE_FLOAT] or float(progress) < 0.0 or float(progress) > 1.0:
				return {}
	for entry in parsed["notes"]:
		if not entry is Dictionary or not entry.get("id") is String or not entry.get("title") is String or not entry.get("body") is String:
			return {}
	var seen_notes := {}
	for entry in parsed["notes"]:
		if seen_notes.has(entry["id"]):
			return {}
		seen_notes[entry["id"]] = true
	for field in ["play_seconds", "chapter1_start_seconds", "chapter1_finish_seconds"]:
		if not parsed.get(field) is float and not parsed.get(field) is int:
			return {}
	return parsed


func _save_path() -> String:
	return SAVE_PATH if save_path_override.is_empty() else save_path_override


func transition_castle_pose(next_pose: StringName) -> bool:
	var current_index := CASTLE_POSE_ORDER.find(castle_pose)
	var next_index := CASTLE_POSE_ORDER.find(next_pose)
	if next_index < 0:
		push_error("Unknown castle pose '%s'." % next_pose)
		return false
	if next_pose == castle_pose:
		return true
	if current_index < 0 or next_index != current_index + 1:
		push_error("Invalid castle pose transition: '%s' to '%s'." % [castle_pose, next_pose])
		return false
	castle_pose = next_pose
	return true


func castle_pose_angle_radians(pose: StringName = &"") -> float:
	var resolved_pose := castle_pose if pose == &"" else pose
	if not CASTLE_POSE_ANGLES_DEGREES.has(resolved_pose):
		push_error("Unknown castle pose angle '%s'." % resolved_pose)
		return 0.0
	return deg_to_rad(float(CASTLE_POSE_ANGLES_DEGREES[resolved_pose]))


func add_note_once(note_id: StringName, title: String, body: String) -> bool:
	for note in notes:
		if note["id"] == note_id:
			return false
	notes.append({"id": note_id, "title": title, "body": body})
	return true


func has_note(note_id: StringName) -> bool:
	for note in notes:
		if note["id"] == note_id:
			return true
	return false


func hall_checklist_discovered() -> bool:
	if flags.has("hall_checklist_discovered"):
		return bool(flags["hall_checklist_discovered"])
	for key in ["hall_door_latched", "hall_window_fixed", "hall_clock_wound", "hall_clock_winding_progress", "hall_east_key_sorted", "hall_round_filed", "machine_baseline_recorded"]:
		if flags.get(key, false):
			return true
	for id in HALL_NOTE_IDS:
		if has_note(id):
			return true
	return has_note(&"evening-round-filed") or has_note(&"duty-keys")


func hall_task_checks() -> Array[bool]:
	# Read old checkpoints in place. A key arrangement is history, never a check.
	var filed: bool = flags.get("hall_round_filed", false) or flags.get("machine_baseline_recorded", false) or has_note(&"evening-round-filed")
	var openings := filed or has_note(&"archive-door")
	return [
		openings or flags.get("hall_door_latched", false),
		openings or flags.get("hall_window_fixed", false),
		filed or flags.get("hall_clock_wound", false) or has_note(&"clock-housing"),
	]


func hall_checks_complete() -> bool:
	return not hall_task_checks().has(false)


func weather_phase() -> StringName:
	if flags.get("dawn_reached", false):
		return &"dawn"
	if flags.get("hall_rain_heavy", false):
		return &"heavy"
	if flags.get("hall_rain_started", false):
		return &"rain"
	return &"prestorm"


func upper_stacks_unlocked() -> bool:
	return bool(flags.get("machine_baseline_recorded", false))


func room_preparation_complete() -> bool:
	return bool(flags.get("room_notebook_compared", false)) \
		and bool(flags.get("room_rested", false)) \
		and bool(flags.get("room_bag_packed", false))


func travel_to(scene_path: String, spawn_tag: StringName) -> void:
	pending_spawn_tag = spawn_tag
	var error := get_tree().change_scene_to_file(scene_path)
	if error != OK:
		pending_spawn_tag = &""
		push_error("Unable to open scene '%s' (error %d)." % [scene_path, error])
	else:
		if scene_path == "res://scenes/castle_control_walkway.tscn" and chapter1_start_seconds < 0.0:
			chapter1_start_seconds = play_seconds
		save_checkpoint(scene_path, spawn_tag)


func take_spawn_tag() -> StringName:
	var result := pending_spawn_tag
	pending_spawn_tag = &""
	return result
