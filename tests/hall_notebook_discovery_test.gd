extends "res://tests/support/story_test.gd"


func _run() -> void:
	_reset_story()
	state.flags["hall_clock_winding_progress"] = 0.4
	if not state.hall_checklist_discovered():
		_fail("Legacy partial winding lost access to the checklist.")
		return
	_reset_story()
	state.save_path_override = "user://notebook-test-%d.json" % OS.get_process_id()
	state.persistence_enabled = true
	var hall := await _new_hall(false)
	if "--record-opening" in OS.get_cmdline_user_args():
		await create_timer(2.0).timeout
		await _tap(KEY_J)
		await create_timer(1.4).timeout
		await _tap(KEY_ENTER)
		await create_timer(2.8).timeout
		hall.queue_free()
		await process_frame
		_pass("recorded live notebook opening")
		return
	await create_timer(0.22).timeout
	if not await _capture("00-paper-corner"):
		return
	await create_timer(1.6).timeout
	var intro_text: Label = hall.ui.caption_text
	if not hall.ui.caption_panel.visible or intro_text.text != hall.Lines.text("D01") \
		or intro_text.get_theme_font("font") != hall.ui.PROLOGUE_CAPTION_FONT \
		or intro_text.get_theme_font_size("font_size") <= 27 or hall.ui.caption_panel.size.x <= 980.0 \
		or intro_text.get_line_count() != 1:
		_fail("The S01 opening did not use the larger Architects Daughter caption.")
		return
	if hall.rounds_tag.visible or not hall.pocket.prompt.is_visible_in_tree() or hall.interaction_icon.visible or not await _capture("s01-01-opening-notebook-j"):
		_fail("The hall did not start with the closed notebook.")
		return
	for view in [&"door", &"clock", &"keys", &"window"]:
		hall._open_focus(view)
		await create_timer(FOCUS_IN).timeout
		await _hold_on(hall, KEY_E, 0.3)
		hall._unhandled_input(_key(KEY_ESCAPE))
		await create_timer(FOCUS_OUT).timeout
	if not state.flags.get("line_D00", false) or hall._door_is_latched() or hall._clock_is_wound() or hall.clock_winding_progress > 0 or state.has_note(&"duty-keys") or hall._window_is_fixed():
		_fail("Maintenance changed before discovery or D00 was missing.")
		return
	# Clicking empty desk beside the smaller cover must not open the notebook.
	hall._unhandled_input(_mouse_button(Vector2(1260, 555), true))
	if hall.mode != &"roam":
		_fail("The old cover bounds still accepted a click on the desk.")
		return
	var cue_position: Rect2 = hall.pocket.cue.get_global_rect()
	if cue_position.position.x < hall.ui.caption_panel.get_global_rect().end.x \
		or not cue_position.encloses(hall.pocket.icon.get_global_rect()) \
		or hall.pocket.icon.size != Vector2(156, 156) \
		or not is_equal_approx(hall.pocket.icon.modulate.a, 0.85) \
		or not hall.pocket.hit(hall.pocket.prompt.get_global_rect().get_center()):
		_fail("The notebook cue was misplaced, had the wrong opacity, or ignored a click on its text.")
		return
	hall._unhandled_input(_mouse_button(hall.pocket.icon.get_global_rect().get_center(), true))
	await create_timer(0.20).timeout
	if hall.pocket.cue.visible:
		_fail("The corner cue did not fade away after the first open.")
		return
	if hall.camera.zoom.x <= 1.0 or not hall.round_book.cover.visible:
		_fail("Opening the notebook skipped the camera approach or cover turn.")
		return
	if not capture_dir.is_empty():
		var opening: Tween = hall.round_book._tween
		opening.pause()
		if not await _capture("01b-opening-cover"):
			return
		opening.play()
	await create_timer(0.48).timeout
	if hall.round_book.page_kind != &"tucked" or hall.rounds_tag.visible or not await _capture("02-tucked"):
		_fail("Opening the cover exposed tasks too early.")
		return
	hall._unhandled_input(_key(KEY_ENTER))
	hall._unhandled_input(_key(KEY_ESCAPE))
	await create_timer(FOCUS_OUT).timeout
	if state.hall_checklist_discovered():
		_fail("Closing during unfold activated the tasks.")
		return
	if hall.pocket.cue.visible or not state.resume_checkpoint():
		_fail("Closing the notebook restored the cue or the first-open checkpoint was missing.")
		return
	await scene_changed
	hall = current_scene
	if hall.pocket.prompting or hall.pocket.cue.visible or state.hall_checklist_discovered():
		_fail("Reading the first-open checkpoint restored the cue or unfolded the slip.")
		return
	hall._unhandled_input(_key(KEY_J))
	await create_timer(0.4).timeout
	await _drag_on(hall, Vector2(1010, 480), Vector2(1130, 470))
	await create_timer(0.55).timeout
	if not state.hall_checklist_discovered() or not state.flags.get("line_D02b", false) or not hall.rounds_tag.visible:
		_fail("Reopening and pulling the slip failed.")
		return
	await create_timer(4.0).timeout
	if not state.flags.get("line_D02", false) or not await _capture("03-unfolded"):
		_fail("Unfolded tasks or D02 were missing.")
		return
	if not state.resume_checkpoint():
		_fail("Discovery did not save immediately.")
		return
	await scene_changed
	hall = current_scene
	hall._unhandled_input(_key(KEY_J))
	if hall.round_book.page_kind != &"current":
		_fail("Reload replayed the tucked slip.")
		return
	hall._unhandled_input(_key(KEY_ESCAPE))
	await create_timer(FOCUS_OUT).timeout
	hall._open_focus(&"door")
	await create_timer(FOCUS_IN).timeout
	await _hold_on(hall, KEY_E, SLIDE_HOLD)
	if hall.rounds_tag.count != 1 or not await _capture("04-first-check"):
		_fail("First check did not appear.")
		return
	if hall.mode == &"focus":
		hall._unhandled_input(_key(KEY_ESCAPE))
	await create_timer(FOCUS_OUT).timeout
	hall._unhandled_input(_key(KEY_J))
	await create_timer(0.48).timeout
	if hall.round_book.tasks != [true, false, false] or not await _capture("05-partly-checked"):
		_fail("Reopening did not show the pencilled door check on the original slip.")
		return
	hall.queue_free()
	await process_frame
	_reset_story()
	hall = await _new_hall(false)
	hall._unhandled_input(_key(KEY_J))
	hall._unhandled_input(_key(KEY_ESCAPE))
	await create_timer(FOCUS_OUT).timeout
	if hall.mode != &"roam" or not hall.camera.is_at_rest() or hall.round_book.screen.visible \
		or hall.round_book.cover.visible or state.hall_checklist_discovered():
		_fail("Closing mid-approach stranded the camera or committed the checklist.")
		return
	hall._say("D01", false)
	hall._unhandled_input(_key(KEY_J))
	if hall.round_book.page_kind != &"tucked" or state.hall_checklist_discovered():
		_fail("Opening on arrival skipped the folded slip.")
		return
	await process_frame
	await process_frame
	var caption: Rect2 = hall.ui.caption_panel.get_global_rect()
	if not hall.ui.caption_panel.visible or caption.intersects(hall.round_book.status_label.get_global_rect()) \
		or caption.intersects(hall.round_book.page_instruction.get_global_rect()):
		_fail("An active room caption covered the notebook controls on opening.")
		return
	await create_timer(0.55).timeout
	if not await _capture("06-caption-above-notebook"):
		return
	hall._unhandled_input(_key(KEY_ENTER))
	await create_timer(0.6).timeout
	if not state.hall_checklist_discovered():
		_fail("Keyboard-only discovery failed.")
		return
	hall.queue_free()
	await process_frame
	_reset_story()
	state.flags["hall_intro_seen"] = true
	hall = await _new_hall(false)
	if hall.pocket.elapsed < 1.5:
		_fail("Reload replayed the paper cue.")
		return
	var settings := root.get_node("GameSettings")
	var old_key: int = settings.key_bindings["toggle_journal"]
	var old_interact: int = settings.key_bindings["interact"]
	settings._bind_key("toggle_journal", KEY_K)
	settings._bind_key("interact", KEY_L)
	hall._process(0)
	if not hall.pocket.prompt.get_parsed_text().begins_with("K"):
		_fail("Notebook prompt ignored rebinding.")
		return
	var before: float = hall.kath.position.x
	var cue_before_walk: Vector2 = hall.pocket.cue.global_position
	Input.action_press("move_right")
	await create_timer(0.3).timeout
	Input.action_release("move_right")
	if hall.kath.position.x <= before or not hall.pocket.cue.visible \
		or not hall.pocket.cue.global_position.is_equal_approx(cue_before_walk):
		_fail("Walking was blocked or moved the corner cue.")
		return
	hall._unhandled_input(_key(KEY_K))
	if hall.round_book.page_kind != &"tucked" or hall.mode != &"round_book":
		_fail("The rebound key did not open the book away from the desk.")
		return
	if not hall.round_book.status_label.text.begins_with("L / ENTER"):
		_fail("The tucked slip advertised the old interaction binding.")
		return
	await _tap(KEY_L)
	await create_timer(0.6).timeout
	if not state.hall_checklist_discovered():
		_fail("The rebound interaction key did not unfold the slip.")
		return
	settings._bind_key("interact", old_interact)
	settings._bind_key("toggle_journal", old_key)
	hall.queue_free()
	await process_frame
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(state.save_path_override + suffix))
	_pass("closed cover, maintenance gate, interrupted unfold, mouse discovery, saved tasks and checkmark")

