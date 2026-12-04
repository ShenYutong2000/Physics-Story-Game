extends "res://tests/support/story_test.gd"

const ROOM: PackedScene = preload("res://scenes/kath_room.tscn")
const HALL: PackedScene = preload("res://scenes/library_hall.tscn")
const UPPER: PackedScene = preload("res://scenes/upper_stacks.tscn")
const MACHINE: PackedScene = preload("res://scenes/machine_room.tscn")


func _run() -> void:
	state.notes.clear()
	state.flags.clear()
	state.pending_spawn_tag = &"from-upper-stacks"
	for note_id in state.HALL_NOTE_IDS:
		state.add_note_once(note_id, String(note_id), "Checked")
	state.flags["hall_round_filed"] = true
	state.add_note_once(&"newton-note", "A torn page", "F = ma")
	state.flags["machine_baseline_recorded"] = true
	state.flags["stacks_page_collected"] = true
	state.flags["stacks_case_open"] = true
	state.flags["stacks_bucket_moved"] = true
	state.flags["stacks_intro_seen"] = true
	state.flags["machine_intro_seen"] = true
	for index in 4:
		state.flags["stacks_sketch_%d" % index] = "[[0.25,0.35],[0.56,0.54],[0.74,0.79]]"

	var room := ROOM.instantiate()
	root.add_child(room)
	current_scene = room
	await process_frame
	room._close_dialogue(false)
	room.kath.position.x = 1281.0
	room._interact()
	if not state.flags.get("room_lamp_on", false) or room.lamp.frame != 1:
		_fail("The desk lamp did not switch on.")
		return
	room._close_dialogue(false)
	room.kath.position.x = 1028.0
	room._interact()
	if room.mode != &"comparison":
		_fail("The notebook comparison did not open.")
		return
	room._unhandled_input(_key(KEY_ESCAPE))
	if state.flags.get("room_notebook_compared", false):
		_fail("Escaping the comparison should cancel the notebook record.")
		return
	room._interact()
	for step in 12:
		room._unhandled_input(_key(KEY_LEFT))
	room._unhandled_input(_key(KEY_ENTER))
	if not state.flags.get("room_notebook_compared", false) or not state.has_note(&"notebook-match"):
		_fail("Confirming the page did not record the notebook match.")
		return
	room._unhandled_input(_key(KEY_ESCAPE))
	room._unhandled_input(_mouse_button(room.get_canvas_transform() * Vector2(1040, 538), true))
	if not state.flags.get("room_notes_tidied", false) or room.mode != &"roam":
		_fail("Tidy notes did not save immediately while leaving Kath free to walk.")
		return
	if not await _capture("01-tidy-notes"):
		return
	room.kath.position.x = 560.0
	room._unhandled_input(_key(KEY_E))
	if room.mode != &"rest_choice" or room.rest_view.yes_selected:
		_fail("The bed should offer a choice with No selected.")
		return
	if not await _capture("02-rest-choice"):
		return
	room._unhandled_input(_key(KEY_ENTER))
	if room.mode != &"roam" or state.flags.get("dawn_reached", false):
		_fail("Declining rest changed the time.")
		return
	var settings: Node = root.get_node("GameSettings")
	var interact_key: int = settings.key_bindings["interact"]
	settings._bind_key("interact", KEY_K)
	room._unhandled_input(_mouse_button(room.get_canvas_transform() * Vector2(558, 612), true))
	room._unhandled_input(_key(KEY_ESCAPE))
	if room.mode != &"roam":
		_fail("Esc did not dismiss the rest prompt.")
		return
	room._unhandled_input(_key(KEY_K))
	room._unhandled_input(_key(KEY_LEFT))
	room._unhandled_input(_key(KEY_ENTER))
	settings._bind_key("interact", interact_key)
	if room.mode != &"resting" or not state.flags.get("line_D25", false):
		_fail("Confirming rest did not start D25.")
		return
	room._unhandled_input(_key(KEY_ESCAPE))
	if not state.flags.get("dawn_reached", false) or room.far.texture.resource_path.find("archive-dawn-city") < 0:
		_fail("Resting did not transition the world to dawn.")
		return
	if not await _capture("03-dawn-room"):
		return
	room.kath.position.x = 100.0
	room._unhandled_input(_key(KEY_E))
	if room.mode != &"roam" or not state.flags.get("line_D_ROOM_PACK_REMINDER", false):
		_fail("The unpacked dawn exit should give a non-blocking reminder.")
		return
	room.kath.position.x = 1028.0
	room._unhandled_input(_key(KEY_E))
	room._unhandled_input(_key(KEY_ESCAPE))
	if state.flags.get("room_bag_packed", false) or room.mode != &"roam":
		_fail("Cancelling packing should leave the papers on the desk.")
		return
	room._unhandled_input(_mouse_button(room.get_canvas_transform() * Vector2(1040, 538), true))
	if room.mode != &"packing":
		_fail("The desk did not accept a second packing attempt.")
		return
	if not capture_dir.is_empty():
		room.room_motion.pause()
		if not await _capture("04-pack-observations"):
			return
		room.room_motion.play()
	await create_timer(1.35).timeout
	if not state.flags.get("room_bag_packed", false) or room.satchel.frame != 1:
		_fail("Packing the satchel did not persist.")
		return
	room._close_dialogue(false)
	room.kath.position.x = 100.0
	room._interact()
	if room.mode != &"travel":
		_fail("Packing did not open the room door.")
		return
	await scene_changed
	var upper := current_scene
	if upper == null or upper.name != "UpperStacks" or not state.flags.get("prologue_departure_ready", false):
		_fail("The prepared route did not return to the Upper Stacks.")
		return
	if upper.far.texture.resource_path.find("archive-dawn-city") < 0:
		_fail("The Upper Stacks window did not retain the dawn state.")
		return
	upper.kath.position.x = 500.0
	upper._interact()
	await scene_changed
	var hall := current_scene
	if hall == null or hall.name != "LibraryHall" or state.flags.get("machine_incident_active", false) or hall.mode != &"roam":
		_fail("Returning to the Hall should leave a playable quiet beat before the alarm.")
		return
	if hall.far.texture.resource_path.find("archive-dawn-city") < 0:
		_fail("The Hall did not retain the dawn background.")
		return
	if not await _capture("05-quiet-hall"):
		return
	hall.dawn_alarm_delay = 1.0
	await create_timer(1.05).timeout
	if not state.flags.get("machine_incident_active", false) or state.flags.get("line_D26", false):
		_fail("The alarm should sound and activate the incident before D26.")
		return
	await create_timer(0.65).timeout
	if not state.flags.get("line_D26", false) or hall.mode != &"roam":
		_fail("The alarm caption should start without taking away movement.")
		return
	if not await _capture("06-alarm"):
		return
	hall._unhandled_input(_key(KEY_ESCAPE))
	if hall.mode != &"paused":
		_fail("The Hall could not pause after the dawn alarm.")
		return
	hall._unhandled_input(_key(KEY_ESCAPE))
	hall._inspect(hall.archive_door)
	await create_timer(0.4).timeout
	var machine := current_scene
	if machine == null or machine.name != "MachineRoom":
		_fail("The Hall archive door did not enter the active Machine Room incident.")
		return
	machine._close_dialogue(false)
	machine.kath.position.x = 1136.0
	machine._inspect(machine.get_node("NormalControls"))
	if machine.mode != &"console":
		_fail("The emergency control console did not open.")
		return
	await create_timer(0.45).timeout
	machine._unhandled_input(_key(KEY_E))
	machine._unhandled_input(_key(KEY_RIGHT))
	machine._unhandled_input(_key(KEY_RIGHT))
	machine._unhandled_input(_key(KEY_E))
	if not state.flags.get("incident_valve_two_open", false) or not state.flags.get("incident_valve_four_open", false):
		_fail("The console did not operate levers 2 and 4 in sequence.")
		return
	await create_timer(0.6).timeout
	if not is_equal_approx(machine.needle.rotation, machine.NEEDLE_UNLOADED):
		_fail("Isolating the feed did not settle the needle at the unloaded reading.")
		return
	machine._unhandled_input(_key(KEY_ESCAPE))
	machine._inspect(machine.return_exit)
	for i in 3:
		await process_frame
	hall = current_scene
	if hall == null or hall.name != "LibraryHall":
		_fail("The player could not leave during the active incident.")
		return
	hall._inspect(hall.archive_door)
	await create_timer(0.4).timeout
	machine = current_scene
	if machine == null or machine.name != "MachineRoom" \
		or machine.lever_two.frame != 1 or machine.lever_four.frame != 1 \
		or not is_equal_approx(machine.needle.rotation, machine.NEEDLE_UNLOADED):
		_fail("Re-entering the Machine Room did not restore the incident state.")
		return
	machine._set_walkway(true)
	machine.kath.position.x = machine.stop_hotspot.approach_x
	machine._process(0.0)
	machine._unhandled_input(_key(KEY_E))
	if not state.flags.get("incident_drive_stopped", false):
		_fail("The emergency stop did not stop the local drive.")
		return
	await _publish_bridge_warning(machine)
	await _observe_and_save(machine)
	if not state.flags.get("incident_tilt_observed", false) or not state.flags.get("incident_complete", false) or not state.has_note(&"castle-alarm"):
		_fail("The remote castle tilt did not finish and record its observed result.")
		return
	if state.castle_pose != &"tilted" or not is_equal_approx(state.castle_pose_angle_radians(), deg_to_rad(12.0)):
		_fail("The incident did not leave the shared castle pose at a 12-degree tilt.")
		return
	var incident_note := state.notes.back() as Dictionary
	if incident_note.get("title", "") != "Remote tilt observed" \
		or incident_note.get("body", "").find("do not yet know whether these failures share a cause") < 0 \
		or incident_note.get("body", "").find("own ring drive") < 0:
		_fail("The incident note did not preserve the observation and uncertainty about the cause.")
		return
	if machine.mode != &"roam":
		_fail("The incident notebook did not return control to Kath.")
		return
	machine._inspect(machine.return_exit)
	for i in 3:
		await process_frame
	hall = current_scene
	if hall == null or hall.name != "LibraryHall" or not state.flags.get("incident_return_line_seen", false):
		_fail("The completed incident did not return to the Hall with its one-time follow-up.")
		return
	if hall.dialogue_lines.is_empty() or not hall.dialogue_lines[0].contains("still tilted"):
		_fail("The Hall return dialogue did not describe the wing's tilted pose.")
		return
	hall._close_dialogue(false)
	hall._inspect(hall.archive_door)
	await create_timer(0.4).timeout
	machine = current_scene
	if machine == null or machine.name != "MachineRoom":
		_fail("The completed incident did not allow travel back into the Machine Room.")
		return
	machine.kath.position.x = 1540.0
	machine._inspect(machine.service_road_exit)
	for i in 3:
		await process_frame
	var road = current_scene
	if road == null or road.name != "ServiceRoad" \
		or not is_equal_approx(road.castle_wing_pivot.rotation, state.castle_pose_angle_radians()):
		_fail("The completed incident did not open a road with the shared tilted castle pose.")
		return
	road._close_dialogue(false)
	road.kath.position.x = 1210.0
	road._unhandled_input(_key(KEY_E))
	await _hold_on(road, KEY_E, 0.82)
	await create_timer(1.28).timeout
	road.kath.position.x = 1580.0
	road._process(road.END_BEAT)
	if road.mode != &"chapter_end":
		_fail("The chapter card did not follow the first Castle arrival dialogue.")
		return
	road._unhandled_input(_key(KEY_ENTER))
	for i in 3:
		await process_frame
	var control = current_scene
	if control == null or control.name != "CastleControlWalkway" or state.castle_pose != &"tilted":
		_fail("The real incident route did not enter the Control Walkway in the tilted stage.")
		return
	control._close_overlay()
	control.kath.position.x = 150.0
	control._process(0.0)
	control._unhandled_input(_key(KEY_E))
	for i in 3:
		await process_frame
	road = current_scene
	if road == null or road.name != "ServiceRoad" or road.mode != &"roam":
		_fail("The real incident route could not return from the Control Walkway.")
		return
	road.queue_free()
	await process_frame
	for flag_name in ["incident_valve_two_open", "incident_valve_four_open", "incident_valves_complete", "incident_drive_stopped", "incident_bridge_warning_sent", "incident_tilt_started", "incident_tilt_observed", "incident_complete"]:
		state.flags[flag_name] = false
	state.pending_spawn_tag = &""
	var early_stop_machine := MACHINE.instantiate()
	root.add_child(early_stop_machine)
	current_scene = early_stop_machine
	await process_frame
	early_stop_machine.kath.position.x = early_stop_machine.stop_hotspot.approach_x
	early_stop_machine._inspect(early_stop_machine.stop_hotspot)
	if not state.flags.get("incident_drive_stopped", false):
		_fail("The early-stop recovery path did not stop the drive first.")
		return
	early_stop_machine._close_dialogue(false)
	early_stop_machine.kath.position.x = 1136.0
	early_stop_machine._inspect(early_stop_machine.get_node("NormalControls"))
	await create_timer(0.45).timeout
	early_stop_machine._unhandled_input(_key(KEY_E))
	early_stop_machine._unhandled_input(_key(KEY_RIGHT))
	early_stop_machine._unhandled_input(_key(KEY_RIGHT))
	early_stop_machine._unhandled_input(_key(KEY_E))
	early_stop_machine._unhandled_input(_key(KEY_ESCAPE))
	await create_timer(0.42).timeout
	await _publish_bridge_warning(early_stop_machine)
	await _observe_and_save(early_stop_machine)
	if not state.flags.get("incident_complete", false):
		_fail("Operating both valves after an early stop did not complete recovery.")
		return
	print("WEEK5_SMOKE_OK: comparison cancel/confirm, dawn, packing, alarm, pause, feed isolation, incident re-entry, both stop orders, warning, remote castle tilt")
	early_stop_machine.queue_free()
	state.queue_free()
	for i in 4:
		await process_frame
	quit(0)


func _publish_bridge_warning(machine: Node) -> void:
	machine._inspect(machine.get_node("BridgeWarning"))
	await create_timer(0.45).timeout
	machine._unhandled_input(_key(KEY_E))
	machine._unhandled_input(_key(KEY_ESCAPE))
	await create_timer(0.42).timeout


func _observe_and_save(machine: Node) -> void:
	machine._inspect(machine.get_node("WatchWindow"))
	await create_timer(4.05).timeout
	machine._unhandled_input(_key(KEY_E))
	await create_timer(0.48).timeout
	machine._unhandled_input(_key(KEY_ENTER))
	machine._unhandled_input(_key(KEY_ESCAPE))
	await create_timer(0.42).timeout
