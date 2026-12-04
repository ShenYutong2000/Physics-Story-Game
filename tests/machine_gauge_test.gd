extends "res://tests/support/story_test.gd"

const MACHINE := preload("res://scenes/machine_room.tscn")


func _run() -> void:
	_reset_story()
	state.save_path_override = "user://gauge-test-%d.json" % OS.get_process_id()
	state.persistence_enabled = true
	state.flags["machine_intro_seen"] = true
	var room: Node2D = await _open_scene(MACHINE)
	room._set_walkway(true)
	room.kath.position.x = room.get_node("Gauge").approach_x
	await _tap(KEY_E)
	room._confirm_gauge_reading()
	await create_timer(0.1).timeout
	await _tap(KEY_ESCAPE)
	await create_timer(0.4).timeout
	if room.mode != &"roam" or not room.camera.is_at_rest() or state.flags.get("machine_baseline_recorded", false):
		_fail("Cancelling during the push-in recorded progress or left the camera locked.")
		return
	await _tap(KEY_E)
	await create_timer(0.5).timeout
	var focus: CanvasLayer = room.gauge_focus
	if not is_equal_approx(focus.marker, focus.OLD_POS):
		_fail("A fresh reading did not start at yesterday's mark.")
		return
	if not focus.home_plate.visible or not focus.record_label.visible or focus.recorded_label.visible:
		_fail("The evening spread did not show its live home plate and recording control.")
		return
	if not await _capture("01-gauge-open"):
		return
	await _tap(KEY_ENTER)
	if state.flags.get("machine_baseline_recorded", false) or room.pending_gauge_line != "D08_RETRY" or room.ui.caption_text.text != room.Lines.text("D08"):
		_fail("An unchanged pencil recorded automatically or interrupted D08.")
		return
	room.ui.caption_panel.visible = false
	room._process(0)
	if room.ui.caption_text.text != "Let me look again." or not is_equal_approx(focus.marker, focus.OLD_POS):
		_fail("Retry moved the pencil or failed to explain the retry.")
		return
	if not await _capture("02-gauge-retry"):
		return
	await _hold_on(room, KEY_LEFT, 0.2)
	if focus.marker >= focus.OLD_POS:
		_fail("Holding Left failed to move the pencil.")
		return
	await _tap(KEY_ESCAPE)
	await create_timer(0.4).timeout
	await _tap(KEY_E)
	await create_timer(0.5).timeout
	if not is_equal_approx(focus.marker, focus.OLD_POS):
		_fail("An unconfirmed mark survived closing the view.")
		return
	for _step in 8:
		await _tap(KEY_RIGHT)
	var keyboard_mark: float = focus.marker
	if not await _capture("03-gauge-pencil"):
		return
	await _tap(KEY_ENTER)
	if not state.flags.get("machine_baseline_recorded", false) or not is_equal_approx(state.flags["machine_baseline_pos"], keyboard_mark) or not focus.recorded:
		_fail("Keyboard confirmation failed or replaced the player's mark.")
		return
	room.ui.caption_panel.visible = false
	room._process(0)
	if room.ui.caption_text.text != room.Lines.text("D09"):
		_fail("Successful recording did not wait for and show D09.")
		return
	await create_timer(0.35).timeout
	if room.ui.caption_panel.get_global_rect().intersects(focus.record_label.get_global_rect()) or room.ui.caption_panel.get_global_rect().intersects(focus.instruction_label.get_global_rect()):
		_fail("The reaction caption covers the recording control.")
		return
	if not await _capture("04-gauge-recorded"):
		return
	await _tap(KEY_ENTER)
	if state.notes.size() != 1:
		_fail("Repeated confirmation duplicated a note.")
		return
	if not state.resume_checkpoint():
		_fail("The successful reading was not saved immediately.")
		return
	await process_frame
	room = current_scene
	room._inspect(room.get_node("Gauge"))
	await create_timer(0.5).timeout
	if not room.gauge_focus.recorded or not is_equal_approx(room.gauge_focus.marker, keyboard_mark) \
			or not room.gauge_focus.recorded_label.visible or room.gauge_focus.record_label.visible:
		_fail("Reloading lost the player's exact pencil mark.")
		return
	if not await _capture("05-gauge-reopened"):
		return
	room.queue_free()
	await process_frame
	_reset_story()
	state.persistence_enabled = false
	state.flags["machine_intro_seen"] = true
	room = await _open_scene(MACHINE)
	room._inspect(room.get_node("Gauge"))
	await create_timer(0.5).timeout
	focus = room.gauge_focus
	var from: Vector2 = focus.PAGE_CENTER + Vector2.from_angle(lerpf(-PI, 0, focus.OLD_POS)) * focus.PAGE_RADIUS
	var to: Vector2 = focus.PAGE_CENTER + Vector2.from_angle(lerpf(-PI, 0, focus.CURRENT_POS + 0.02)) * focus.PAGE_RADIUS
	await _drag_on(room, from, to)
	if not await _capture("06-gauge-mouse-pencil"):
		return
	room._unhandled_input(_mouse_button(focus.RECORD_RECT.get_center(), true))
	if not state.flags.get("machine_baseline_recorded", false) or not is_equal_approx(state.flags["machine_baseline_pos"], focus.CURRENT_POS + 0.02):
		_fail("Dragging and clicking Record reading failed.")
		return
	room.queue_free()
	await process_frame
	_reset_story()
	state.flags["machine_baseline_recorded"] = true
	state.add_note_once(&"machine-reading", "Machine-room reading", "Previous record")
	room = await _open_scene(MACHINE)
	room._inspect(room.get_node("Gauge"))
	await create_timer(0.5).timeout
	if not room.gauge_focus.recorded or not is_equal_approx(state.flags["machine_baseline_pos"], room.GaugeFocus.CURRENT_POS) or room.ui.caption_panel.visible:
		_fail("A legacy reading failed to restore silently.")
		return
	if not "CONFIRMED" in state.notes[0]["body"]:
		_fail("The legacy notebook entry lost the recorded Castle home status.")
		return
	room.queue_free()
	await process_frame
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(state.save_path_override + suffix))
	_pass("keyboard, mouse, retry, interruption, exact saved mark, legacy restore, captions")
