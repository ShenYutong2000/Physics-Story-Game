extends "res://tests/support/story_test.gd"
## Exercise the window through the hall, including the alternate observation target.


func _run() -> void:
	_reset_story()
	var hall := await _new_hall(false)
	hall._inspect(hall.high_window)
	await create_timer(0.9).timeout
	var focus: CanvasLayer = hall.focus
	var start: Vector2 = focus.config["gesture"]["grip"]
	var pivot: Vector2 = focus.config["gesture"]["pivot"]
	var sweep: float = focus.config["gesture"]["sweep"]
	var half := pivot + (start - pivot).rotated(sweep * 0.52)
	await _drag_on(hall, focus.stage.get_transform() * start, focus.stage.get_transform() * half)
	if focus.gesture.progress != 0.0 or not state.flags.get("line_D00", false):
		_fail("A drag before finding the checklist moved the window.")
		return
	hall._unhandled_input(_key(KEY_DOWN))
	await _tap(KEY_E)
	await create_timer(0.32).timeout
	if focus.touch_weight != 0.0 or state.flags.get("hall_notice_glass", false):
		_fail("Releasing before contact should cancel the reach.")
		return
	Input.parse_input_event(_key(KEY_E))
	await create_timer(2.0).timeout
	if not state.flags.get("hall_notice_glass", false) or not state.flags.get("line_O01", false) or not state.notes.is_empty() or hall._window_is_fixed():
		_fail("Touching the glass did not remain an independent observation.")
		return
	if not hall.ui.caption_panel.visible or hall.interaction_icon.visible \
			or not focus.primary_prompt.text.contains("Hold E to touch glass") \
			or hall.ui.caption_panel.get_global_rect().intersects(focus.primary_prompt.get_global_rect()):
		_fail("The glass observation text and the reaction caption need separate space.")
		return
	if focus.touch_weight != 1.0 or focus.mist_amount < 0.99 or focus.gesture.progress != 0.0:
		_fail("Holding the interaction key must keep the hand and mist on the pane without moving the catch.")
		return
	if not await _capture("03-glass"):
		return
	Input.parse_input_event(_release(KEY_E))
	await create_timer(0.31).timeout
	if focus.touch_weight != 0.0 or focus.mist_amount <= 0.0:
		_fail("The hand must withdraw before the condensation clears.")
		return
	if not await _capture("03b-release"):
		return
	await create_timer(focus.GLASS_CLEAR_SECONDS).timeout
	if focus.mist_amount != 0.0:
		_fail("Condensation remained after release.")
		return
	hall._unhandled_input(_mouse_button(focus.primary_prompt.get_global_rect().get_center(), true))
	await create_timer(0.65).timeout
	hall._unhandled_input(_mouse_button(Vector2.ZERO, false))
	await create_timer(0.35).timeout
	if focus.touch_weight != 0.0 or focus.mist_amount <= 0.0:
		_fail("Holding and releasing the clickable prompt should leave a fading trace.")
		return
	hall._unhandled_input(_key(KEY_UP))
	state.flags["hall_checklist_discovered"] = true
	hall._unhandled_input(_key(KEY_ESCAPE))
	await create_timer(FOCUS_OUT).timeout
	hall._inspect(hall.high_window)
	await create_timer(0.9).timeout
	if not await _capture("01-loose"):
		return
	await _drag_on(hall, focus.stage.get_transform() * start, focus.stage.get_transform() * half)
	if absf(focus.gesture.progress - 0.52) > 0.04 or hall._window_is_fixed():
		_fail("The pointer angle did not set a corresponding partial rotation.")
		return
	if not await _capture("02-turn"):
		return
	hall._unhandled_input(_key(KEY_ESCAPE))
	await create_timer(FOCUS_OUT).timeout
	hall._inspect(hall.high_window)
	await create_timer(FOCUS_IN).timeout
	if focus.gesture.progress != 0.0 or hall.window_catch_world.preview != 0.0:
		_fail("Leaving an unfinished turn left the sash partly latched.")
		return
	var end := pivot + (start - pivot).rotated(sweep)
	await _drag_on(hall, focus.stage.get_transform() * start, focus.stage.get_transform() * half)
	await _drag_on(hall, focus.stage.get_transform() * half, focus.stage.get_transform() * end)
	await create_timer(0.95).timeout
	if not hall._window_is_fixed() or not focus.completed or not state.flags.get("line_D04", false) or state.has_note(&"archive-door"):
		_fail("Resuming the curved drag did not seat the catch and play D04 once.")
		return
	if not await _capture("04-latched"):
		return
	var target := Vector2(975, 290)
	hall._unhandled_input(_mouse_button(focus.stage.get_transform() * target, true))
	await create_timer(0.3).timeout
	if focus.touch_weight < 0.98 or focus.glass_point.distance_to(target) > 2.0 or hall.ui.caption_text.text == hall.Lines.text("O01"):
		_fail("Clicking the locked window missed the pane or replayed O01.")
		return
	await create_timer(1.6).timeout
	if focus.touch_weight != 1.0 or focus.mist_amount != 1.0:
		_fail("A held mouse button must also sustain contact.")
		return
	hall._unhandled_input(_mouse_button(Vector2.ZERO, false))
	await create_timer(0.35).timeout
	if focus.touch_weight != 0.0:
		_fail("Releasing outside the pane did not withdraw the hand.")
		return
	hall._unhandled_input(_key(KEY_E))
	await create_timer(0.4).timeout
	if focus._traces[1].z <= 0.0 or focus._traces[1].z >= 1.0:
		_fail("Touching another spot should let the previous trace dry in place.")
		return
	hall._unhandled_input(_key(KEY_ESCAPE))
	await create_timer(FOCUS_OUT).timeout
	hall._unhandled_input(_release(KEY_E))
	hall._inspect(hall.high_window)
	await create_timer(FOCUS_IN).timeout
	if focus.touch_weight != 0.0 or focus.mist_amount != 0.0 or focus._traces[1].z != 0.0 or not focus.completed:
		_fail("Leaving mid-touch must clear the pose and keep the latch secured.")
		return
	var click: Vector2 = focus.stage.get_transform() * target
	hall._unhandled_input(_mouse_button(click, true))
	hall._unhandled_input(_mouse_button(click, false))
	await create_timer(0.9).timeout
	if focus.touch_weight != 0.0 or focus.mist_amount <= 0.0:
		_fail("A quick pane click should still touch once, leave a trace and release.")
		return
	hall.queue_free()
	await process_frame
	_pass("arc, regrip, Esc, sustained glass contact, release, condensation, quick click, optional notice and delayed caption")
