extends "res://tests/support/story_test.gd"
## Follow the actual basement return into the first upstairs catch.
const MACHINE := preload("res://scenes/machine_room.tscn")


func _run() -> void:
	_reset_story()
	state.persistence_enabled = false
	for key in ["hall_intro_seen", "hall_checklist_discovered", "hall_round_filed", "machine_intro_seen", "hall_door_latched", "hall_window_fixed", "hall_clock_wound", "hall_east_key_sorted"]:
		state.flags[key] = true
	for id in state.HALL_NOTE_IDS:
		state.add_note_once(id, String(id), "Observation")
	state.pending_spawn_tag = &"from-hall"
	var room: Node2D = await _open_scene(MACHINE)
	room.kath.position.x = room.get_node("PlatformSteps").approach_x
	await _tap(KEY_UP)
	await create_timer(1.1).timeout
	room.kath.position.x = room.get_node("Gauge").approach_x
	await _tap(KEY_E)
	await create_timer(0.5).timeout
	for step in 8:
		await _tap(KEY_RIGHT)
	await _tap(KEY_ENTER)
	if not state.flags.get("machine_baseline_recorded", false):
		_fail("The basement reading did not save before the upstairs route.")
		return
	await _tap(KEY_ESCAPE)
	await create_timer(0.45).timeout
	room.kath.position.x = room.get_node("PlatformSteps").approach_x
	await _tap(KEY_DOWN)
	await create_timer(1.1).timeout
	room.kath.position.x = room.return_exit.approach_x
	await _tap(KEY_E)
	await process_frame
	room = current_scene
	await create_timer(4.5).timeout
	if room.name != "LibraryHall" or not state.flags.get("line_D11", false) or not state.upper_stacks_unlocked():
		_fail("Returning from the actual reading lost D11 or the upstairs access.")
		return
	room.kath.position.x = 1530
	await _tap(KEY_E)
	await process_frame
	room = current_scene
	if room.name != "UpperStacks" or room.mode != &"roam" or state.flags.get("line_D12", false):
		_fail("The library stairs did not reach the first upstairs drip.")
		return
	if not await _capture("01-upstairs-arrival"):
		return
	await create_timer(5.0).timeout
	if not state.flags.get("line_D12", false):
		_fail("The upstairs impact did not lead to the books reaction.")
		return
	# The player's keyboard command takes over the approach and grabs the pail.
	room.kath.position.x = room.placed_x - 35
	await _tap(KEY_E)
	if room.mode != &"bucket" or room.first_drop.pose.visible:
		_fail("The pail interaction did not take over the entry movement.")
		return
	await _push_bucket_right_to_leak(room)
	await process_frame
	await _tap(KEY_E)
	await create_timer(2.8).timeout
	if not state.flags.get("stacks_bucket_moved", false) or not state.has_note(&"leak-observation"):
		_fail("The continuous route did not protect the books with a real caught drop.")
		return
	# Stand in the exact overlap where the primary action selects the bucket.
	room.kath.position.x = room.placed_x + 12.0
	await process_frame
	if not room.watch_icon.visible or not room.roam_icon.visible or room.roam_icon.kind != &"operate" or room.ui.prompt.visible:
		_fail("Standing by the pail did not offer a separate Watch action while preserving Move.")
		return
	if not room.watch_prompt.visible or room.watch_prompt.text != "↑ Watch the drip":
		_fail("The eye did not explain how to watch the drip beside the pail.")
		return
	if not await _capture("02-watch-beside-bucket"):
		return
	room._unhandled_input(_mouse_button(room.watch_icon.position, true))
	if room.mode != &"observe" or room.watch_prompt.visible:
		_fail("Clicking Watch did not open observation and hide the proximity prompt.")
		return
	await _tap(KEY_ESCAPE)
	await _tap(KEY_UP)
	if room.mode != &"observe":
		_fail("The catch cue did not let the player watch the next drop from beside the bucket.")
		return
	await _tap(KEY_DOWN)
	await create_timer(5.6).timeout
	if not state.flags.get("stacks_observed_speed", false) or room.observation._record_cell() != 1:
		_fail("Watching from the bucket did not enable immediate recording of the fall.")
		return
	if not await _capture("03-watch-to-record"):
		return
	room._unhandled_input(_mouse_button(room.observation.RECORD.get_center(), true))
	if room.mode != &"sketch" or room.sketchbook.selected != 1 or not room.kath.holding_notebook:
		_fail("Clicking Record this drop did not open the matching notebook page from observation.")
		return
	await create_timer(0.45).timeout
	if not await _capture("04-record-at-the-leak"):
		return
	await _tap(KEY_ESCAPE)
	var visible_icons: Array = room.proximity_layer.get_children().filter(func(icon: Node) -> bool: return icon is Sprite2D and icon.visible)
	if visible_icons.size() != 2 or not visible_icons.has(room.watch_icon) or not visible_icons.has(room.roam_icon):
		_fail("The leak displayed an extra record icon alongside the eye and bucket actions.")
		return
	if not await _capture("05-eye-by-the-leak"):
		return
	await _tap(KEY_R)
	if room.mode != &"sketch":
		_fail("R beside the leak did not open the notebook.")
		return
	await _tap(KEY_ESCAPE)
	await _tap(KEY_UP)
	if room.mode != &"observe":
		_fail("Up stopped working after a notebook entry had been found.")
		return
	await _tap(KEY_ESCAPE)
	var seam: Vector2 = room.get_canvas_transform() * room.leak.SEAM
	room._unhandled_input(_mouse_button(seam, true))
	if room.mode != &"observe":
		_fail("The copper seam could not be clicked directly from beside the pail.")
		return
	await _tap(KEY_ESCAPE)
	room.kath.position.x = room.RETURN_X
	await process_frame
	if room.watch_prompt.visible:
		_fail("The Watch prompt remained visible out of reach of the leak.")
		return
	await _tap(KEY_E)
	await process_frame
	room = current_scene
	room.kath.position.x = 1530
	await _tap(KEY_E)
	await process_frame
	room = current_scene
	if room.name != "UpperStacks" or room.first_drop.phase != room.first_drop.Phase.OFF or not state.flags.get("stacks_bucket_moved", false):
		_fail("Revisiting repeated the introduction or lost the catch.")
		return
	_pass("basement record, D11, upstairs impact, keyboard push, catch, on-site record and quiet revisit")

