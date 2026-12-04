extends "res://tests/support/story_test.gd"

const HALL: PackedScene = preload("res://scenes/library_hall.tscn")


func _run() -> void:
	if not root.has_node("PrologueState"):
		var test_state := Node.new()
		test_state.name = "PrologueState"
		test_state.set_script(load("res://scripts/prologue_state.gd"))
		root.add_child(test_state)
	state.notes.clear()
	state.flags.clear()
	state.pending_spawn_tag = &""
	var hall := HALL.instantiate()
	root.add_child(hall)
	current_scene = hall
	await process_frame

	hall._close_dialogue(false)
	hall._record(&"archive-door")
	hall._record(&"clock-housing")
	hall._finish_round_if_ready(false)
	if not state.hall_checks_complete() or hall.mode != &"roam":
		_fail("Three hall observations did not unlock the machine-room lead.")
		return
	hall._close_dialogue(true)
	hall.kath.position.x = 120.0
	# Physical F traverses the action handler before the old scene unloads.
	await _tap_key(KEY_E)
	await create_timer(0.4).timeout
	var room := current_scene
	if room == null or room.name != "MachineRoom" or room.kath.position.x != room.ENTRY_X:
		_fail("Hall exit did not load the Machine Room at its entry point.")
		return
	if room.mode != &"roam" or not room.kath.controls_enabled:
		_fail("Machine-room entry prevented free movement.")
		return
	room._close_dialogue(false)
	room.kath.position.x = 120.0
	await _tap_key(KEY_E)
	hall = current_scene
	if hall == null or hall.name != "LibraryHall" or hall.mode != &"dialogue" \
		or not state.flags.get("early_return_cue_seen", false) or state.flags.get("machine_baseline_recorded", false):
		_fail("Returning early did not preserve the unfinished reading and show its reminder.")
		return
	hall._close_dialogue(false)
	await _tap_key(KEY_E)
	await create_timer(0.4).timeout
	room = current_scene
	if room == null or room.name != "MachineRoom" or room.mode != &"roam":
		_fail("Re-entering the Machine Room replayed its introduction or lost the entrance.")
		return
	room.kath.position.x = room.get_node("PlatformSteps").approach_x
	await _tap_key(KEY_UP)
	await create_timer(1.1).timeout
	room.kath.position.x = room.get_node("Gauge").approach_x
	await _tap_key(KEY_E)
	if room.mode != &"gauge" or not room.gauge_focus.screen.visible:
		_fail("Gauge comparison view did not open.")
		return
	room._unhandled_input(_key(KEY_ESCAPE))
	await create_timer(0.4).timeout
	if state.flags.get("machine_baseline_recorded", false) or room.mode != &"roam":
		_fail("Leaving the gauge view with Escape incorrectly recorded a reading.")
		return
	room._inspect(room.get_node("Gauge"))
	await create_timer(0.45).timeout
	for _step in 8:
		await _tap(KEY_RIGHT)
	room._confirm_gauge_reading()
	if not state.flags.get("machine_baseline_recorded", false) or not state.has_note(&"machine-reading"):
		_fail("Confirmed gauge reading was not recorded.")
		return
	room._close_dialogue(true)
	room._inspect(room.get_node("Gauge"))
	room._confirm_gauge_reading()
	if state.notes.filter(func(note: Dictionary) -> bool: return note["id"] == &"machine-reading").size() != 1:
		_fail("Reopening the gauge duplicated the note.")
		return
	room._unhandled_input(_key(KEY_ESCAPE))
	await create_timer(0.4).timeout
	room.kath.position.x = room.get_node("PlatformSteps").approach_x
	await _tap_key(KEY_DOWN)
	await create_timer(1.1).timeout
	room.kath.position.x = 120.0
	await _tap_key(KEY_E)
	hall = current_scene
	await create_timer(0.6).timeout
	if hall == null or hall.name != "LibraryHall" or hall.kath.position.x != 120.0:
		_fail("Machine-room return did not restore the Hall beside its entrance.")
		return
	if state.notes.size() != 4 or not state.flags.get("hall_return_cue_seen", false):
		_fail("Hall observations or the one-time return cue were lost.")
		return
	hall._advance_dialogue()
	hall._advance_dialogue()
	hall._unhandled_input(_key(KEY_J))
	hall._unhandled_input(_key(KEY_RIGHT))
	if not hall.round_book.records.pages.any(func(page: Dictionary) -> bool: return page["id"] == &"machine-reading"):
		_fail("Notes did not show separate hall and machine-room progress: ")
		return
	hall._unhandled_input(_key(KEY_J))
	await create_timer(FOCUS_OUT).timeout
	await _tap_key(KEY_E)
	await create_timer(0.4).timeout
	room = current_scene
	room.kath.position.x = room.get_node("PlatformSteps").approach_x
	await _tap_key(KEY_UP)
	await create_timer(1.1).timeout
	room.kath.position.x = room.get_node("RouteDiagram").approach_x
	await _tap_key(KEY_E)
	await create_timer(0.5).timeout
	if not state.has_note(&"service-route"):
		_fail("Viewing the route diagram did not record its observation.")
		return
	await _tap(KEY_ESCAPE)
	await create_timer(0.4).timeout
	room._inspect(room.get_node("RouteDiagram"))
	await create_timer(0.5).timeout
	if state.notes.size() != 5:
		_fail("Reopening the route diagram duplicated its note.")
		return
	await _tap(KEY_ESCAPE)
	await create_timer(0.4).timeout
	room.kath.position.x = room.get_node("PlatformSteps").approach_x
	await _tap_key(KEY_DOWN)
	await create_timer(1.1).timeout
	room.kath.position.x = 120.0
	await _tap_key(KEY_E)
	hall = current_scene
	if hall.mode != &"roam" or state.notes.size() != 5:
		_fail("A later return replayed the roof leak cue or duplicated observations.")
		return
	print("WEEK3_SMOKE_OK: room travel, early return, cancellable baseline, unique notes, one-time cues")
	hall.get_node("HallAmbience").stop()
	hall.queue_free()
	state.queue_free()
	for i in 4:
		await process_frame
	quit(0)


func _tap_key(code: int) -> void:
	await process_frame
	Input.parse_input_event(_key(code))
	await process_frame
	var release := _key(code)
	release.pressed = false
	Input.parse_input_event(release)
	await process_frame
