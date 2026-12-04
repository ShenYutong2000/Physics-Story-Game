extends "res://tests/support/story_test.gd"

const MACHINE := preload("res://scenes/machine_room.tscn")


func _run() -> void:
	_reset_story()
	state.persistence_enabled = false
	state.pending_spawn_tag = &"from-hall"
	var room: Node2D = await _open_scene(MACHINE)
	if room.mode != &"roam" or not room.kath.controls_enabled or room.wick.reaction_time <= 0:
		_fail("Normal machine-room entry blocked walking or lost Wick's glance.")
		return
	if not await _capture("00-duty-room"):
		return
	room.kath.position.x = 1200
	if room.nearest_hotspot(1105) != null:
		_fail("A console control was reachable from the lower floor.")
		return
	await _tap(KEY_UP)
	await create_timer(0.51).timeout
	if room.mode != &"stairs" or room.kath.position.y >= room.FLOOR_Y or room.kath.position.y <= room.DECK_Y:
		_fail("Kath did not walk over the intermediate platform treads.")
		return
	paused = true
	var ascent_captured := await _capture("05-platform-ascent")
	paused = false
	if not ascent_captured:
		return
	await create_timer(0.65).timeout
	if not room.on_platform or not is_equal_approx(room.kath.position.y, room.DECK_Y):
		_fail("The stairs did not lead to the painted platform.")
		return
	room.kath.position.x = room.get_node("Gauge").approach_x
	room.kath.animated_sprite.flip_h = false
	if not await _capture("06-workbench-scale"):
		return
	room.kath.position.x = 1040
	for part in 4:
		room._unhandled_input(_mouse_button(Vector2(999 + part * 36, 449), true))
		if room.mode != &"observation" or room.observation.selected != part:
			_fail("Clicking the painted handle did not select its matching control.")
			return
		await _tap(KEY_ESCAPE)
		await create_timer(0.4).timeout
	room.kath.position.x = room.get_node("NormalControls").approach_x
	await _tap(KEY_E)
	await create_timer(0.5).timeout
	if room.mode != &"observation" or room.observation.kind != &"controls":
		_fail("The numbered controls did not open their read-only view.")
		return
	for index in 5:
		await _tap(KEY_E)
		await _tap(KEY_RIGHT)
	if state.flags.get("incident_valve_two_open", false) or state.flags.get("incident_valve_four_open", false) or state.flags.get("incident_drive_stopped", false) or state.hall_checks_complete() or state.has_note(&"emergency-procedure"):
		_fail("Normal observation operated equipment or required the hall notice.")
		return
	if not await _capture("01-normal-controls"):
		return
	room._unhandled_input(_mouse_button(Vector2(535, 585), true))
	if room.observation.selected != 4:
		_fail("The pointer did not select the local drive stop.")
		return
	await _tap(KEY_ESCAPE)
	await create_timer(0.4).timeout
	room.kath.position.x = room.get_node("RouteDiagram").approach_x
	await _tap(KEY_E)
	await create_timer(0.1).timeout
	await _tap(KEY_ESCAPE)
	await create_timer(0.4).timeout
	if state.has_note(&"service-route") or not room.camera.is_at_rest():
		_fail("Cancelling the route push-in recorded its note or trapped the camera.")
		return
	await _tap(KEY_E)
	await create_timer(0.5).timeout
	if not state.has_note(&"service-route"):
		_fail("Looking at the route did not add its optional note.")
		return
	while room.ui.caption_panel.visible and room.ui.caption_text.text != room.Lines.text("D10"):
		await process_frame
	await process_frame
	room._process(0)
	if not state.flags.get("line_D10", false):
		_fail("The route view did not play D10 after the equipment reaction.")
		return
	if not capture_dir.is_empty():
		room.ui.caption_deadline = Time.get_ticks_msec() + 7000
	await create_timer(0.3).timeout
	if not await _capture("02-route-diagram"):
		return
	var before: Vector2 = room.observation.pan
	Input.action_press("move_right")
	await create_timer(0.2).timeout
	Input.action_release("move_right")
	if room.observation.pan.x >= before.x:
		_fail("The keyboard did not pan the route.")
		return
	before = room.observation.pan
	var press := _mouse_button(Vector2(800, 400), true)
	room._unhandled_input(press)
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(70, 35)
	room._unhandled_input(motion)
	room._unhandled_input(_mouse_button(Vector2(870, 435), false))
	if room.observation.pan == before:
		_fail("The mouse did not pan the route.")
		return
	if not await _capture("03-route-panned"):
		return
	await _tap(KEY_ESCAPE)
	await create_timer(0.4).timeout
	room._inspect(room.get_node("RouteDiagram"))
	await create_timer(0.5).timeout
	if state.notes.size() != 1:
		_fail("Reopening the optional route duplicated a note.")
		return
	await _tap(KEY_ESCAPE)
	await create_timer(0.4).timeout
	room.kath.position.x = room.get_node("WatchWindow").approach_x
	await _tap(KEY_E)
	await create_timer(0.5).timeout
	if room.mode != &"window" or not room.observation.screen.visible or state.notes.size() != 1:
		_fail("The window did not open as an optional view.")
		return
	if not capture_dir.is_empty():
		room.ui.hide_caption()
	if not await _capture("07-observation-window"):
		return
	await _tap(KEY_ESCAPE)
	await create_timer(0.4).timeout
	room._unhandled_input(_mouse_button(Vector2(1530, 300), true))
	if room.mode != &"window":
		_fail("Clicking the painted window did not open the same view.")
		return
	await _tap(KEY_ESCAPE)
	await create_timer(0.4).timeout
	room.kath.position.x = 1318
	room._unhandled_input(_mouse_button(Vector2(1250, 715), true))
	await create_timer(0.51).timeout
	if room.mode != &"stairs" or room.kath.position.y >= room.FLOOR_Y or room.kath.position.y <= room.DECK_Y:
		_fail("Clicking the platform steps did not walk Kath down.")
		return
	paused = true
	var descent_captured := await _capture("08-platform-descent")
	paused = false
	if not descent_captured:
		return
	await create_timer(0.65).timeout
	if room.on_platform or not is_equal_approx(room.kath.position.y, room.FLOOR_Y):
		_fail("The stair descent did not restore ground-level roaming.")
		return
	room.kath.position.x = room.service_road_exit.approach_x
	room._unhandled_input(_mouse_button(Vector2(1550, 647), true))
	if current_scene != room or room.mode != &"roam" or room.ui.caption_text.text != room.Lines.text("D10"):
		_fail("Clicking the side door at night did not identify the route without leaving the duty room.")
		return
	room.queue_free()
	await process_frame
	_reset_story()
	state.flags["hall_intro_seen"] = true
	state.flags["hall_round_filed"] = true
	state.flags["hall_rain_started"] = true
	state.pending_spawn_tag = &"from-machine-room"
	var hall: Node2D = await _new_hall()
	if state.upper_stacks_unlocked() or state.flags.get("hall_return_cue_seen", false) or state.weather_phase() == &"heavy":
		_fail("Returning before a baseline triggered the upstairs lead.")
		return
	hall.queue_free()
	await process_frame
	state.flags["machine_baseline_recorded"] = true
	state.flags["machine_baseline_pos"] = 0.61
	state.flags["hall_checklist_discovered"] = true
	state.pending_spawn_tag = &"from-machine-room"
	state.save_path_override = "user://machine-observation-%d.json" % OS.get_process_id()
	state.persistence_enabled = true
	hall = await _new_hall()
	await create_timer(0.6).timeout
	if hall.mode != &"roam" or not hall.kath.controls_enabled:
		_fail("The upstairs lead blocked free movement.")
		return
	if not state.upper_stacks_unlocked() or not state.flags.get("line_D11", false) or not state.flags.get("hall_return_cue_seen", false):
		_fail("The recorded return lost the non-blocking drip and upstairs lead.")
		return
	if state.weather_phase() != &"heavy" or hall.return_cue_seconds <= 0 or hall.wick.reaction_time <= 0 or hall.effects_player.stream != hall.DRIP_SOUND:
		_fail("The return lost the storm, drip sound, camera cue or Wick's attention.")
		return
	if not capture_dir.is_empty():
		hall.ui.caption_deadline = Time.get_ticks_msec() + 7000
	if not await _capture("04-drip-upstairs"):
		return
	if not state.resume_checkpoint():
		_fail("The upstairs lead was not saved.")
		return
	await process_frame
	hall = current_scene
	await create_timer(0.6).timeout
	if hall.return_cue_seconds != 0 or hall.ui.caption_text.text == hall.Lines.text("D11") or state.weather_phase() != &"heavy":
		_fail("Reloading replayed the return cue or lost the storm.")
		return
	hall.queue_free()
	await process_frame
	state.persistence_enabled = false
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(state.save_path_override + suffix))
	_pass("read-only equipment, notice, keyboard/mouse map, cancelled view, early return, saved D11")
