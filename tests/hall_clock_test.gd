extends "res://tests/support/story_test.gd"
## The real input path separates opening, holding and the optional observation.


func _run() -> void:
	_reset_story()
	state.save_path_override = "user://clock-test-%d.json" % OS.get_process_id()
	state.persistence_enabled = true
	var hall := await _new_hall(false)
	if not await _check_clock_approach(hall):
		return
	hall.kath.position.x = 967
	await _tap(KEY_E)
	await create_timer(0.1).timeout
	hall._unhandled_input(_key(KEY_ESCAPE))
	await create_timer(FOCUS_OUT).timeout
	if hall.kath.reaching or not is_equal_approx(hall.kath.position.x, 967.0):
		_fail("Cancelling the approach left a delayed reach or moved Kath.")
		return
	if hall.mode != &"roam" or not hall.camera.is_at_rest() or hall.clock_winding_progress != 0:
		_fail("Esc during the first push-in left camera or winding input active.")
		return
	await _tap(KEY_E)
	await create_timer(FOCUS_IN).timeout
	var clock: Control = hall.focus.clock_view
	if not hall.focus.shot or hall.focus.frame.visible or clock.phase != &"overview":
		_fail("The first press did not show the whole clock.")
		return
	if hall.interaction_icon.visible or not hall.focus.primary_prompt.text.contains("Open clock") \
		or hall.focus.alternate_prompt.visible:
		_fail("The clock overview offered a shortcut past the hinged cover.")
		return
	if not await _capture("s01-02-clock-choice"):
		return
	await _hold_on(hall, KEY_E, 0.6)
	if hall.clock_winding_progress != 0:
		_fail("Holding the opening press also wound the weight.")
		return
	await _hold_on(hall, KEY_E, 0.3)
	if hall.clock_winding_progress != 0 or not state.flags.get("line_D00", false):
		_fail("Opening the housing bypassed the checklist requirement.")
		return
	state.flags["hall_checklist_discovered"] = true
	await create_timer(4.0).timeout
	if clock.phase != &"detail" or clock.progress != 0:
		_fail("The opening input also wound the weight.")
		return
	if not await _capture("s01-03-clock-winding"):
		return
	if not _check_clearance(clock):
		return
	var settings: Node = root.get_node("GameSettings")
	settings._apply_binding("interact", KEY_K)
	settings.key_bindings["interact"] = KEY_K
	hall.focus._refresh_close_controls()
	if not hall.focus.primary_prompt.text.contains("hold K"):
		_fail("The winding instructions ignored the remapped interaction key.")
		return
	hall._unhandled_input(_key(KEY_K))
	await create_timer(1.1).timeout
	var expected_position: Vector2 = clock.world.transform * clock.works.grip()
	if clock.figure.position.distance_to(expected_position) > 2:
		_fail("Kath lost the crank while lifting.")
		return
	hall._unhandled_input(_release(KEY_K))
	settings._apply_binding("interact", KEY_E)
	settings.key_bindings["interact"] = KEY_E
	var held_progress: float = hall.clock_winding_progress
	if held_progress < 0.28 or held_progress > 0.43 or state.has_note(&"clock-housing"):
		_fail("The keyboard hold did not accumulate partial winding.")
		return
	if absf(clock.progress - held_progress) > 0.02 or absf(hall.clock_motion.winding_progress - held_progress) > 0.02:
		_fail("The two views did not follow the saved weight progress.")
		return
	if hall.clock_motion.BEAT_SECONDS != 1.0 or not is_equal_approx(clock.works.weight_top(), clock.works.MARK + clock.works.LIFT * (1.0-held_progress)):
		_fail("The beat or cable lift changed independently of the clock geometry.")
		return
	if not await _capture("03-partly-wound"):
		return
	await create_timer(0.15).timeout
	if not is_equal_approx(hall.clock_winding_progress, held_progress):
		_fail("Releasing the handle kept winding.")
		return
	# Simulate a save from when the inside lid had a separate investigation.
	state.add_note_once(&"clock-inner-cover", "Inside the cover", "Obsolete entry")
	state.flags["hall_clock_cover_open"] = true
	state.flags["line_O05"] = true
	hall._unhandled_input(_key(KEY_ESCAPE))
	await create_timer(FOCUS_OUT).timeout
	hall.queue_free()
	await process_frame
	state.flags.clear()
	if not state.resume_checkpoint():
		_fail("The partial clock checkpoint could not be read.")
		return
	await process_frame
	hall = current_scene
	if state.has_note(&"clock-inner-cover") or state.flags.has("hall_clock_cover_open") or state.flags.has("line_O05"):
		_fail("Loading restored the retired clock investigation.")
		return
	hall.kath.position.x = 967
	await _tap(KEY_E)
	await create_timer(FOCUS_IN).timeout
	await _approach_clock(hall)
	clock = hall.focus.clock_view
	if absf(hall.clock_winding_progress - held_progress) > 0.02:
		_fail("Save/load lost a partly wound weight.")
		return
	# A missed pointer hold cannot accumulate progress.
	hall._unhandled_input(_mouse_button(Vector2(1590, 200), true))
	await create_timer(0.15).timeout
	hall._unhandled_input(_mouse_button(Vector2(1590, 200), false))
	if not is_equal_approx(hall.clock_winding_progress, held_progress):
		_fail("Holding the background wound the clock.")
		return
	var grip: Vector2 = clock.world.get_global_transform() * clock._hand_at
	hall._unhandled_input(_mouse_button(grip, true))
	await create_timer(0.18).timeout
	var axis: Vector2 = clock.world.to_global(clock.works.AXLE)
	var ray := grip - axis
	for angle in [-0.35, -0.15, 0.0]:
		_move_mouse(hall, axis + ray.rotated(angle))
	if not is_equal_approx(clock.progress, held_progress):
		_fail("Holding, reversing or returning to the starting angle lifted the weight.")
		return
	for i in range(1, 75):
		_move_mouse(hall, axis + ray.rotated(i * 0.14))
		await process_frame
	hall._unhandled_input(_mouse_button(grip, false))
	await create_timer(1.2).timeout
	if not hall._clock_is_wound() or not hall.focus.completed or clock.phase != &"detail" or not state.flags.get("line_D05", false) or state.notes.size() != 1:
		_fail("Turning the crank did not finish in detail and play D05 once.")
		return
	if not is_equal_approx(clock.works.weight_top(), clock.works.MARK) or not hall.clock_motion.wound:
		_fail("The running clock did not reach its steady tick and pendulum state.")
		return
	if not await _capture("04-clock-running"):
		return
	# The optional look starts by deliberate input and can be interrupted.
	await _tap(KEY_E)
	await create_timer(0.5).timeout
	if not await _capture("05-watching-pendulum"):
		return
	hall._unhandled_input(_key(KEY_ESCAPE))
	await create_timer(FOCUS_OUT).timeout
	if state.flags.get("hall_notice_pendulum", false):
		_fail("Leaving halfway through observation recorded an unseen result.")
		return
	await _tap(KEY_E)
	await create_timer(FOCUS_IN).timeout
	await _approach_clock(hall)
	await _tap(KEY_E)
	await create_timer(1.9).timeout
	if not await _capture("06-watching-escapement"):
		return
	await create_timer(2.6).timeout
	if not state.flags.get("hall_notice_pendulum", false):
		_fail("Watching the pendulum and escapement did not record the optional notice.")
		return
	await create_timer(4.0).timeout
	if not state.flags.get("line_O02", false) or hall.mode != &"focus" or state.notes.size() != 1:
		_fail("O02 was missing, blocked exploration, or counted as a patrol task.")
		return
	hall.ui.caption_panel.visible = false
	clock = hall.focus.clock_view
	hall._unhandled_input(_mouse_button(clock.world.get_global_transform() * Vector2(280, 800), true))
	await create_timer(5.3).timeout
	if hall.ui.caption_panel.visible or state.notes.size() != 1:
		_fail("Rewatching the pendulum replayed O02 or added patrol credit.")
		return
	hall._unhandled_input(_key(KEY_ESCAPE))
	await create_timer(FOCUS_OUT).timeout
	hall.queue_free()
	await process_frame
	state.flags["dawn_reached"] = true
	hall = await _new_hall()
	hall.kath.position.x = 967
	await _tap(KEY_E)
	await create_timer(FOCUS_IN).timeout
	if not hall.focus.completed or hall.clock_winding_progress != 1 or hall.focus.clock_view.phase != &"overview":
		_fail("A completed clock reopened as an unfinished weight.")
		return
	if hall.clock_motion.works.weight_top() <= hall.clock_motion.works.MARK or not hall.focus.clock_view.completed:
		_fail("Morning must use some of the lift without reopening the patrol task.")
		return
	hall.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(state.save_path_override))
	state.persistence_enabled = false
	_pass("two distances, no opening hold, checklist gate, keyboard/pointer, partial save/load, hand tracking, running escapement, optional interruption")


