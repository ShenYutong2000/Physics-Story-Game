extends "res://tests/support/story_test.gd"

const UPPER := preload("res://scenes/upper_stacks.tscn")


func _run() -> void:
	_reset_story()
	state.save_path_override = "user://stacks-bucket-%d.json" % OS.get_process_id()
	state.persistence_enabled = true
	state.flags["machine_baseline_recorded"] = true
	state.flags["hall_rain_heavy"] = true
	state.flags["hall_round_filed"] = true
	for id in state.HALL_NOTE_IDS:
		state.add_note_once(id, String(id), "Observation")
	state.pending_spawn_tag = &"from-hall"
	var room: Node2D = await _open_scene(UPPER)
	if room.mode != &"roam" or state.flags.get("line_D12", false):
		_fail("D12 ran before a drop or blocked free movement.")
		return
	await create_timer(5.1).timeout
	if not state.flags.get("line_D12", false):
		_fail("The first floor impact did not lead to D12.")
		return
	if room.observation_notebook_available():
		_fail("A new playthrough opened the observation notebook before the first catch.")
		return
	var start_x: float = room.placed_x
	var start := Vector2(start_x, room.bucket.position.y - 40)
	# Drive the normal cycle in small steps so captures at both sizes show
	# the same drop and impact. Physics and window rendering still run.
	room.set_process(false)
	room.ui.hide_caption()
	room.camera.release(0.0)
	room.camera.force_update_scroll()
	room.kath.position.x = room.RETURN_X
	if room._proximity_target().get("id") != &"return":
		_fail("Parking the bucket by the desk hid the stair interaction at the landing.")
		return
	room.kath.position.x = start_x - 70.0
	room._process(0.0)
	var target: Dictionary = room._proximity_target()
	if start_x <= room.DESK_X or start_x >= room.RETURN_X or room.LEAK_X - start_x < 800.0 \
		or target.get("id") != &"bucket" or target["anchor"].x != start_x or not room.roam_icon.visible:
		_fail("The parked bucket and its icon were not together beside the desk.")
		return
	if not await _capture("00-bucket-beside-desk"):
		return
	room._unhandled_input(_key(KEY_E))
	room._process(0.2)
	if not _grip_aligned(room):
		_fail("Kath's hand did not meet the bucket rim when taking hold beside the desk.")
		return
	if not await _capture("00a-grip-beside-desk"):
		return
	room._unhandled_input(_key(KEY_ESCAPE))
	# The narrow space beside the stair also lets Kath approach from the right.
	room.kath.position.x = start_x + 28.0
	room._unhandled_input(_key(KEY_E))
	room._process(0.2)
	if room.push_offset >= 0.0 or not _grip_aligned(room):
		_fail("Taking hold from the stair side did not align the mirrored pose.")
		return
	room._unhandled_input(_key(KEY_ESCAPE))
	room.kath.position.x = start_x - 70.0
	await _drag_on(room, start, start + Vector2(240, 0), false)
	room._process(0.04)
	room._process(0.16)
	if not _grip_aligned(room):
		_fail("Kath's hand separated from the bucket after dragging away from the desk.")
		return
	if not await _capture("00b-grip-after-drag"):
		return
	room._unhandled_input(_key(KEY_ESCAPE))
	if room.mode != &"roam" or room.placed_x != start_x or room.bucket.position.x != start_x or state.flags.has("stacks_bucket_x") or room.bucket_pose.visible:
		_fail("Esc failed to restore the last set-down position.")
		return
	var miss_x: float = room.LEAK_X - 96.0
	await _drag_on(room, start, Vector2(miss_x, start.y))
	if room.placed_x != miss_x or state.has_note(&"leak-observation"):
		_fail("Mouse placement snapped to a target or granted credit before impact.")
		return
	if not state.resume_checkpoint():
		_fail("The miss position was not saved on release.")
		return
	await scene_changed
	room = current_scene
	room.set_process(false)
	if room.mode != &"roam" or room.placed_x != miss_x or room.ui.caption_panel.visible:
		_fail("Reload lost the off-centre position or replayed the entry caption.")
		return
	var saved_edge: float = float(state.flags.get("stacks_wet_edge", 0.4))
	if not is_equal_approx(room.wet_edge, saved_edge):
		_fail("Reload changed the actual edge of the wet patch.")
		return
	room.kath.position.x = miss_x - 48
	room._process(maxf(0.0, room.leak.GROW_SECONDS - room.leak.elapsed))
	var release_y: float = room.leak.drop.position.y
	room._process(0.2)
	var mid_y: float = room.leak.drop.position.y
	room._process(0.2)
	if mid_y <= release_y or room.leak.drop.position.y - mid_y <= mid_y - release_y:
		_fail("The drop did not travel farther in the second equal time interval.")
		return
	if not _next_impact(room) or room.leak.caught or state.has_note(&"leak-observation") or not state.flags.get("line_D12_MISS", false):
		_fail("An off-centre bucket did not yield a floor impact and a single retry caption.")
		return
	var floor_sound: AudioStream = room.drip_player.stream
	room._process(0.15)
	await create_timer(0.35).timeout
	if not await _capture("01-floor-splash"):
		return
	room.ui.hide_caption()
	if not _next_impact(room) or room.ui.caption_panel.visible:
		_fail("An unchanged miss repeated its caption.")
		return
	room.kath.position.x = miss_x - 30
	room._unhandled_input(_key(KEY_E))
	await _push_bucket_right_to_leak(room)
	room._process(0.22)
	if room.mode != &"bucket" or not room.leak.over_mouth(room.bucket.position.x):
		_fail("Keyboard pushing did not move the mouth across the drop path.")
		return
	if not room.bucket_pose.visible or room.bucket_pose.frame not in [3, 4] or room.kath.animated_sprite.visible:
		_fail("The moving bucket did not use Kath's low walking pose.")
		return
	if not _grip_aligned(room):
		_fail("Kath's hand separated from the bucket during a keyboard push step.")
		return
	if not await _capture("05-bucket-push-step"):
		return
	if not _next_impact(room) or not room.leak.caught or state.has_note(&"leak-observation"):
		_fail("A moving bucket did not intercept the water, or awarded early credit.")
		return
	room._process(0.55)
	room._process(1.8)
	if not await _capture("02-slide-under-drop"):
		return
	room._update_watch_icon()
	if not room.watch_icon.visible or room.watch_icon.kind != &"observe":
		_fail("Holding the bucket did not offer a separate set-down and watch action.")
		return
	if not await _capture("06-set-down-and-watch"):
		return
	room._unhandled_input(_key(KEY_UP))
	var chosen_x: float = room.placed_x
	if room.mode != &"observe" or room.kath.locomotion_mode != &"walk" or state.has_note(&"leak-observation"):
		_fail("Up did not set down the pail and open observation without granting an early catch.")
		return
	if not _next_impact(room) or not room.leak.caught or not state.has_note(&"leak-observation") or room.drip_player.stream == floor_sound:
		_fail("The set-down bucket lost its distinct impact, sound or evidence.")
		return
	if not state.flags.get("line_D12_CAUGHT", false) or room.leak_inspected:
		_fail("Success required the optional inspection or lost the one-time success caption.")
		return
	room.ui.hide_caption()
	room._process(0.42)
	if not state.flags.get("line_D18", false):
		_fail("Watching immediately after setting down delayed D18 until a second visit.")
		return
	room._unhandled_input(_key(KEY_ESCAPE))
	room._process(0.15)
	await create_timer(0.35).timeout
	if not await _capture("03-bucket-splash"):
		return
	var contained_edge: float = room.wet_edge
	if not state.resume_checkpoint():
		_fail("Could not reload the successful catch.")
		return
	await scene_changed
	room = current_scene
	room.set_process(false)
	if room.placed_x != chosen_x or not _next_impact(room) or not room.leak.caught or room.ui.caption_panel.visible:
		_fail("Reload lost the exact successful placement or replayed its reaction.")
		return
	if not is_equal_approx(room.wet_edge, contained_edge):
		_fail("Reloading a caught drip expanded the old water stain.")
		return
	room.kath.position.x = room.kath.right_limit
	room._unhandled_input(_key(KEY_E))
	room._process(0.0)
	await create_timer(0.45).timeout
	if not await _capture("04-lower-shelves"):
		return
	room.camera.release(0.0)
	room.camera.force_update_scroll()
	var note_count: int = state.notes.size()
	var draft := "[[0.52,0.58],[0.54,0.19],[0.61,0.0]]"
	state.flags["stacks_sketch_3"] = draft
	state.flags["stacks_sketch_selected"] = 3
	state.flags["stacks_observed_splash"] = true
	room.kath.position.x = chosen_x
	await _drag_on(room, Vector2(chosen_x, start.y), start)
	if state.flags.get("stacks_bucket_moved", false) or not _next_impact(room) or room.leak.caught or state.notes.size() != note_count:
		_fail("Moving the bucket away did not expose the boards while preserving Kath's record.")
		return
	room.kath.position.x = room.LEAK_X
	room._process(0.0)
	var visible_icons: Array = room.proximity_layer.get_children().filter(func(icon: Node) -> bool: return icon is Sprite2D and icon.visible)
	if visible_icons.size() != 1 or visible_icons[0].kind != &"observe" or not room.watch_prompt.visible:
		_fail("The displaced bucket did not leave a single eye by the leak.")
		return
	if not await _capture("07-resume-notes-with-bucket-off-centre"):
		return
	room._unhandled_input(_key(KEY_R))
	if room.mode != &"sketch" or room.sketchbook.selected != 3 or state.flags["stacks_sketch_3"] != draft:
		_fail("R did not reopen the exact saved splash draft beside the leak.")
		return
	await create_timer(0.42).timeout
	if not await _capture("08-reopened-splash-draft"):
		return
	room._unhandled_input(_key(KEY_ESCAPE))
	room._unhandled_input(_key(KEY_UP))
	room._unhandled_input(_key(KEY_DOWN))
	room._unhandled_input(_key(KEY_DOWN))
	room._unhandled_input(_key(KEY_R))
	if room.mode != &"sketch" or room.sketchbook.selected != 3:
		_fail("Viewing the splash could not return to the draft while the bucket was displaced.")
		return
	room._unhandled_input(_key(KEY_ESCAPE))
	room.kath.position.x = room.DESK_X
	room._unhandled_input(_key(KEY_E))
	if room.mode != &"sketch" or state.flags["stacks_sketch_3"] != draft or state.flags.get("stacks_bucket_moved", false):
		_fail("Opening the desk notebook lost the draft or credited a catch.")
		return
	room._unhandled_input(_key(KEY_ESCAPE))
	room.kath.position.x = room.RETURN_X
	room._unhandled_input(_key(KEY_J))
	if room.mode != &"journal" or room.personal_notebook.records.entry.get("id") != &"drop-sketch-3" or state.flags["stacks_sketch_3"] != draft:
		_fail("J away from the leak did not show the saved splash draft.")
		return
	room._unhandled_input(_key(KEY_ESCAPE))
	room.camera.release(0.0)
	room.camera.force_update_scroll()
	room._process(room.leak.SPLASH_SECONDS + 0.01)
	room._process(room.leak.GROW_SECONDS + room.leak.FALL_SECONDS * 0.96)
	room.kath.position.x = start_x
	await _drag_on(room, start, Vector2(chosen_x, start.y))
	if not _next_impact(room) or room.leak.caught or state.flags.get("stacks_bucket_moved", false):
		_fail("A bucket placed after the drop passed its rim caught that drop retroactively.")
		return
	if not _next_impact(room) or not room.leak.caught or state.notes.size() != note_count:
		_fail("The following drop did not restore the catch with the original note.")
		return
	# Previously completed saves had no horizontal position.
	state.flags.erase("stacks_bucket_x")
	state.flags["stacks_bucket_moved"] = true
	state.save_checkpoint(room.scene_file_path)
	state.resume_checkpoint()
	await scene_changed
	room = current_scene
	room.set_process(false)
	if not _next_impact(room) or not room.leak.caught or room.ui.caption_panel.visible or state.notes.size() != note_count:
		_fail("A legacy caught bucket failed to restore quietly below the seam.")
		return
	state.persistence_enabled = false
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(state.save_path_override + suffix))
	_pass("keyboard and mouse, cancel, misses, rim crossings, saved positions, draft recovery and legacy catch")


func _grip_aligned(room: Node2D) -> bool:
	var pose = room.bucket_pose
	if room.mode != &"bucket" or not pose.visible or pose.frame < 2:
		return false
	var hand := Vector2(pose.HANDS[pose.frame] - pose.PIVOTS[pose.frame].x, 0.0)
	var rim_x: float = room.bucket.global_position.x - signf(room.push_offset) * 43.0
	return absf(pose.to_global(hand).x - rim_x) <= 1.0


func _next_impact(room: Node2D) -> bool:
	# Exit the previous splash before looking for a fresh impact.
	for frame in 200:
		var falling: bool = room.leak.splash_age < 0.0
		room._process(1.0 / 60.0)
		if falling and room.leak.splash_age >= 0.0:
			return true
	return false
