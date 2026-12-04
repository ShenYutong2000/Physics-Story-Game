extends "res://tests/support/story_test.gd"

const ROAD := preload("res://scenes/service_road.tscn")


func _run() -> void:
	_reset_story()
	state.persistence_enabled = true
	state.save_path_override = "user://service-gate-test-%d.json" % OS.get_process_id()
	state.castle_pose = &"tilted"
	state.flags["incident_complete"] = true
	var road := await _open_scene(ROAD)
	road.kath.position.x = 1210.0
	await _tap(KEY_E)
	await create_timer(0.32).timeout
	if road.mode != &"gate-focus" or state.flags.get("service_gate_open", false):
		_fail("Looking at the gate should leave the latch closed.")
		return
	if not await _capture("01-latch-closeup"):
		return
	var gate_motion: Node2D = road.gate_motion
	var screen := gate_motion.get_global_transform_with_canvas()
	var handle: Vector2 = gate_motion.HANDLE
	var pull: Vector2 = gate_motion.THROW
	await _drag_on(road, screen * handle, screen * (handle + pull * 0.45))
	await _tap(KEY_ESCAPE)
	if road.mode != &"roam" or state.flags.get("service_gate_open", false) or not is_zero_approx(gate_motion.latch):
		_fail("Esc before the detent did not reset the latch.")
		return
	await create_timer(0.37).timeout
	road._unhandled_input(_mouse_button(Vector2(1301, 747), true))
	await create_timer(0.32).timeout
	screen = gate_motion.get_global_transform_with_canvas()
	await _drag_on(road, screen * handle, screen * (handle + pull * 1.3))
	await create_timer(0.73).timeout
	if road.mode != &"gate-opening" or not state.flags.get("service_gate_open", false) or gate_motion.swing <= 0.0 or gate_motion.swing >= 1.0:
		_fail("Mouse release should latch once and start the two-leaf opening.")
		return
	road.gate_show.pause()
	if not await _capture("02-gate-opening"):
		return
	road.gate_show.play()
	await _tap(KEY_ESCAPE)
	if road.mode != &"roam" or road.gate.frame != 1 or not state.flags.get("line_D36", false):
		_fail("Skipping the opening discarded the gate state or D36.")
		return
	if not state.resume_checkpoint():
		_fail("The committed latch did not write a checkpoint.")
		return
	await scene_changed
	road = current_scene
	if road.gate.frame != 1 or road.kath.right_limit < road.END_CARD_X or road.mode != &"roam":
		_fail("A committed gate did not reload in its final state.")
		return
	road.kath.position.x = 1585.0
	await create_timer(0.2).timeout
	if road.mode != &"roam" or state.flags.get("prologue_complete", false):
		_fail("The first arrival skipped the vista.")
		return
	if not await _capture("03-before-chapter-card"):
		return
	await create_timer(1.22).timeout
	if road.mode != &"chapter_end" or not state.flags.get("prologue_complete", false):
		_fail("The vista never handed off to the saved prologue chapter card.")
		return
	if not await _capture("04-prologue-complete"):
		return
	await _tap(KEY_ESCAPE)
	if road.mode != &"roam" or road.kath.position.x >= road.END_CARD_X or road.gate.frame != 1:
		_fail("Closing the chapter card did not return beyond the open gate.")
		return
	road.kath.position.x = 1585.0
	road._process(0.016)
	road._unhandled_input(_mouse_button(road.NotebookPage.RETURN_ROAD.get_center(), true))
	if road.mode != &"roam" or road.kath.position.x >= road.END_CARD_X:
		_fail("Clicking the return action did not close the arrival notebook.")
		return
	road.kath.position.x = 1585.0
	road._process(0.016)
	var note_count: int = state.notes.size()
	var walkway: String = road.CONTROL_WALKWAY_SCENE
	road._unhandled_input(_mouse_button(road.NotebookPage.ENTER_CASTLE.get_center(), true))
	if road.mode != &"travel":
		_fail("The arrival notebook did not handle the continue click.")
		return
	await scene_changed
	if current_scene.scene_file_path != walkway or state.notes.size() != note_count:
		_fail("The arrival notebook click did not enter the existing walkway exactly once.")
		return
	state.persistence_enabled = false
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(state.save_path_override + suffix)
	_pass("Partial drag cancellation, opening, checkpoint, matched chapter card and Escape")