# Start facing away on both sides. The reach and camera must follow the
# actual case, even when the player starts directly in front of it.
func _check_clock_approach(hall: Node2D) -> bool:
	var target: Vector2 = hall.get_node("OldClock/ClockMotion").global_position
	for offset: float in [-125.0, 128.0, 0.0]:
		var start_x := target.x + offset
		hall.kath.position.x = start_x
		hall.kath.animated_sprite.flip_h = offset < 0
		if offset > 0:
			hall._process(0.0)
			var icon: Vector2 = hall.interaction_icon.position
			hall._unhandled_input(_mouse_button(icon, true))
			hall._unhandled_input(_mouse_button(icon, false))
		else:
			await _tap(KEY_E)
		await create_timer(0.22).timeout
		var dx: float = target.x - hall.kath.position.x
		if not hall.kath.reaching or hall.kath.animated_sprite.flip_h != (dx < 0) or absf(dx) < 80:
			_fail("Kath reached away from or through the clock from x=%s." % start_x)
			return false
		if offset * dx > 0:
			_fail("Kath crossed the clock to reach from the other side.")
			return false
		await create_timer(0.31).timeout
		if absf(hall.camera.position.x - target.x) > 1.0:
			_fail("The push-in missed the clock.")
			return false
		await _tap(KEY_ESCAPE)
		await create_timer(FOCUS_OUT).timeout
		if hall.kath.reaching or absf(hall.kath.position.x - start_x) > 0.5:
			_fail("Kath did not release the clock and return to her starting spot.")
			return false
	return true


