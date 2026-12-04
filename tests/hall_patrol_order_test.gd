extends "res://tests/support/story_test.gd"
## Step 10: every door, window and clock order, modal interruptions, and the machine-room handoff.

const HALL: PackedScene = preload("res://scenes/library_hall.tscn")
const ORDERS := [
	["door", "clock", "window"], ["door", "window", "clock"],
	["clock", "door", "window"], ["clock", "window", "door"],
	["window", "door", "clock"], ["window", "clock", "door"],
]


func _run() -> void:
	state.persistence_enabled = false
	for order in ORDERS:
		state.flags.clear()
		state.notes.clear()
		state.pending_spawn_tag = &""
		var hall: Node2D = await _new_hall()
		var expected_ids: Array[StringName] = []
		var checks := [false, false, false]
		if not await _check_modal_interruptions(hall, state):
			return
		for task in order:
			checks[["door", "window", "clock"].find(task)] = true
			if task == "clock":
				if not await _do_clock(hall, state):
					return
				expected_ids.append(&"clock-housing")
			else:
				hall._inspect(hall.archive_door if task == "door" else hall.high_window)
				await create_timer(FOCUS_IN).timeout
				await _hold_on(hall, KEY_E, SLIDE_HOLD)
				hall._unhandled_input(_key(KEY_ESCAPE))
				await create_timer(FOCUS_OUT).timeout
				if checks[0] and checks[1]:
					expected_ids.append(&"archive-door")
			if state.hall_task_checks() != checks or hall.rounds_tag.count != checks.count(true) or not _main_notes_match(state, expected_ids) or state.hall_checks_complete() != (checks.count(true) == 3):
				_fail("Wrong progress after %s in %s." % [task, order])
				return
			hall._unhandled_input(_key(KEY_J))
			if hall.round_book.tasks != checks or state.has_note(&"duty-keys"):
				_fail("Pocket checklist disagrees with the room.")
				return
			hall._unhandled_input(_key(KEY_ESCAPE))
			await create_timer(FOCUS_OUT).timeout
		if not await _read_completed_round(hall, state):
			return
		if not state.hall_checks_complete() or not _main_notes_match(state, expected_ids):
			_fail("A filed patrol lost its original discovery order.")
			return
		if not await _check_revisit(hall, state):
			return
		if order == ORDERS[0]:
			hall.kath.position.x = 760.0
			if not await _capture("step10-patrol-complete"):
				return
			hall.kath.position.x = 120.0
			hall._inspect(hall.archive_door)
			await create_timer(0.4).timeout
			var machine: Node = current_scene
			if machine == hall or machine.name != "MachineRoom" or state.weather_phase() != &"rain":
				_fail("The filed archive door did not enter the rainy machine room.")
				return
			if not await _capture("step10-machine-entry"):
				return
			machine.queue_free()
		else:
			hall.queue_free()
		await process_frame
	print("HALL_PERMUTATION_PLAYTHROUGH_OK: 6 task paths, cancellation, pause, journal, repeat, filing, revisit, machine entry")
	quit(0)


func _check_modal_interruptions(hall: Node2D, state: Node) -> bool:
	hall.kath.position.x = 476.0
	hall._unhandled_input(_key(KEY_ESCAPE))
	if hall.mode != &"paused" or hall.kath.controls_enabled:
		_fail("Esc in the hall did not pause movement.")
		return false
	hall._unhandled_input(_key(KEY_E))
	if hall.mode != &"paused":
		_fail("E opened a hotspot through pause.")
		return false
	hall._unhandled_input(_key(KEY_ENTER))
	hall._unhandled_input(_key(KEY_J))
	hall._unhandled_input(_key(KEY_RIGHT))
	if hall.mode != &"round_book" or not hall.round_book.screen.visible or hall.ui.journal != null:
		_fail("The empty journal could not be opened after pause.")
		return false
	hall._unhandled_input(_key(KEY_ESCAPE))
	await create_timer(FOCUS_OUT).timeout
	if hall.mode != &"roam":
		_fail("Esc did not return from the journal to exploration.")
		return false
	hall._inspect(hall.high_window)
	await create_timer(FOCUS_IN).timeout
	hall._unhandled_input(_key(KEY_ESCAPE))
	await create_timer(FOCUS_OUT).timeout
	if hall.mode != &"roam" or state.flags.get("hall_window_fixed", false):
		_fail("Esc on an untouched window changed the fixture state.")
		return false
	return true


func _do_clock(hall: Node2D, state: Node) -> bool:
	hall._inspect(hall.get_node("OldClock"))
	await create_timer(FOCUS_IN).timeout
	await _approach_clock(hall)
	Input.parse_input_event(_key(KEY_E))
	await create_timer(3.8).timeout
	Input.parse_input_event(_release(KEY_E))
	await create_timer(FOCUS_IN).timeout
	if not state.has_note(&"clock-housing") or not hall.clock_motion.wound:
		_fail("Holding E did not wind the clock.")
		return false
	hall._unhandled_input(_key(KEY_ESCAPE))
	await create_timer(FOCUS_OUT).timeout
	if hall.mode == &"dialogue":
		hall._unhandled_input(_key(KEY_ENTER))
	return true


func _read_completed_round(hall: Node2D, state: Node) -> bool:
	hall._unhandled_input(_key(KEY_J))
	await create_timer(FOCUS_IN).timeout
	if hall.mode != &"round_book" or not hall.round_book.tasks.all(func(done: bool) -> bool: return done):
		_fail("The completed checklist did not show three live checks.")
		return false
	hall._unhandled_input(_key(KEY_ENTER))
	await process_frame
	if not state.flags.get("hall_round_filed", false) or not state.has_note(&"evening-round-filed"):
		_fail("The completed page lost its saved state.")
		return false
	hall._unhandled_input(_key(KEY_ESCAPE))
	await create_timer(FOCUS_OUT).timeout
	if hall.mode == &"dialogue":
		hall._unhandled_input(_key(KEY_ENTER))
	return true


func _check_revisit(hall: Node2D, state: Node) -> bool:
	var note_count: int = state.notes.size()
	for part in [hall.high_window, hall.get_node("OldClock")]:
		hall._inspect(part)
		await create_timer(FOCUS_IN).timeout
		if not hall.focus.completed:
			_fail("A completed prop reopened in its initial state.")
			return false
		hall._unhandled_input(_key(KEY_E))
		hall._unhandled_input(_key(KEY_ESCAPE))
		await create_timer(FOCUS_OUT).timeout
		if hall.mode == &"dialogue":
			hall._unhandled_input(_key(KEY_ENTER))
	if state.notes.size() != note_count:
		_fail("Repeating a completed prop duplicated a note.")
		return false
	return true


func _main_notes_match(state: Node, expected: Array[StringName]) -> bool:
	var actual: Array[StringName] = []
	for entry in state.notes:
		if entry["id"] in state.HALL_NOTE_IDS:
			actual.append(entry["id"])
	return actual == expected
