extends "res://tests/support/story_test.gd"
## Phase one keeps the rack readable without making it a fourth task.

const Rack := preload("res://scripts/hall_key_rack.gd")
const HOOKS_FLAG := "hall_duty_key_hooks"


func _run() -> void:
	_reset_story()
	state.flags["hall_intro_seen"] = true
	state.flags["line_D01"] = true
	state.save_path_override = "user://hall-keys-%d.json" % OS.get_process_id()
	state.persistence_enabled = true
	var hall := await _new_hall()
	hall.kath.position.x = 1370.0
	await _tap(KEY_E)
	await create_timer(FOCUS_IN).timeout
	var keys: Control = hall.focus.keys_view
	if not keys.completed or keys.arrangement != Rack.SORTED or not state.has_note(&"old-plaque") or hall.rounds_tag.count != 0:
		_fail("The optional rack should show the name and award no check.")
		return
	var stage: Rect2 = keys.world.get_global_transform() * Rect2(keys.world.offset, keys.world.region_rect.size)
	if not stage.encloses(Rect2(Vector2.ZERO, keys.size)) or not keys.kath_figure.is_visible_in_tree() or keys.kath_figure.gripping:
		_fail("The rack close shot did not fill the viewport or Kath did not settle alongside it.")
		return
	var portrait_scale: Vector2 = keys.kath_figure.scale.abs()
	if not portrait_scale.is_equal_approx(Vector2.ONE * (2.55 * 1.15)):
		_fail("Kath's portrait lost its uniform enlargement.")
		return
	var hooks: Array = keys.world.hook_points
	if not is_equal_approx(hooks[1].x - hooks[0].x, hooks[2].x - hooks[1].x) \
			or not is_equal_approx((hooks[2].x + hooks[0].x) * 0.5, 441.0) \
			or not is_equal_approx(keys.world.scale.x, keys.world.scale.y):
		_fail("The rack was stretched or the three hooks did not fill the board evenly.")
		return
	var title_labels: Array = keys.world.get_children().filter(func(child: Node) -> bool: return child is Label and child.text == Rack.TITLE)
	if title_labels.size() != 2:
		_fail("The archive plate lost its engraved lettering.")
		return
	for title_label: Label in title_labels:
		var point_size := title_label.get_theme_font_size("font_size")
		var text_size := Rack.KIRI_FONT.get_string_size(Rack.TITLE, HORIZONTAL_ALIGNMENT_LEFT, -1, point_size)
		if text_size.x > Rack.TITLE_AREA.size.x - 10.0:
			_fail("The archive name overran the engraved plate.")
			return
	var visual_slots: Array = [keys.world.tray_points[2], keys.world.tray_points[0], keys.world.tray_points[1]]
	if not is_equal_approx(visual_slots[1].x - visual_slots[0].x, visual_slots[2].x - visual_slots[1].x):
		_fail("The three tray keys were not evenly spaced.")
		return
	for plate: Node2D in keys.world.hook_plates:
		var labels := plate.get_children().filter(func(child: Node) -> bool: return child is Label)
		if labels.size() != 1 or labels[0].get_theme_font("font") != Rack.KIRI_FONT:
			_fail("A rack label retained route text or did not use KiriFont.")
			return
	await create_timer(0.5).timeout
	if not state.flags.get("line_O04", false) or not await _capture("01-optional-rack"):
		_fail("The old name was not introduced.")
		return
	var name_caption: Rect2 = hall.ui.caption_panel.get_global_rect()
	await _tap(KEY_E)
	await create_timer(2.0).timeout
	if not state.flags.get("hall_notice_key_wear", false) or state.has_note(&"duty-keys") or state.hall_checks_complete():
		_fail("Wear should remain optional without a sorting reward.")
		return
	await _tap(KEY_ESCAPE)
	await create_timer(FOCUS_OUT).timeout
	await _tap(KEY_J)
	await create_timer(FOCUS_IN).timeout
	await _tap(KEY_RIGHT)
	if hall.round_book.records.entry.get("id") != &"old-plaque" or name_caption.size.x <= 0:
		_fail("The name did not survive in the pocket book.")
		return
	await _tap(KEY_ESCAPE)
	await create_timer(FOCUS_OUT).timeout

	# Round-trip genuine v2-shaped data, including no explicit discovery bit.
	for sample in [
		[{}, ["duty-keys"], [false,false,false]],
		[{"hall_door_latched":true}, [], [true,false,false]],
		[{"hall_window_fixed":true,"hall_clock_winding_progress":0.45}, [], [false,true,false]],
		[{}, ["archive-door"], [true,true,false]],
		[{}, ["clock-housing","duty-keys"], [false,false,true]],
		[{}, ["archive-door","clock-housing"], [true,true,true]],
		[{"hall_round_filed":true}, ["duty-keys"], [true,true,true]],
		[{"machine_baseline_recorded":true}, [], [true,true,true]],
	]:
		state.notes.clear()
		state.flags.clear()
		state.flags.merge(sample[0])
		state.flags["hall_intro_seen"] = true
		state.flags[HOOKS_FLAG] = "1,-1,0"
		for id in sample[1]:
			state.add_note_once(StringName(id), id, "Earlier observation")
		if not state.save_checkpoint(hall.scene_file_path) or not state.resume_checkpoint():
			_fail("Legacy checkpoint could not be read.")
			return
		await scene_changed
		hall = current_scene
		await process_frame
		var checks: Array = sample[2]
		if not state.hall_checklist_discovered() or state.hall_task_checks() != checks or state.hall_checks_complete() != (not checks.has(false)):
			_fail("Incorrect migration for " + str(sample))
			return
		if hall.door_bolt_world.secured != checks[0] or hall.window_catch_world.secured != checks[1] or hall.clock_motion.wound != checks[2] or hall.finish_line_pending or hall.downstairs_pending:
			_fail("Restored hardware or closing dialogue disagrees with the old save.")
			return
		if state.flags[HOOKS_FLAG] != "1,-1,0" or state.has_note(&"duty-keys") != sample[1].has("duty-keys"):
			_fail("A historical key record was changed.")
			return
		if sample[0].has("hall_clock_winding_progress") and not is_equal_approx(hall.clock_winding_progress, 0.45):
			_fail("Partial winding progress was lost.")
			return
		await _tap(KEY_J)
		if hall.round_book.tasks != checks:
			_fail("The restored checklist disagrees with the room.")
			return
		await _tap(KEY_ESCAPE)
		await create_timer(FOCUS_OUT).timeout
	state.persistence_enabled = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(state.save_path_override))
	hall.queue_free()
	await process_frame
	_pass("optional rack, name and wear, eight legacy checkpoint round trips")
