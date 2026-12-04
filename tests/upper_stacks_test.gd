extends "res://tests/support/story_test.gd"

const HALL: PackedScene = preload("res://scenes/library_hall.tscn")
const UPPER: PackedScene = preload("res://scenes/upper_stacks.tscn")
const FLOOR_Y := 708.0
const LADDER_START_X := 1198.0


func _run() -> void:
	if not root.has_node("PrologueState"):
		var test_state := Node.new()
		test_state.name = "PrologueState"
		test_state.set_script(load("res://scripts/prologue_state.gd"))
		root.add_child(test_state)
	state.notes.clear()
	state.flags.clear()
	state.pending_spawn_tag = &""
	var hall := HALL.instantiate()
	root.add_child(hall)
	current_scene = hall
	await process_frame
	if state.upper_stacks_unlocked():
		_fail("The Hall did not keep the Upper Stacks locked before a machine reading.")
		return
	hall._close_dialogue(false)
	await process_frame
	hall._inspect(hall.get_node("UpperStacksEntry"))
	if hall.mode != &"dialogue":
		_fail("The early-entry reminder did not open.")
		return
	hall._close_dialogue(false)
	for note_id in state.HALL_NOTE_IDS:
		state.add_note_once(note_id, String(note_id), "Observation")
	state.flags["hall_round_filed"] = true
	state.flags["machine_baseline_recorded"] = true
	state.add_note_once(&"machine-reading", "Machine-room reading", "The needle is one division above its previous mark.")
	hall.kath.position.x = 1530.0
	await _tap_key(KEY_E)
	var upper = current_scene
	if upper == null or upper.name != "UpperStacks" or upper.kath.position.y != FLOOR_Y:
		_fail("The Hall did not enter the Upper Stacks at the correct floor height.")
		return
	if absf(upper.kath.animated_sprite.scale.y * 771.0 - 301.6) > 0.2 \
		or absf(upper.wick.moth.scale.y * 829.0 - 130.0) > 0.2:
		_fail("Kath or Wick lost the shared character scale.")
		return
	if upper.mode != &"roam" or state.flags.get("line_D12", false):
		_fail("Entry should leave control live and wait for a floor impact.")
		return
	upper.kath.position.x = upper.WET_BOOKS_X
	_act(upper)
	if not upper.leak_inspected or upper.mode != &"roam":
		_fail("The optional lower-shelf inspection blocked movement or did not register.")
		return
	upper.kath.position.x = upper.placed_x
	_act(upper)
	await _push_bucket_right_to_leak(upper)
	_act(upper)
	if upper.mode != &"roam" or state.has_note(&"leak-observation"):
		_fail("Setting down the bucket should wait for a drop before recording evidence.")
		return
	await create_timer(2.8).timeout
	if not state.flags.get("stacks_bucket_moved", false) or not state.has_note(&"leak-observation"):
		_fail("A drop hitting the placed bucket did not record the leak.")
		return

	# A misaligned ladder cannot reach the case; pushing and locking aligns it.
	state.flags["stacks_sketches_done"] = true
	state.flags["line_D19"] = true
	upper.ui.hide_caption()
	if upper.case_sprite.visible or upper.damp_shelf.progress != 0.0:
		_fail("The box was visible before the books fell.")
		return
	upper._process(0.0)
	if upper.mode != &"case_discovery":
		_fail("Completing the notebook did not lead to the shelf discovery.")
		return
	upper.set_process(false)
	await create_timer(0.36).timeout
	var hidden_captured := await _capture("s03-01-books-conceal-box")
	upper.set_process(true)
	if not hidden_captured:
		return
	await create_timer(2.10).timeout
	if upper.mode != &"roam" or not upper._case_revealed() or upper.case_open \
			or not state.flags.get("line_D19_BOX", false) or upper.damp_shelf.progress != 1.0:
		_fail("The discovery did not settle the books, reveal the box and return control.")
		return
	if not await _capture("s03-03-box-revealed"):
		return
	upper.kath.position.x = LADDER_START_X - 72.0
	_act(upper)
	if upper.kath.locomotion_mode != &"push":
		_fail("The rolling ladder did not enter push mode.")
		return
	Input.action_press("move_left")
	for i in 20:
		await physics_frame
	await process_frame
	if not upper.ladder_pose.visible or upper.ladder_pose.frame not in [3, 4]:
		_fail("Moving away from the ladder did not play the backward step.")
		return
	Input.action_release("move_left")
	await process_frame
	_act(upper)
	if upper.kath.locomotion_mode != &"walk" or absf(upper.ladder.position.x - LADDER_START_X) < 1.0:
		_fail("Locking the ladder did not preserve its deliberately misaligned position.")
		return
	_act(upper)
	if upper.kath.locomotion_mode != &"climb":
		_fail("A locked but misaligned ladder could not be climbed.")
		return
	Input.action_press("move_up")
	for i in 200:
		await physics_frame
	Input.action_release("move_up")
	_act(upper)
	if upper.case_open:
		_fail("A horizontally misaligned ladder allowed the case to open.")
		return
	Input.action_press("move_down")
	for i in 200:
		await physics_frame
	Input.action_release("move_down")
	await process_frame
	if upper.kath.locomotion_mode != &"walk":
		_fail("Descending from a misaligned ladder did not return Kath to the floor.")
		return
	upper.kath.position.x = upper.ladder.position.x + 80.0
	_act(upper)
	if upper.kath.locomotion_mode != &"push":
		_fail("Kath could not unlock the misaligned ladder for repositioning.")
		return
	Input.action_press("move_left")
	for i in 150:
		await physics_frame
		if upper.ladder.position.x <= upper.CASE_X + 13.0:
			break
	if upper.ladder_pose.frame not in [1, 2]:
		_fail("Moving toward the shelf did not play the forward push step.")
		return
	Input.action_release("move_left")
	# Window resize frames must not move the ladder past the docking range.
	upper.set_process(false)
	upper.kath.set_physics_process(false)
	var push_captured := await _capture("s03-04-push-ladder")
	upper.kath.set_physics_process(true)
	upper.set_process(true)
	if not push_captured:
		return
	await process_frame
	if not upper._ladder_at_case():
		_fail("A/D or arrow movement did not roll the ladder beneath the case.")
		return
	_act(upper)
	if upper.kath.locomotion_mode != &"walk" or not is_equal_approx(upper.ladder.position.x, upper.CASE_X):
		_fail("Locking the aligned ladder did not preserve its position.")
		return
	_act(upper)
	if upper.kath.locomotion_mode != &"climb":
		_fail("An aligned, locked ladder did not allow climbing.")
		return
	Input.action_press("move_up")
	for i in 34:
		await physics_frame
	Input.action_release("move_up")
	_act(upper)
	if upper.case_open or upper.mode != &"roam":
		_fail("The box opened before Kath climbed high enough.")
		return
	var paused_height: float = upper.kath.position.y
	upper._unhandled_input(_key(KEY_ESCAPE))
	if upper.mode != &"paused" or upper.kath.locomotion_mode != &"climb" or upper.kath.position.y != paused_height:
		_fail("Pausing on the ladder changed Kath's climbing position.")
		return
	upper._unhandled_input(_key(KEY_ESCAPE))
	Input.action_press("move_up")
	for i in 50:
		await physics_frame
	Input.action_release("move_up")
	await process_frame
	if upper.case_open or not upper.case_sprite.visible or not upper.roam_icon.visible or upper.roam_icon.kind != &"operate" or upper.ui.prompt.visible:
		_fail("The stable rung did not show the action for the revealed box.")
		return
	if not await _capture("s03-05-open-box-prompt"):
		return
	_act(upper)
	if upper.mode != &"shelf_reach":
		_fail("One interaction at the stable rung did not start opening the box.")
		return
	if not capture_dir.is_empty():
		await create_timer(0.38).timeout
		upper.shelf_motion.pause()
		var lid_captured := await _capture("s03-06-kath-lifts-lid")
		upper.shelf_motion.play()
		if not lid_captured:
			return
	await create_timer(0.72).timeout
	if upper.mode != &"paper" or not upper.ui.torn_page.visible or not upper.case_open or upper.case_sprite.frame != 1:
		_fail("Opening the reachable box once did not show the note close-up.")
		return
	if not await _capture("s03-07-torn-page"):
		return
	var page_sketch: Node = upper.ui.torn_page.get_node("PagePanel/IncompleteHoistSketch")
	if page_sketch.get_child_count() < 2:
		_fail("The torn page close-up is missing its incomplete hoist sketch.")
		return
	var paper_rung: float = upper.kath.position.y
	upper._unhandled_input(_key(KEY_ESCAPE))
	if state.has_note(&"newton-note") or upper.case_sprite.frame != 1 or upper.mode != &"roam" or upper.kath.position.y != paper_rung:
		_fail("Escaping the note close-up incorrectly collected or removed the page.")
		return
	_act(upper)
	upper._unhandled_input(_key(KEY_ENTER))
	if not state.has_note(&"newton-note") or upper.case_sprite.frame != 2 or not state.flags.get("stacks_page_collected", false):
		_fail("Confirming the page did not record it and empty the case.")
		return
	if not upper.pending_story_lines.has("D22") and not state.flags.get("line_D22", false):
		_fail("The one-time closing line did not play after collecting the page.")
		return
	upper._close_dialogue(false)
	upper._unhandled_input(_key(KEY_J))
	var notebook: CanvasLayer = upper.personal_notebook
	if upper.mode != &"journal" or notebook.records.entry.get("id") != &"newton-note":
		_fail("J did not open the saved torn leaf.")
		return
	var newest: int = notebook.page_index
	upper._unhandled_input(_key(KEY_UP))
	upper._unhandled_input(_key(KEY_ENTER))
	if notebook.page_index != newest or upper.mode != &"journal" or upper.ui.journal != null:
		_fail("Scrolling or Enter opened the old Records view.")
		return
	upper._unhandled_input(_key(KEY_LEFT))
	if notebook.records.entry.get("id") != &"leak-observation":
		_fail("The leak did not have a separate page before the torn leaf.")
		return
	upper._unhandled_input(_key(KEY_J))

	# Descend before leaving; re-entry restores all persistent room props.
	Input.action_press("move_down")
	for i in 200:
		await physics_frame
	Input.action_release("move_down")
	await process_frame
	if upper.kath.locomotion_mode != &"walk":
		_fail("Reaching floor level did not automatically end the climb.")
		return
	upper.kath.position.x = 500.0
	await _tap_key(KEY_E)
	hall = current_scene
	if hall == null or hall.name != "LibraryHall" or hall.kath.position.x != 1530.0:
		_fail("The Upper Stacks exit did not return to the Hall stairway.")
		return
	await _tap_key(KEY_E)
	upper = current_scene
	if upper == null or upper.name != "UpperStacks" or upper.mode != &"roam":
		_fail("Returning to the Upper Stacks replayed the introduction or blocked entry.")
		return
	if not state.flags.get("stacks_bucket_moved", false) or upper.case_sprite.frame != 2 \
		or absf(upper.ladder.position.x - upper.CASE_X) > 5.0:
		_fail("Bucket, ladder, or page state was lost after a round trip.")
		return
	if not upper.leak.over_mouth(upper.bucket.position.x) or not upper.leak.drop.visible:
		_fail("The caught leak did not remain visible after re-entering the stacks.")
		return
	print("WEEK4_SMOKE_OK: gated entry, leak, ladder, climb, page cancel/collect/revisit, return state")
	upper.queue_free()
	state.queue_free()
	for i in 4:
		await process_frame
	quit(0)


func _act(room: Node) -> void:
	room._process(0.0)
	room._unhandled_input(_key(KEY_E))


func _tap_key(code: int) -> void:
	await process_frame
	Input.parse_input_event(_key(code))
	await process_frame
	var release := _key(code)
	release.pressed = false
	Input.parse_input_event(release)
	await process_frame
