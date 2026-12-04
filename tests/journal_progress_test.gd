extends "res://tests/support/story_test.gd"

const BOOK := preload("res://prologue-asset-pack-v1/props/hall-notebook-front.png")
const Type := preload("res://scripts/prologue_typography.gd")
const OBSERVATORY := preload("res://scenes/chapter1_observatory.tscn")
const PAGES := [&"old-plaque", &"machine-reading", &"leak-observation", &"drop-sketch-0", &"drop-sketch-3",
	&"newton-note", &"notebook-match", &"packed-notebook", &"morning-reading", &"castle-alarm",
	&"road-gravity-observation", &"road-wing-observation", &"service-road-arrival"]


func _run() -> void:
	_reset_story()
	state.flags["hall_intro_seen"] = true
	state.add_note_once(&"emergency-procedure", "Emergency notice", "A note copied from the wall.")
	var early_hall := await _new_hall(false)
	early_hall._unhandled_input(_key(KEY_J))
	early_hall._unhandled_input(_key(KEY_RIGHT))
	if early_hall.round_book.records.entry.get("id") != &"emergency-procedure":
		_fail("A saved observation was hidden behind the folded checklist.")
		return
	early_hall._unhandled_input(_key(KEY_LEFT))
	if early_hall.round_book.page_kind != &"tucked" or state.hall_checklist_discovered():
		_fail("Returning to the checklist unfolded it automatically.")
		return
	early_hall.queue_free()
	await process_frame
	_reset_story()
	state.flags.merge({
		"hall_intro_seen": true, "hall_checklist_discovered": true, "hall_round_filed": true,
		"machine_baseline_recorded": true, "machine_baseline_pos": 0.61,
		"stacks_sketch_0": "[[0.16,0.1],[0.5,0.14],[0.84,0.7]]",
		"stacks_sketch_3": "[[0.45,0.66],[0.56,0.2],[0.77,0.66]]",
		"room_bag_packed": true, "machine_alarm_gauge_compared": true, "incident_over_red_seen": true,
		"incident_complete": true, "service_road_end_reached": true,
	}, true)
	for id: StringName in PAGES:
		if not String(id).begins_with("drop-sketch") and id not in [&"packed-notebook", &"morning-reading"]:
			state.add_note_once(id, String(id).capitalize(), "A saved observation from Kath's journey.")
	var sample := {
		&"machine-reading": ["Machine-room reading", "Castle auxiliary load: today's pencil mark is a little higher than the last reading, still below red. Castle home status was CONFIRMED at this reading."],
		&"castle-alarm": ["Remote tilt observed", "Last night\nAuxiliary load below red. Home confirmed.\n\nThis morning\nAuxiliary load over red. Home unconfirmed.\n\nAt the duty station\nReturn held. Feed isolated. Supply stopped. Bridge warning sent.\n\nThe fixed tower stayed upright. The wing stopped about 12° off level. The bridge did not line up.\n\nThe Castle has its own ring drive. I do not yet know whether these failures share a cause."],
		&"service-road-arrival": ["At the Castle entrance", "The supported wing is tilted inside the ring. The control walkway is just ahead. The cause is still unknown."],
	}
	for note: Dictionary in state.notes:
		if sample.has(note["id"]):
			note["title"] = sample[note["id"]][0]
			note["body"] = sample[note["id"]][1]
	for index in 5:
		var room: Node2D = await _open_scene(load(state.STORY_SCENES[index]))
		room._close_overlay()
		if room.ui.has_node("Canvas/Journal") or room.ui.has_node("Canvas/GaugeInspection") or room.ui.has_node("Canvas/NotebookComparison") or not room.ui.discovery_markers.is_empty():
			_fail("%s loaded an obsolete record, inspection, or discovery interface." % room.name)
			return
		for label: Label in room.find_children("*", "Label", true, false):
			if label.is_visible_in_tree() and not label.text.is_empty() and label.get_theme_font("font") not in [Type.CONTROLS, Type.HANDWRITING, Type.ENGRAVING]:
				_fail("%s had a visible label outside the prologue font set: %s" % [room.name, label.text])
				return
		if index == 0:
			room.settings.open_menu()
			if room.settings.menu_title.get_theme_font("font") != Type.HANDWRITING or room.settings.rows_label.get_theme_font("font") != Type.CONTROLS:
				_fail("The settings menu opened from the prologue with an old font.")
				return
			room.settings.menu.hide()
		if room.ui.prompt.get_theme_font("font") != Type.CONTROLS or room.ui.prompt.get_theme_font_size("font_size") != Type.ACTION_SIZE:
			_fail("%s did not use the Hall's prompt typography." % room.name)
			return
		room.ui.show_caption("Notebook typography check.")
		if room.ui.caption_text.get_theme_font("font") != Type.HANDWRITING or room.ui.caption_text.get_theme_font_size("font_size") != Type.CAPTION_SIZE:
			_fail("%s did not use the Hall's caption typography." % room.name)
			return
		room.ui.hide_caption()
		room._unhandled_input(_key(KEY_J))
		var book: CanvasLayer = room.round_book if index == 0 else room.personal_notebook
		if book == null or not book.screen.visible or book.notebook.texture != BOOK or room.ui.journal != null:
			_fail("%s did not open the shared notebook." % room.name)
			return
		for label: Label in book.screen.find_children("*", "Label", true, false):
			if label.is_visible_in_tree() and label.get_theme_font("font") not in [Type.CONTROLS, Type.HANDWRITING, Type.ENGRAVING]:
				_fail("%s displayed a notebook label outside the prologue font set." % room.name)
				return
		if book.records.pages.map(func(page: Dictionary) -> StringName: return page["id"]) != PAGES:
			_fail("%s dropped or repeated saved pages." % room.name)
			return
		var initial: int = book.page_index
		for key in [KEY_UP, KEY_DOWN, KEY_ENTER, KEY_R]:
			room._unhandled_input(_key(key))
		room._unhandled_input(_mouse_button(Vector2(1100, 440), true, MOUSE_BUTTON_WHEEL_DOWN))
		if book.page_index != initial or not book.screen.visible or room.ui.torn_page.visible:
			_fail("A non-page-turn control changed the read-only notebook.")
			return
		for step in PAGES.size() + 1:
			room._unhandled_input(_key(KEY_LEFT))
		if book.page_index != 0 or book.page_kind != &"current":
			_fail("Turning back should stop at the checklist.")
			return
		for page: StringName in PAGES:
			room._unhandled_input(_key(KEY_RIGHT))
			if book.records.entry.get("id") != page:
				_fail("One press did not turn to the next record.")
				return
			if book.records.body.get_minimum_size().y > 455:
				_fail("A saved prologue record overflowed its page: %s (%s)." % [page, book.records.body.get_minimum_size()])
				return
			if index == 0 and page in [&"machine-reading", &"drop-sketch-3", &"castle-alarm", &"service-road-arrival"]:
				await create_timer(0.48).timeout
				if not await _capture("notebook-" + String(page)):
					return
		room._unhandled_input(_key(KEY_RIGHT))
		if book.page_index != PAGES.size():
			_fail("The last page wrapped around.")
			return
		room._unhandled_input(_key(KEY_J))
		await create_timer(FOCUS_OUT).timeout
		if room.mode != &"roam" or book.screen.visible:
			_fail("J did not close the notebook.")
			return
		room.queue_free()
		await process_frame
	var observatory: Node2D = await _open_scene(OBSERVATORY)
	observatory._open_journal()
	if observatory.ui.journal == null or not observatory.ui.journal.visible:
		_fail("Chapter I lost its existing notes interface.")
		return
	_pass("one book across the prologue, distinct saved pages, horizontal navigation, Chapter I route")
