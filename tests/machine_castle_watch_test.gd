extends "res://tests/support/story_test.gd"

const MACHINE := preload("res://scenes/machine_room.tscn")


# Sample against the painted rail, independently of the renderer's fitted curve.
func _fits_window() -> bool:
	const Rail := preload("res://scripts/castle_bridge_span.gd")
	if not (Rail.pose(0) * Rail.WING_START).is_equal_approx(Rail.FIXED_END):
		return false
	if (Rail.pose(deg_to_rad(12)) * Rail.WING_START).y > Rail.FIXED_END.y - 30:
		return false
	# The bridge must reach the lit left doorway at floor level.
	var threshold := (Rail.ART_OFFSET + Vector2(144, 792)) * Rail.WING_SCALE
	if threshold.distance_to(Rail.WING_END) > 3.0:
		return false
	var poses := range(13)
	poses.append(180) # The same carriage is visible on the later road revisit.
	for degree in poses:
		var angle := deg_to_rad(degree)
		var pose := Rail.pose(angle)
		for side in [-1, 1]:
			if Rail.contact(angle, side).y - 9.0 <= Rail.WING_START.y:
				return false
			for pin: Vector2 in [Rail.contact(angle, side), Rail.lower_contact(angle, side)]:
				var point := pose * pin - Vector2(1448, 200)
				var radius := Vector2((point.x - 0.14 * point.y) / 172, point.y / 157).length()
				if absf(radius - 1.0) > 0.04:
					return false
			# The lower braces must actually terminate on the painted lugs.
			var lug_pixel := Vector2(275 if side < 0 else 1309, 947)
			var socket := (Rail.ART_OFFSET + lug_pixel) * Rail.WING_SCALE
			if socket.distance_to(Vector2(side * Rail.LUG_X, Rail.LUG_Y)) > 1.0:
				return false
		# Check both eaves, the chimney and the beam ends against the painted rail.
		for pixel in [Vector2(23, 560), Vector2(1560, 560), Vector2(824, 24), Vector2(1348, 306), Vector2(19, 810), Vector2(1567, 810)]:
			var local: Vector2 = (Rail.ART_OFFSET + pixel) * Rail.WING_SCALE
			var v := pose * local - Vector2(1448, 200)
			if Vector2((v.x - 0.14 * v.y) / 172, v.y / 157).length() >= 1.0:
				return false
	return true


