extends "res://tests/support/story_test.gd"

const MACHINE := preload("res://scenes/machine_room.tscn")
const EVENING_MARK := 0.64


func _run() -> void:
	_reset_story()
	state.save_path_override = "user://alarm-reading-test-%d.json" % OS.get_process_id()
	state.persistence_enabled = true
	state.pending_spawn_tag = &"from-hall"
	state.flags.merge({
		"dawn_reached": true,
		"machine_baseline_recorded": true,
		"machine_baseline_pos": EVENING_MARK,
		"line_D09": true,
		"machine_intro_seen": true,
		"machine_incident_active": true,
	})
	var room := await _open_scene(MACHINE)
	if room.mode != &"roam" or not room.kath.controls_enabled or state.flags.get("line_D28", false):
		_fail("Dawn entry interrupted movement or explained the gauge before the player saw it.")
		return
	if not await _capture("01-dawn-entry"):
		return
	room.kath.position.x = 1210
	await _tap(KEY_UP)
	await create_timer(1.1).timeout
	if not room.on_platform:
		_fail("The dawn route did not reach the duty platform.")
		return
	room.kath.position.x = room.get_node("Gauge").approach_x
	await _tap(KEY_E)
	await _tap(KEY_ESCAPE)
	await create_timer(0.45).timeout
	if room.mode != &"roam" or state.flags.get("machine_alarm_gauge_compared", false):
		_fail("Leaving during the push-in counted as a completed observation.")
		return
	var dial: Vector2 = room.get_canvas_transform() * Vector2(1100, 380)
	room._unhandled_input(_mouse_button(dial, true))
	await create_timer(0.95).timeout
	var view: CanvasLayer = room.gauge_focus
	if not (view.comparing and view.has_baseline and is_equal_approx(view.marker, EVENING_MARK)
		and view.live_angle > view.RED_START and state.flags.get("line_D28", false)):
		_fail("The comparison did not show the actual saved mark, high live needle and D28.")
		return
	if not await _capture("02-live-comparison"):
		return
	await _tap(KEY_ENTER)
	await _tap(KEY_LEFT)
	if not is_equal_approx(view.marker, EVENING_MARK):
		_fail("Comparison input rewrote the evening mark.")
		return
	if not state.resume_checkpoint():
		_fail("The comparison could not be loaded immediately.")
		return
	await scene_changed
	room = current_scene
	room._set_walkway(true)
	room.kath.position.x = room.get_node("Gauge").approach_x
	await _tap(KEY_E)
	await create_timer(0.48).timeout
	if room.gauge_focus.notebook_arrival != 1.0 or room.ui.caption_panel.visible:
		_fail("The saved comparison replayed D28 or the notebook arrival.")
		return
	await _tap(KEY_ESCAPE)
	await create_timer(0.42).timeout
	room.kath.position.x = 974
	await _tap(KEY_E)
	await _tap(KEY_TAB)
	await create_timer(0.48).timeout
	if room.observation.kind != &"controls" or room.observation.selected != 1 or not room.observation.screen.visible:
		_fail("The response guide could not be read from the working controls.")
		return
	if not await _capture("03-control-guide"):
		return
	await _tap(KEY_ESCAPE)
	await create_timer(0.42).timeout
	# Start a legacy response without a comparison record, and stop before reading.
	state.flags.erase("machine_alarm_gauge_compared")
	state.flags.erase("line_D28")
	state.flags.erase("machine_baseline_pos")
	room.kath.position.x = 1210
	await _tap(KEY_E)
	room._close_dialogue(false)
	if not state.flags.get("incident_drive_stopped", false):
		_fail("The stop required a prior reading or a guide visit.")
		return
	if not state.resume_checkpoint():
		_fail("Stopping the supply did not leave a checkpoint.")
		return
	await scene_changed
	room = current_scene
	room._set_walkway(true)
	room.kath.position.x = room.get_node("Gauge").approach_x
	await _tap(KEY_E)
	await create_timer(0.93).timeout
	if not (room.gauge_focus.comparing and room.gauge_focus.supply_stopped
		and is_equal_approx(room.gauge_focus.marker, room.GaugeFocus.CURRENT_POS)
		and is_equal_approx(room.gauge_focus.live_angle, room.NEEDLE_RESTED) and not state.flags.get("line_D28", false)):
		_fail("A stopped legacy save showed a false high needle or lost its fallback mark.")
		return
	if not await _capture("04-stopped-status"):
		return
	state.persistence_enabled = false
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(state.save_path_override + suffix)
	room.queue_free()
	await process_frame
	await process_frame
	_pass("Dawn arrival, saved mark, cancellation, optional guide, and stop-first legacy restore")
