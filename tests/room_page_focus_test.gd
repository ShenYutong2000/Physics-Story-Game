extends "res://tests/support/story_test.gd"
const ROOM := preload("res://scenes/kath_room.tscn")


func _run() -> void:
	_reset_story()
	state.persistence_enabled = true
	state.save_path_override = "user://room-page-%d.json" % OS.get_process_id()
	state.flags["stacks_page_collected"] = true
	state.add_note_once(&"newton-note", "A torn page", "Kath")
	state.flags["stacks_sketch_0"] = "[[0.2,0.12],[0.5,0.12],[0.8,0.7]]"
	state.flags["stacks_sketch_0_ghost"] = "[[0.2,0.8],[0.5,0.2],[0.7,0.2]]"
	state.flags["stacks_sketch_1"] = "[[0.5,0.1],[0.5,0.35],[0.5,0.9]]"
	state.flags["stacks_sketch_2"] = "[[0.5,0.1],[0.5,0.9]]"
	state.flags["stacks_sketch_3"] = "[[0.3,0.8],[0.5,0.15],[0.8,0.8]]"
	var room: Node2D = await _open_scene(ROOM)
	room.kath.position.x = room.NOTEBOOK_X
	await _tap(KEY_E)
	if room.mode != &"roam" or state.flags.get("room_notebook_compared", false):
		_fail("The dark room allowed the paper comparison.")
		return
	room.ui.hide_caption()
	room.kath.position.x = room.LAMP_X
	room._unhandled_input(_mouse_button(Vector2(1280, 480), true))
	await create_timer(0.6).timeout
	if not state.flags.get("room_lamp_on", false) or not state.resume_checkpoint():
		_fail("The lamp click did not save its lit state.")
		return
	await scene_changed
	room = current_scene
	room.kath.position.x = room.LAMP_X
	if room.lamp.frame != 1 or room.night_tint.color.r < 0.8:
		_fail("Reloading lost the lamp or the warmer room.")
		return
	if not await _capture("01-lamp-lit"):
		return
	room.kath.position.x = room.NOTEBOOK_X
	room._unhandled_input(_mouse_button(Vector2(1028, 538), true))
	await create_timer(0.45).timeout
	var focus: CanvasLayer = room.page_focus
	if room.mode != &"comparison" or not focus.screen.visible:
		_fail("The desk click did not open the comparison.")
		return
	await _tap(KEY_ENTER)
	if state.flags.get("room_notebook_compared", false):
		_fail("Enter confirmed the initial misaligned leaf.")
		return
	if not await _capture("02-misaligned-leaf"):
		return
	await _tap(KEY_LEFT)
	await _tap(KEY_ESCAPE)
	await create_timer(0.4).timeout
	if room.mode != &"roam" or not room.camera.is_at_rest() or room.kath.reaching:
		_fail("Escape trapped the camera or Kath's reach.")
		return
	await _tap(KEY_E)
	if focus.offset_x != 140:
		_fail("An abandoned alignment was saved as a completed match.")
		return
	# The travel index can be inspected independently before confirming the leaf.
	await _tap(KEY_TAB)
	if not state.flags.get("room_castle_index_seen", false):
		_fail("The old itinerary did not register its view.")
		return
	room.ui.hide_caption()
	room.pending_room_lines.clear()
	await create_timer(0.4).timeout
	if not await _capture("03-old-index"):
		return
	await _tap(KEY_TAB)
	if focus.tab == 2:
		_fail("The new-old comparison skipped the torn-leaf confirmation.")
		return
	room._unhandled_input(_mouse_button(focus.TABS[0].get_center(), true))
	var start: Vector2 = focus.leaf_rect().get_center()
	await _drag_on(room, start, start - Vector2(140, 0))
	if absf(focus.offset_x) > 1 or state.flags.get("room_notebook_compared", false):
		_fail("Dragging either misaligned the paper or auto-confirmed it.")
		return
	room._unhandled_input(_mouse_button(focus.CONFIRM.get_center(), true))
	await create_timer(0.3).timeout
	if not focus.matched or not state.flags.get("room_notebook_compared", false) or not state.has_note(&"notebook-match"):
		_fail("Explicit confirmation did not save the match.")
		return
	if room.ui.caption_panel.visible and room.ui.caption_panel.get_global_rect().intersects(focus.TABS[0]):
		_fail("The match caption covers the notebook tabs.")
		return
	if not await _capture("05-confirmed-match"):
		return
	await _tap(KEY_RIGHT)
	await _tap(KEY_RIGHT)
	room.ui.hide_caption()
	if state.flags["stacks_sketch_0"] != "[[0.2,0.12],[0.5,0.12],[0.8,0.7]]" \
			or state.flags["stacks_sketch_0_ghost"] != "[[0.2,0.8],[0.5,0.2],[0.7,0.2]]":
		_fail("Comparing the new marks rewrote the player's records.")
		return
	if not await _capture("04-actual-ink"):
		return
	await _tap(KEY_ENTER)
	if not state.flags.get("room_marks_compared", false):
		_fail("Looking between the two actual records did not register the comparison.")
		return
	if not state.resume_checkpoint():
		_fail("The match could not be loaded immediately.")
		return
	await scene_changed
	room = current_scene
	room.kath.position.x = room.NOTEBOOK_X
	await _tap(KEY_E)
	if not state.flags.get("room_notes_tidied", false):
		_fail("The matched notebook did not offer the tidy action.")
		return
	await _tap(KEY_E)
	focus = room.page_focus
	if not focus.matched or absf(focus.offset_x) > 1:
		_fail("Reopening a matched record replayed the alignment.")
		return
	var note_count: int = state.notes.size()
	await _tap(KEY_ENTER)
	if note_count != state.notes.size() or room.pending_room_lines.has("D23"):
		_fail("Reopening repeated the match or D23.")
		return
	# Keyboard equivalent through an actual remapped interaction binding.
	await _tap(KEY_ESCAPE)
	state.flags.erase("room_notebook_compared")
	state.flags.erase("room_alignment_x")
	var settings: Node = root.get_node("GameSettings")
	var original: int = settings.key_bindings["interact"]
	settings._bind_key("interact", KEY_K)
	await _tap(KEY_K)
	for step in 12:
		await _tap(KEY_LEFT)
	await _tap(KEY_ENTER)
	settings._bind_key("interact", original)
	if not state.flags.get("room_notebook_compared", false):
		_fail("Keyboard alignment failed after rebinding the desk interaction.")
		return
	await _tap(KEY_ESCAPE)
	state.flags.erase("room_alignment_x")
	state.flags.erase("stacks_sketch_0")
	state.flags.erase("stacks_sketch_0_ghost")
	for index in [1, 2, 3]:
		state.flags.erase("stacks_sketch_%d" % index)
	state.save_checkpoint(room.scene_file_path)
	state.resume_checkpoint()
	await scene_changed
	room = current_scene
	room.kath.position.x = room.NOTEBOOK_X
	await _tap(KEY_E)
	if not room.page_focus.matched or room.page_focus.offset_x != 0:
		_fail("A legacy matched save could not be inspected quietly.")
		return
	await _tap(KEY_RIGHT)
	await _tap(KEY_RIGHT)
	if not await _capture("06-legacy-record"):
		return
	await _tap(KEY_ESCAPE)
	state.flags.erase("room_notes_tidied")
	state.flags["room_rested"] = true
	state.flags["dawn_reached"] = true
	state.save_checkpoint(room.scene_file_path)
	state.resume_checkpoint()
	await scene_changed
	room = current_scene
	if not room._notes_tidied() or room.rain_audio.playing or room.rest_view.darkness != 0.0:
		_fail("A legacy dawn save did not restore a quiet, playable morning.")
		return
	room.kath.position.x = room.NOTEBOOK_X
	await _tap(KEY_E)
	await create_timer(0.36).timeout
	if room.mode != &"packing" or not room.page_focus.packing:
		_fail("The packing close-up did not open.")
		return
	if not capture_dir.is_empty():
		room.room_motion.pause()
		if not await _capture("07-pack-at-dawn"):
			return
		room.room_motion.play()
	await _tap(KEY_ESCAPE)
	if state.flags.get("room_bag_packed", false) or room.page_focus.screen.visible:
		_fail("Cancelling the packing close-up committed or left its book open.")
		return
	await create_timer(0.45).timeout
	await _tap(KEY_E)
	if not capture_dir.is_empty():
		await create_timer(1.09).timeout
		room.room_motion.pause()
		if not await _capture("08-book-into-bag"):
			return
		room.room_motion.play()
	await create_timer(1.35).timeout
	if not state.flags.get("room_bag_packed", false):
		_fail("A legacy dawn save without four sketches could not pack.")
		return
	state.resume_checkpoint()
	await scene_changed
	room = current_scene
	if room.satchel.frame != 1 or room.get_node("Notebook").visible or room.mode != &"roam":
		_fail("The packed checkpoint did not restore the satchel and clear the desk.")
		return
	state.persistence_enabled = false
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(state.save_path_override + suffix))
	_pass("lamp, mouse/keyboard alignment, cancel, rebind, itinerary, saved and ghost ink, packing and legacy restore")

