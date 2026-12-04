extends "res://tests/support/story_test.gd"
## Keep the last check, quiet caption, notebook and physical doorway independent.


func _run() -> void:
	_reset_story()
	state.flags["hall_intro_seen"] = true
	state.flags["hall_door_latched"] = true
	var hall := await _new_hall()
	hall.kath.position.x = 120
	await _tap(KEY_E)
	await create_timer(FOCUS_IN).timeout
	await _tap(KEY_E)
	await create_timer(0.3).timeout
	if hall.mode != &"focus" or not state.flags.get("line_D00_EXIT", false) or hall.ui.caption_text.text != "I still need to fasten the high window and wind the old clock." or state.hall_checks_complete():
		_fail("A latched door did not play the unfinished-round caption without entering.")
		return
	if not await _capture("01-rounds-first"):
		return
	hall._unhandled_input(_key(KEY_ESCAPE))
	await create_timer(FOCUS_OUT).timeout
	hall.kath.position.x = 318
	await _tap(KEY_E)
	await create_timer(0.5).timeout
	if hall.round_book.page_kind != &"notice" or not state.has_note(&"emergency-procedure") or state.hall_checks_complete():
		_fail("The wall notice changed the patrol or could not be read.")
		return
	if hall.round_book.emergency_body.text.contains("lever 2") or hall.round_book.emergency_body.text.contains("lever 4") or not hall.round_book.emergency_body.text.contains("last pencil mark"):
		_fail("The notice did not retain the general safety clue.")
		return
	if not hall.round_book.status_label.visible or hall.interaction_icon.visible \
		or hall.ui.caption_panel.get_global_rect().intersects(hall.round_book.status_label.get_global_rect()):
		_fail("The enlarged notice did not keep separate return text and dialogue.")
		return
	if not await _capture("02-emergency-notice"):
		return
	hall._unhandled_input(_key(KEY_ESCAPE))
	await create_timer(FOCUS_OUT).timeout
	hall.queue_free()
	await process_frame
	_reset_story()
	state.flags["hall_intro_seen"] = true
	hall = await _new_hall()
	hall._record(&"archive-door")
	hall._record(&"clock-housing")
	hall._mark_round(2)
	await create_timer(2.0).timeout
	# This fixture records checks directly. Match the world hardware to those
	# same saved results before reviewing the ending at room distance.
	hall._refresh_world_latches(false)
	hall._update_wind(false)
	hall.clock_winding_progress = 1.0
	hall.clock_motion.set_wound(true)
	hall.key_rack_world.set_sorted(true, false)
	hall._process(0)
	await create_timer(0.35).timeout
	if not state.hall_checks_complete() or not state.flags.get("line_D07", false) or current_scene != hall or hall.finish_quiet_until < hall.ui.caption_deadline + 1500:
		_fail("The third check did not finish in place and reserve a second and a half after D07.")
		return
	hall.ui._unhandled_input(_key(KEY_H))
	hall.ui._process(80)
	if hall.ui.prompt.visible or hall.ui.guide_bubble.visible or hall.ui.hint.visible or hall.interaction_icon.visible or hall.rounds_tag.visible:
		_fail("A reminder interrupted D07 and its quiet beat.")
		return
	if not capture_dir.is_empty():
		# Resizing and reading two rendered windows can outlast a short caption.
		hall.ui.caption_deadline = Time.get_ticks_msec() + 7000
		hall.finish_quiet_until = hall.ui.caption_deadline + 1500
	if not await _capture("03-last-mark"):
		return
	while Time.get_ticks_msec() < hall.ui.caption_deadline + 50:
		await process_frame
	hall.ui._process(0)
	hall._process(0)
	if not hall.ui.guidance_suppressed or hall.ui.caption_panel.visible or not hall.kath.controls_enabled or hall.get_node("HallAmbience").volume_db > -70:
		_fail("The post-caption silence ended early or blocked walking. suppressed=%s caption=%s controls=%s ambient=%s deadline=%s now=%s mode=%s" % [hall.ui.guidance_suppressed, hall.ui.caption_panel.visible, hall.kath.controls_enabled, hall.get_node("HallAmbience").volume_db, hall.finish_quiet_until, Time.get_ticks_msec(), hall.mode])
		return
	if not await _capture("04-quiet-hall"):
		return
	# Check actual locomotion, not only the controls-enabled flag.
	var before_walk: float = hall.kath.position.x
	Input.action_press("move_right")
	await create_timer(0.15).timeout
	Input.action_release("move_right")
	if hall.kath.position.x <= before_walk or current_scene != hall:
		_fail("Kath could not walk freely during the closing beat.")
		return
	while Time.get_ticks_msec() < hall.finish_quiet_until + 50:
		await process_frame
	hall._process(0)
	hall.ui._process(0)
	if hall.ui.guidance_suppressed or hall.ui.caption_text.text != hall.Lines.text("D_DOWNSTAIRS"):
		_fail("Guidance did not return after the quiet beat.")
		return
	hall._finish_round_if_ready(true)
	if hall.finish_line_pending or state.notes.filter(func(note: Dictionary) -> bool: return note["id"] == &"evening-round-filed").size() != 1:
		_fail("Checking completed rounds queued the ending again or duplicated its note.")
		return
	hall._unhandled_input(_key(KEY_J))
	if not hall.round_book.tasks.all(func(done: bool) -> bool: return done):
		_fail("The completed checklist lost its marks.")
		return
	if not capture_dir.is_empty():
		await create_timer(0.48).timeout
	if not await _capture("05-checked-notebook"):
		return
	hall._unhandled_input(_key(KEY_RIGHT))
	if hall.round_book.page_kind != &"record" or hall.round_book.records.entry.is_empty():
		_fail("The notebook records did not use the same task names.")
		return
	hall._unhandled_input(_key(KEY_J))
	hall.kath.position.x = 120
	hall._inspect(hall.archive_door)
	hall._inspect(hall.archive_door)
	await create_timer(0.14).timeout
	if current_scene != hall or hall.mode != &"travel" or hall.entry_fade.color.a <= 0 or hall.entry_fade.color.a >= 1 or hall.kath.controls_enabled:
		_fail("The entrance skipped its fade or accepted duplicate travel.")
		return
	if not capture_dir.is_empty():
		# Freeze the fade tween while both resolutions are captured.
		var fade: Tween = hall.entry_tween
		fade.pause()
		if hall.entry_fade.color.a < 0.4:
			fade.custom_step(0.15)
		if not await _capture("06-entering-machine-room"):
			return
		fade.play()
	await create_timer(0.35).timeout
	if current_scene == hall or current_scene.name != "MachineRoom" or state.weather_phase() != &"rain":
		_fail("The completed fade did not enter S02.")
		return
	current_scene.queue_free()
	await process_frame
	_reset_story()
	state.flags["hall_round_filed"] = true
	hall = await _new_hall()
	await create_timer(0.4).timeout
	if hall.finish_line_pending or hall.ui.guidance_suppressed or state.flags.get("line_D07", false):
		_fail("Loading an already-complete round replayed the ending.")
		return
	hall.queue_free()
	await process_frame
	_pass("latched-door reminder, independent readable notice, full quiet beat, free movement, notebook names, one fade, legacy revisit")
