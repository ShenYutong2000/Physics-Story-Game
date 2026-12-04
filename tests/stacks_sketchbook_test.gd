extends "res://tests/support/story_test.gd"
const UPPER := preload("res://scenes/upper_stacks.tscn")


func _run() -> void:
	_reset_story()
	state.persistence_enabled = true
	state.save_path_override = "user://sketch-test-%d.json" % OS.get_process_id()
	state.flags["stacks_bucket_moved"] = true
	state.flags["stacks_intro_seen"] = true
	var room: Node2D = await _open_scene(UPPER)
	room._interact_case()
	if room.case_open or state.flags.get("stacks_case_open", false):
		_fail("The case opened before the observation records.")
		return
	room.kath.position.x = room.DESK_X
	await _tap(KEY_E)
	if room.mode != &"sketch":
		_fail("The dry desk did not open Kath's notebook.")
		return
	var book: CanvasLayer = room.sketchbook
	await _tap(KEY_ENTER)
	if book.editing:
		_fail("An unseen observation was filled in.")
		return
	await create_timer(0.36).timeout
	if not await _capture("01-empty-observations"):
		return
	await _tap(KEY_O)
	if room.mode != &"observe" or room.observation.focus != 0:
		_fail("The notebook did not lead back to its observation.")
		return
	await _tap(KEY_ESCAPE)
	await process_frame
	if room.mode != &"sketch":
		_fail("Stepping back did not restore the notebook.")
		return
	for key in ["seam", "speed", "direction", "splash"]:
		state.flags["stacks_observed_" + key] = true
	# A cancelled mark is not committed.
	await _tap(KEY_ENTER)
	await _tap(KEY_ESCAPE)
	if not book.marks(0).is_empty() or room.mode != &"sketch":
		_fail("Esc cleared the page or saved an unfinished pencil mark.")
		return
	# The full draft remains editable after a comparison finds the wrong order.
	_place_tile(room, book, 2, 0)
	_place_tile(room, book, 0, 1)
	_place_tile(room, book, 1, 2)
	if book.marks(0).size() != 3 or book.replay < 0.0 or book._valid(0, book.marks(0)):
		_fail("A comparison discarded the draft or accepted an invalid sequence.")
		return
	_place_tile(room, book, 0, 0)
	_place_tile(room, book, 1, 1)
	if not book._valid(0, book.marks(0)) or book.marks(0, true).size() != 3:
		_fail("Swapping the two observations lost the original draft.")
		return
	await create_timer(0.36).timeout
	if not await _capture("02-copper-seam"):
		return
	await _tap(KEY_ESCAPE)
	if not state.resume_checkpoint():
		_fail("The partly completed page could not be loaded.")
		return
	await scene_changed
	room = current_scene
	room.kath.position.x = room.DESK_X
	await _tap(KEY_E)
	book = room.sketchbook
	if book.marks(0).size() != 3 or book.marks(0, true).size() != 3:
		_fail("Loading lost the finished cell or its faint first marks.")
		return
	# Free order, using keyboard placement and cursor movement.
	book._choose(2)
	await _tap(KEY_ENTER)
	for i in 5:
		await _tap(KEY_UP)
	await _tap(KEY_ENTER)
	await _tap(KEY_ENTER)
	for i in 5:
		await _tap(KEY_DOWN)
	await _tap(KEY_ENTER)
	await create_timer(0.36).timeout
	if not await _capture("03-toward-the-floor"):
		return
	book._choose(3)
	for point in [Vector2(0.50, 0.66), Vector2(0.57, 0.33), Vector2(0.65, 0.83)]:
		_place_mouse(room, book, point)
	if book._valid(3, book.marks(3)):
		_fail("A splash that ends on the bucket wall was accepted.")
		return
	var splash_plot: Rect2 = book.ink_rect(3)
	await _drag_on(room, splash_plot.position + Vector2(0.65, 0.83) * splash_plot.size, splash_plot.position + Vector2(0.65, 0.66) * splash_plot.size)
	if not book._valid(3, book.marks(3)):
		_fail("Returning the splash to the water did not match the observation.")
		return
	await create_timer(0.9).timeout
	if not await _capture("04-at-the-water"):
		return
	await _tap(KEY_ESCAPE)
	room.kath.position.x = room._watch_x()
	room.observation.begin(false)
	room.observation._frame(1)
	await _tap(KEY_R)
	if room.mode != &"sketch" or book.selected != 1 or not room.kath.holding_notebook:
		_fail("The observation shortcut did not open the relevant page at the leak.")
		return
	await _tap(KEY_H)
	if not book.help_visible:
		_fail("The notebook hint key did not explain how to place a mark.")
		return
	for point in [Vector2(0.5, 0.15), Vector2(0.5, 0.5), Vector2(0.5, 0.85)]:
		_place_mouse(room, book, point)
	if book.marks(1).size() != 3 or state.flags.get("stacks_sketches_done", false) or book.replay < 0.0:
		_fail("The equal-distance draft did not stay on the page for comparison.")
		return
	await _tap(KEY_QUESTION)
	if not book.help_visible or book.feedback != book.REVIEW_TEXT[1]:
		_fail("The question-mark shortcut did not point to the mismatch in the replay.")
		return
	await create_timer(1.2).timeout
	if not await _capture("05-equal-beat-comparison"):
		return
	await _tap(KEY_R)
	await _tap(KEY_UP)
	await _tap(KEY_UP)
	await _tap(KEY_ENTER)
	if book.marks(1, true).size() != 3:
		_fail("Revising one water marker lost the earlier three beats.")
		return
	if not state.flags.get("stacks_sketches_done", false):
		_fail("Four valid records did not complete the notebook.")
		return
	await _tap(KEY_C)
	if int(state.flags.get("stacks_favorite_question", -1)) != 1:
		_fail("The optional question circle was not saved.")
		return
	await create_timer(0.2).timeout
	if not await _capture("02-four-records"):
		return
	# This was the last state reached by saves made before the shelf reveal.
	state.flags["stacks_case_hint_seen"] = true
	state.flags["line_D19_DAMP"] = true
	await _tap(KEY_ESCAPE)
	room.ui.hide_caption()
	room._process(0)
	if room.mode != &"case_discovery" or room._case_revealed():
		_fail("The old damp-shelf hint prevented the new discovery from starting.")
		return
	await create_timer(0.97).timeout
	room.set_process(false)
	var falling_captured := await _capture("s03-02-books-falling")
	room.set_process(true)
	if not falling_captured:
		return
	await _tap(KEY_ESCAPE)
	if room.mode != &"roam" or not room._case_revealed() or room.damp_shelf.progress != 1.0:
		_fail("Skipping the discovery left the books or box in mid-animation.")
		return
	if not state.resume_checkpoint():
		_fail("The discovery did not save on completion.")
		return
	await scene_changed
	room = current_scene
	if room.mode != &"roam" or not room.case_sprite.visible or room.case_open or room.damp_shelf.progress != 1.0 \
			or not state.flags.get("line_D19_BOX", false) or room.ui.caption_panel.visible:
		_fail("Reloading the revealed box replayed the discovery or lost the settled props.")
		return
	var settings := root.get_node("GameSettings")
	var original_key: int = settings.key_bindings["interact"]
	settings._bind_key("interact", KEY_K)
	room.kath.position.x = room.ladder.position.x - 86.0
	var canvas: Transform2D = room.get_canvas_transform()
	var grip: Vector2 = room.ladder.position + Vector2(-62, -158)
	await _drag_on(room, canvas * grip, canvas * (grip + Vector2(room.CASE_X - room.ladder.position.x - 12.0, 0)))
	if room.mode != &"ladder_move" or not room.ladder_pose.visible:
		_fail("Dragging the ladder did not use the held push pose.")
		return
	await create_timer(0.10).timeout
	if room.ladder_pose.roll.playing or not room._ladder_at_case():
		_fail("Releasing the drag did not stop the motion at the shelf.")
		return
	room._unhandled_input(_mouse_button(canvas * (room.ladder.position - Vector2(55, 22)), true))
	if room.mode != &"roam" or not is_equal_approx(room.ladder.position.x, room.CASE_X):
		_fail("Clicking the wheels did not lock the ladder neatly at the brass plate.")
		return
	room._unhandled_input(_mouse_button(canvas * (room.ladder.position - Vector2(0, 250)), true))
	await create_timer(1.56).timeout
	if not room._shelf_in_reach() or not room.roam_icon.visible or room.roam_icon.kind != &"operate" or room.ui.prompt.visible:
		_fail("Clicking a high rung did not give the remapped box prompt.")
		return
	await _tap(KEY_K)
	await _tap(KEY_ESCAPE)
	if room.mode != &"roam" or not room._case_revealed() or not room.case_sprite.visible or room.case_open:
		_fail("Interrupting the reach changed the revealed, closed box.")
		return
	if not await _capture("s03-04-box-remapped-prompt"):
		return
	room._unhandled_input(_mouse_button(room.get_canvas_transform() * room.DampShelf.BOX, true))
	await create_timer(0.72).timeout
	if room.mode != &"paper" or not room.case_open or not room.ui.torn_page.visible:
		_fail("Clicking the revealed box did not immediately lead to its note view.")
		return
	await _tap(KEY_ESCAPE)
	if state.flags.get("stacks_page_collected", false):
		_fail("Cancelling collected the torn page.")
		return
	await _tap(KEY_K)
	var keep_at: Vector2 = room.ui.torn_page_instruction.get_global_rect().position + Vector2(90, 20)
	room._unhandled_input(_mouse_button(keep_at, true))
	settings._bind_key("interact", original_key)
	if not state.has_note(&"newton-note") or not state.resume_checkpoint():
		_fail("Collecting the old page was not saved immediately.")
		return
	await scene_changed
	room = current_scene
	if room.case_sprite.frame != 2 or not state.flags.get("stacks_sketches_done", false):
		_fail("Loading lost the page or notebook progress.")
		return
	# Legacy collected pages stay accessible, with no invented pencil marks.
	state.flags.erase("stacks_sketches_done")
	state.flags.erase("stacks_case_revealed")
	state.flags["stacks_ladder_x"] = 1012.0
	state.save_checkpoint(room.scene_file_path)
	state.resume_checkpoint()
	await scene_changed
	room = current_scene
	if not state.flags.get("stacks_sketches_done", false) or room.case_sprite.frame != 2 \
			or not room.case_sprite.visible or room.damp_shelf.progress != 1.0 or room.ladder.position.x != 1012.0:
		_fail("A legacy collected-page save became blocked.")
		return
	if room.mode != &"roam" or room._case_available():
		_fail("A legacy collected-page save replayed the discovery.")
		return
	state.persistence_enabled = false
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(state.save_path_override + suffix))
	_pass("free order, mouse and keyboard, partial save, ghost revisions, optional circle, case and legacy page")


func _place_mouse(room: Node, book: Node, point: Vector2) -> void:
	var bounds: Rect2 = book.ink_rect(book.selected)
	var at := bounds.position + point * bounds.size
	room._unhandled_input(_mouse_button(at, true))
	room._unhandled_input(_mouse_button(at, false))


func _place_tile(room: Node, book: Node, tile: int, slot: int) -> void:
	var tray := Vector2(382 + tile * 140, 663)
	var field: Rect2 = book.ink_rect(0)
	var at := field.position + Vector2((slot + 0.5) / 3.0, 0.38) * field.size
	room._unhandled_input(_mouse_button(tray, true))
	room._unhandled_input(_mouse_button(at, false))