func _move_mouse(hall: Node, point: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	event.position = point
	hall._unhandled_input(event)


# Sample both turns in clock coordinates. Check the actual sprite silhouette
# at the grip, and allow for the full bob swing at every height of the weight.
func _check_clearance(clock: Control) -> bool:
	var works: Node2D = clock.works
	var original: float = clock.progress
	var phase: float = clock.timebase.phase
	var art: Image = clock.figure.texture.get_image()
	var bob := _outline(works.pendulum)
	var figure := _outline(clock.figure)
	clock.held = true
	for i in 129:
		clock.progress = i / 128.0
		clock.timebase.phase = phase + i * PI / 12.0
		clock._process(0.5)
		var contact: Vector2 = clock.world.to_global(works.grip() + Vector2(27, 0))
		var texel: Vector2 = clock.figure.to_local(contact) - clock.figure.offset + clock.figure.region_rect.position
		if art.get_pixelv(Vector2i(texel)).a < 0.9 or not is_equal_approx(absf(clock.figure.scale.x), clock.figure.scale.y):
			_fail("Hand missed the wooden grip or changed proportions at sample %d." % i)
			return false
		for point in works.pendulum.transform * bob:
			if point.x <= works.WEIGHT_X + 19 or point.x >= 343:
				_fail("The pendulum entered the weight lane or the right rail.")
				return false
		for point in (clock.world.transform.affine_inverse() * clock.figure.transform) * figure:
			if works.LID.has_point(point):
				_fail("Kath covered the exposed movement.")
				return false
		if works.weight_top() - 15 <= works.LID.end.y:
			_fail("The cable eye entered the movement.")
			return false
	clock.held = false
	clock.progress = original
	clock.timebase.phase = phase
	clock._process(0.5)
	return true


# Keep both edges of each painted row. Ignore the transparent margins and glow.
func _outline(sprite: Sprite2D) -> PackedVector2Array:
	var image := sprite.texture.get_image()
	var bounds := Rect2i(sprite.region_rect) if sprite.region_enabled else Rect2i(Vector2i.ZERO, image.get_size())
	var points := PackedVector2Array()
	for y in range(bounds.position.y, bounds.end.y):
		var left := bounds.end.x
		var right := -1
		for x in range(bounds.position.x, bounds.end.x):
			if image.get_pixel(x, y).a >= 0.5:
				left = mini(left, x)
				right = maxi(right, x + 1)
		if right > left:
			points.append(Vector2(Vector2i(left, y) - bounds.position) + sprite.offset)
			points.append(Vector2(Vector2i(right, y) - bounds.position) + sprite.offset)
	return points