func _run() -> void:
	if not _fits_window():
		_fail("Wing, rail contacts or bridge ends left the painted track during the watch.")
		return
	_reset_story()
	state.save_path_override = "user://castle-watch-test-%d.json" % OS.get_process_id()
	state.persistence_enabled = true
	state.flags.merge({
		"dawn_reached": true,
		"machine_baseline_recorded": true,
		"machine_baseline_pos": 0.64,
		"machine_intro_seen": true,
		"machine_incident_active": true,
		"incident_valve_two_open": true,
		"incident_valve_four_open": true,
		"incident_drive_stopped": true,
	})
	var room := await _open_scene(MACHINE)
	room._set_walkway(true)
	room.kath.position.x = room.get_node("WatchWindow").approach_x
	await _tap(KEY_E)
	await create_timer(0.52).timeout
	if room.mode != &"window" or room.observation.watching_tilt or state.castle_pose != &"upright":
		_fail("Optional sightseeing triggered the tilt before the bridge warning.")
		return
	await _tap(KEY_ESCAPE)
	await create_timer(0.42).timeout
	state.flags["incident_bridge_warning_sent"] = true
	room._process(0.0)
	if not room.roam_icon.visible or room.roam_icon.kind != &"observe" or room.roam_icon.key_hint.is_visible_in_tree() or room.ui.prompt.visible:
		_fail("The S05 window did not show its observation icon without text.")
		return
	if not await _capture("s05-window-proximity"):
		return
	await _tap(KEY_E)
	await create_timer(0.51).timeout
	if room.mode != &"window" or not room.observation.watching_tilt:
		_fail("The window did not start the active watch.")
		return
	room.observation.window_motion.pause()
	if not await _capture("01-fixed-tower"):
		return
	room.observation.window_motion.play()
	await create_timer(0.8).timeout
	await _tap(KEY_ESCAPE)
	await create_timer(0.45).timeout
	if room.mode != &"roam" or state.castle_pose != &"upright" or state.flags.get("line_D32", false):
		_fail("Esc during the movement committed a partial observation.")
		return
	room._unhandled_input(_mouse_button(room.get_canvas_transform() * Vector2(1515, 320), true))
	await create_timer(4.05).timeout
	if not (state.flags.get("incident_tilt_observed", false) and is_equal_approx(room.observation.wing_angle, deg_to_rad(12.0))
		and not state.flags.get("incident_complete", false) and not state.has_note(&"castle-alarm")):
		_fail("Watching must save only the final castle pose, ahead of confirming the notes.")
		return
	if not room.ui.caption_panel.visible \
		or room.ui.caption_panel.get_global_rect().intersects(room.observation.WINDOW_NOTES):
		_fail("The castle reaction caption did not leave the notebook prompt clear.")
		return
	if not await _capture("02-wing-at-twelve"):
		return
	if not state.resume_checkpoint():
		_fail("The completed observation was not saved.")
		return
	await scene_changed
	room = current_scene
	room._set_walkway(true)
	room.kath.position.x = room.get_node("WatchWindow").approach_x
	await _tap(KEY_E)
	await create_timer(0.48).timeout
	if room.observation.watching_tilt or not is_equal_approx(room.observation.wing_angle, deg_to_rad(12.0)):
		_fail("Reloading an observed wing replayed or reset the movement.")
		return
	await _tap(KEY_E)
	await create_timer(0.48).timeout
	if room.mode != &"incident-record" or not room.observation.incident_page.has_evening_reading or room.observation.incident_page.saw_over_red:
		_fail("The notebook claimed a reading Kath skipped.")
		return
	if not await _capture("03-incident-notebook"):
		return
	await _tap(KEY_ESCAPE)
	await create_timer(0.45).timeout
	if state.flags.get("incident_complete", false) or state.has_note(&"castle-alarm"):
		_fail("Esc saved the incident notebook without confirmation.")
		return
	state.flags["incident_over_red_seen"] = true
	await _tap(KEY_E)
	await create_timer(0.48).timeout
	await _tap(KEY_E)
	await create_timer(0.48).timeout
	if not room.observation.incident_page.saw_over_red:
		_fail("The notebook missed a reading Kath made before isolation.")
		return
	if not await _capture("05-incident-over-red"):
		return
	await _tap(KEY_ESCAPE)
	await create_timer(0.45).timeout
	state.flags.erase("incident_over_red_seen")
	await _tap(KEY_E)
	await create_timer(0.48).timeout
	await _tap(KEY_E)
	await create_timer(0.48).timeout
	room._unhandled_input(_mouse_button(room.observation.SAVE_RECORD.get_center(), true))
	var note_count: int = state.notes.size()
	await _tap(KEY_ENTER)
	if not state.flags.get("incident_complete", false) or not state.has_note(&"castle-alarm") or not room.observation.incident_page.saved or state.notes.size() != note_count:
		_fail("Confirming the page did not save the established incident output.")
		return
	if not state.notes.back()["body"].contains("No reading taken before isolation"):
		_fail("The saved incident note claimed a reading Kath skipped.")
		return
	if not await _capture("04-incident-saved"):
		return
	if not state.resume_checkpoint():
		_fail("The confirmed notebook could not be loaded.")
		return
	await scene_changed
	room = current_scene
	await _tap(KEY_J)
	if room.mode != &"journal" or not state.flags.get("incident_complete", false) or not state.has_note(&"castle-alarm"):
		_fail("An already-saved incident reopened an editable page or lost its record.")
		return
	state.persistence_enabled = false
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(state.save_path_override + suffix)
	_pass("Window cancellation, stable tilt after reload, truthful and explicit notebook confirmation")
