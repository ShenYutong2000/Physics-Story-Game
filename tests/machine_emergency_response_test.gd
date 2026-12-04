extends "res://tests/support/story_test.gd"

const MACHINE := preload("res://scenes/machine_room.tscn")


func _run() -> void:
	_reset_story()
	state.save_path_override = "user://emergency-response-test-%d.json" % OS.get_process_id()
	state.persistence_enabled = true
	state.flags.merge({
		"dawn_reached": true,
		"machine_baseline_recorded": true,
		"machine_baseline_pos": 0.64,
		"machine_alarm_gauge_compared": true,
		"machine_intro_seen": true,
		"machine_incident_active": true,
	})
	var room := await _open_scene(MACHINE)
	room._set_walkway(true)
	room.kath.position.x = room.get_node("BridgeWarning").approach_x
	await _tap(KEY_E)
	await create_timer(0.44).timeout
	await _tap(KEY_E)
	if state.flags.get("incident_bridge_warning_sent", false):
		_fail("The bridge signal accepted transmission before local controls were secured.")
		return
	await _close_view(room)
	room.kath.position.x = room.get_node("NormalControls").approach_x
	await _tap(KEY_E)
	await create_timer(0.44).timeout
	await _tap(KEY_E)
	await create_timer(0.54).timeout
	if not state.flags.get("incident_valve_two_open", false) or room.relay.playing or room.motor_speed != 1.0 or room.needle.rotation <= room.GaugeFocus.RED_START:
		_fail("HOLD response was incorrect: mode=%s, selected=%s, confirmed=%s, relay=%s, motor=%s, angle=%s." % [
			room.mode, room.observation.selected, state.flags.get("incident_valve_two_open", false),
			room.relay.playing, room.motor_speed, room.needle.rotation,
		])
		return
	if not await _capture("01-hold"):
		return
	room._unhandled_input(_mouse_button(room.observation.PARTS[3].get_center(), true))
	await create_timer(0.54).timeout
	if not state.flags.get("incident_valves_complete", false) or not is_equal_approx(room.needle.rotation, room.NEEDLE_UNLOADED):
		_fail("Clicking ISOLATE did not settle the unloaded reading.")
		return
	if not await _capture("02-isolated"):
		return
	room._unhandled_input(_mouse_button(room.observation.PARTS[4].get_center(), true))
	await create_timer(0.28).timeout
	if not state.flags.get("incident_drive_stopped", false) or room.motor_speed >= 1.0 or room.motor_speed <= 0.0 or not room.motor_audio.playing:
		_fail("The stop did not start the visible, audible coast.")
		return
	await _close_view(room)
	await create_timer(1.35).timeout
	if room.motor_speed != 0.0 or room.motor_audio.playing or state.flags.get("incident_tilt_started", false):
		_fail("Local stop did not settle quietly in the room.")
		return
	if not await _capture("03-stopped-room"):
		return
	room.kath.position.x = room.get_node("BridgeWarning").approach_x
	await _tap(KEY_E)
	await create_timer(0.44).timeout
	room._unhandled_input(_mouse_button(room.observation.SEND_WARNING.get_center(), true))
	if not state.flags.get("incident_bridge_warning_sent", false) or state.flags.get("incident_complete", false):
		_fail("The warning did not acknowledge independently of the castle observation.")
		return
	await create_timer(0.28).timeout
	if not await _capture("04-bridge-receipt"):
		return
	if not state.resume_checkpoint():
		_fail("The warning receipt could not be loaded immediately.")
		return
	await scene_changed
	room = current_scene
	if not room._warning_sent() or room.motor_audio.playing or room.motor_speed != 0.0 or not is_equal_approx(room.needle.rotation, room.NEEDLE_RESTED):
		_fail("The checkpoint restarted equipment or lost the bridge receipt.")
		return
	for flag in ["incident_valve_two_open", "incident_valve_four_open", "incident_valves_complete", "incident_drive_stopped", "incident_bridge_warning_sent"]:
		state.flags.erase(flag)
	room = await _open_scene(MACHINE)
	room._set_walkway(true)
	room.kath.position.x = room.get_node("NormalControls").approach_x
	await _tap(KEY_E)
	await create_timer(0.46).timeout
	room._unhandled_input(_mouse_button(room.observation.PARTS[3].get_center(), true))
	await create_timer(0.52).timeout
	if not state.flags.get("incident_valve_four_open", false) or state.flags.get("incident_valve_two_open", false) or not is_equal_approx(room.needle.rotation, room.NEEDLE_UNLOADED):
		_fail("ISOLATE was not independently operable before HOLD.")
		return
	if not state.resume_checkpoint():
		_fail("A single latched handle did not save on its own.")
		return
	await scene_changed
	room = current_scene
	if room.lever_four.frame != 1 or room.lever_two.frame != 0 or room.motor_speed != 1.0:
		_fail("Restoring an isolation-only checkpoint changed another control.")
		return
	room._set_walkway(true)
	room.kath.position.x = room.get_node("NormalControls").approach_x
	await _tap(KEY_E)
	await create_timer(0.46).timeout
	room._unhandled_input(_mouse_button(room.observation.PARTS[1].get_center(), true))
	await create_timer(0.53).timeout
	if not state.flags.get("incident_valves_complete", false) or not is_equal_approx(room.needle.rotation, room.NEEDLE_UNLOADED):
		_fail("HOLD after isolation restored load or lost the original latch.")
		return
	state.persistence_enabled = false
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(state.save_path_override + suffix)
	_pass("Both lever orders, coast, keyboard and mouse, warning, and immediate restoration")


func _close_view(room: Node) -> void:
	room._unhandled_input(_key(KEY_ESCAPE))
	await create_timer(0.42).timeout
