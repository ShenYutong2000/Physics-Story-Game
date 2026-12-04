extends "res://tests/support/story_test.gd"


func _run() -> void:
	_reset_story()
	var hall := await _new_hall(false)
	hall.kath.position.x = 318
	hall._unhandled_input(_key(KEY_E))
	if hall.round_book.page_kind != &"notice" or not state.has_note(&"emergency-procedure") or state.hall_checklist_discovered():
		_fail("Wall notice and notebook were not independent.")
		return
	if not await _capture("wall-notice"):
		return
	hall._unhandled_input(_key(KEY_ESCAPE))
	await create_timer(FOCUS_OUT).timeout
	hall._unhandled_input(_key(KEY_E))
	if state.notes.size() != 1:
		_fail("Reading the wall twice duplicated a note.")
		return
	hall.queue_free()
	await process_frame
	_reset_story()
	for id in state.HALL_NOTE_IDS:
		state.add_note_once(id, String(id), "Previously checked")
	hall = await _new_hall()
	hall._unhandled_input(_key(KEY_J))
	if not state.hall_checks_complete() or not state.flags.get("hall_round_filed", false) or not hall.round_book.tasks.all(func(done: bool) -> bool: return done) or hall.finish_line_pending:
		_fail("The pre-stamp save did not quietly restore its checked page.")
		return
	hall.queue_free()
	await process_frame
	_reset_story()
	state.flags["hall_round_filed"] = true
	hall = await _new_hall()
	hall._unhandled_input(_key(KEY_J))
	if not hall.round_book.tasks.all(func(done: bool) -> bool: return done) or hall.finish_line_pending:
		_fail("Previously filed save lost its three pencil marks.")
		return
	hall.queue_free()
	await process_frame
	_reset_story()
	state.flags["hall_intro_seen"] = true
	hall = await _new_hall()
	hall._record(&"archive-door")
	hall._record(&"clock-housing")
	hall._mark_round(2)
	await create_timer(2.0).timeout
	hall._process(0)
	if not state.hall_checks_complete() or current_scene != hall or not state.flags.get("line_D07", false):
		_fail("Third check did not finish in place with D07.")
		return
	var count: int = state.notes.size()
	hall._finish_round_if_ready(true)
	if state.notes.size() != count or hall.finish_line_pending:
		_fail("Repeating the last item replayed completion.")
		return
	hall.queue_free()
	await process_frame
	_pass("optional wall notice, duplicate prevention, legacy completed round, retained checklist")
