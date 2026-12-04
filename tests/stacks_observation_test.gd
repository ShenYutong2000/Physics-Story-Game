extends "res://tests/support/story_test.gd"

const UPPER := preload("res://scenes/upper_stacks.tscn")
const STEP := 1.0 / 60.0


func _tick(room: Node, frames: int) -> void:
	for i in frames:
		room._process(STEP)


func _run() -> void:
	_reset_story()
	state.persistence_enabled = true
	state.save_path_override = "user://stacks-watch-%d.json" % OS.get_process_id()
	var room := await _open_scene(UPPER)
	room.set_process(false)
	room.kath.position.x = room._watch_x()
	await _tap(KEY_E)
	if room.mode != &"observe" or room.observation.focus != 0 or state.flags.has("line_D18"):
		_fail("The floor stance did not open directly on the unprotected seam.")
		return
	# Rapid changes and an abandoned trace must not count as watching a fall.
	await _tap(KEY_DOWN)
	await _tap(KEY_ENTER)
	await _tap(KEY_DOWN)
	await _tap(KEY_UP)
	await _tap(KEY_UP)
	if room.observation.trace_requested or room.leak.trace_time > 0.0:
		_fail("Switching focus retained an abandoned trace request.")
		return
	_tick(room, 27)
	await _tap(KEY_ESCAPE)
	_tick(room, 144)
	if room.mode != &"roam" or not room.kath.visible or state.flags.has("stacks_observed_seam"):
		_fail("Leaving before detachment granted evidence or hid Kath.")
		return
	await create_timer(0.42).timeout
	room.camera.force_update_scroll()
	var pointer: Vector2 = room.get_canvas_transform() * Vector2(room.LEAK_X, 310)
	room._unhandled_input(_mouse_button(pointer, true))
	_tick(room, 200)
	if not state.flags.get("line_D13", false) or state.flags.has("stacks_observed_speed"):
		_fail("Witnessing growth and release did not record just the seam.")
		return
	for i in 180:
		room._process(STEP)
		if room.leak.splash_age < 0.0 and room.leak.elapsed >= 0.98 and room.leak.elapsed < 1.18:
			break
	await create_timer(0.45).timeout
	if not await _capture("01-copper-seam"):
		return
	room.ui.hide_caption()
	await _tap(KEY_DOWN)
	await _tap(KEY_ENTER)
	for i in 250:
		room._process(STEP)
		if room.leak.trace_time > 0.0:
			break
	var first: Vector2 = room.leak.fall_position(0.25, room.leak.trace_release)
	var mid: Vector2 = room.leak.fall_position(0.55, room.leak.trace_release)
	var last: Vector2 = room.leak.fall_position(0.85, room.leak.trace_release)
	var fractions: Array = room.leak.TRACE_FRACTIONS
	if fractions.size() != 3 or not is_equal_approx(fractions[1] - fractions[0], fractions[2] - fractions[1]):
		_fail("The rendered ghost positions did not use equal time intervals.")
		return
	if room.leak.trace_time <= 0.0 or last.y - mid.y <= mid.y - first.y or not state.flags.get("line_D14", false):
		_fail("The optional three positions did not sample an accelerating fall.")
		return
	_tick(room, 28)
	await create_timer(0.45).timeout
	if not await _capture("02-equal-time-trace"):
		return
	room.ui.hide_caption()
	_tick(room, 180)
	if not state.flags.get("line_D15", false) or room.leak.trace_time > 0.0:
		_fail("Direction evidence or temporary tracing was lost.")
		return
	room.ui.hide_caption()
	room._unhandled_input(_mouse_button(Vector2(85, 193), true))
	_tick(room, 210)
	if not state.flags.get("line_D16", false) or room.leak.caught:
		_fail("The floor splash could not be observed before moving the pail.")
		return
	for i in 180:
		room._process(STEP)
		if room.leak.splash_age >= 0.18 and room.leak.splash_age < 0.24:
			break
	await create_timer(0.45).timeout
	if not await _capture("03-floor-splash"):
		return
	room._unhandled_input(_mouse_button(Vector2(110, 54), true))
	room.ui.hide_caption()
	room.kath.position.x = room.placed_x
	await _tap(KEY_E)
	room.kath.position.x = room.LEAK_X - room.push_offset
	await _tap(KEY_E)
	_tick(room, 200)
	if not room._flag("stacks_bucket_moved") or room._flag("line_D18"):
		_fail("Bucket impact skipped verification or spoke D18 automatically.")
		return
	if not state.resume_checkpoint():
		_fail("Observation checkpoint was unreadable.")
		return
	await scene_changed
	room = current_scene
	room.set_process(false)
	room.kath.position.x = room._watch_x()
	await _tap(KEY_E)
	_tick(room, 30)
	if not room._flag("line_D18") or not room._flag("stacks_observed_direction"):
		_fail("Deliberate return after load lost the discoveries or D18.")
		return
	await _tap(KEY_DOWN)
	room._unhandled_input(_mouse_button(Vector2.ZERO, true, MOUSE_BUTTON_WHEEL_DOWN))
	room.ui.hide_caption()
	for i in 240:
		room._process(STEP)
		if room.leak.caught and room.leak.splash_age >= 0.19 and room.leak.splash_age < 0.24:
			break
	await create_timer(0.45).timeout
	if not room.leak.caught or room.ui.caption_panel.visible or not await _capture("04-bucket-splash"):
		_fail("The bucket view lost its landing or repeated an observation line.")
		return
	await _tap(KEY_ESCAPE)
	room.kath.position.x = room.ladder.position.x
	await _tap(KEY_E)
	room.kath.position.x = room.LEAK_X - room.ladder_offset
	room._process(STEP)
	await _tap(KEY_E)
	await _tap(KEY_E)
	room.kath.position.y = room.LADDER_TOP_Y
	await _tap(KEY_E)
	_tick(room, 25)
	if room.mode != &"observe" or not room.observation.probe_available:
		_fail("A locked ladder at the seam did not give access to the optional probe.")
		return
	await _tap(KEY_E)
	for i in 200:
		room._process(STEP)
		if room.leak.splash_age < 0.0 and room.leak.elapsed > 0.32 and room.leak.elapsed < 0.56:
			break
	await create_timer(0.45).timeout
	if not await _capture("05-repair-probe"):
		return
	var bead_point: Vector2 = room.get_canvas_transform() * room.leak.drop.position
	room._unhandled_input(_mouse_button(bead_point, true))
	room._process(STEP)
	if not room._flag("touched_small_drop") or not room._flag("line_D17") or room.leak.release_time >= room.leak.GROW_SECONDS:
		_fail("A deliberate probe failed to release a smaller bead.")
		return
	_tick(room, 90)
	if room.leak.release_time != room.leak.GROW_SECONDS:
		_fail("The probe permanently altered subsequent drops.")
		return
	# The same optional touch remains usable through the remapped action key.
	room.ui.hide_caption()
	for i in 200:
		room._process(STEP)
		if room.leak.splash_age < 0.0 and room.leak.elapsed > 0.32 and room.leak.elapsed < 0.56:
			break
	var settings: Node = root.get_node("GameSettings")
	var old_binding: int = settings.key_bindings["interact"]
	settings._bind_key("interact", KEY_K)
	await _tap(KEY_K)
	settings._bind_key("interact", old_binding)
	if room.leak.release_time >= room.leak.GROW_SECONDS:
		_fail("The remapped interaction key did not touch the small bead.")
		return
	room._process(0.12)
	if room.ui.caption_panel.visible or not await _capture("06-early-release"):
		_fail("Repeating the touch replayed D17 or failed to render early release.")
		return
	await _tap(KEY_ESCAPE)
	if room.kath.locomotion_mode != &"climb" or not room.kath.controls_enabled:
		_fail("Stepping back did not restore the ladder.")
		return
	# A pre-3b checkpoint may already have a catch but no observation flags.
	_reset_story()
	state.flags["stacks_bucket_moved"] = true
	state.flags["stacks_ladder_x"] = room.CASE_X
	state.save_checkpoint(room.scene_file_path)
	state.resume_checkpoint()
	await scene_changed
	room = current_scene
	room.set_process(false)
	_tick(room, 180)
	if room._flag("line_D18") or room._flag("stacks_observed_seam") or not room.leak.caught:
		_fail("An older, protected save was credited simply for being in the room.")
		return
	room.kath.position.x = room._watch_x()
	await _tap(KEY_E)
	_tick(room, 30)
	if not room._flag("line_D18") or room.observation.probe_available:
		_fail("Catch-first play missed the voluntary return or offered the probe from the floor.")
		return
	await _tap(KEY_DOWN)
	_tick(room, 12)
	await _tap(KEY_ESCAPE)
	if room._flag("stacks_observed_speed") or room._flag("stacks_observed_direction"):
		_fail("A pan interrupted before the fall still recorded evidence.")
		return
	room.kath.position.x = room.CASE_X
	Input.action_press("move_down")
	await _tap(KEY_E)
	Input.action_release("move_down")
	if room.kath.locomotion_mode != &"push":
		_fail("A ladder parked at the case in an old save could not be rolled to the leak.")
		return
	room._end_ladder_push()
	room.kath.position.x = room._watch_x()
	await _tap(KEY_E)
	await _tap(KEY_J)
	if room.mode != &"journal" or room.observation.visible or not room.kath.visible or room.leak.probe_visible:
		_fail("Opening J from observation did not restore Kath and clear the probe.")
		return
	state.persistence_enabled = false
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(state.save_path_override + suffix))
	_pass("three continuous foci, physical evidence, timed ghosts, return, checkpoint and optional ladder probe")
