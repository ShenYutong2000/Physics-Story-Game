extends "res://tests/support/story_test.gd"
## Optional hall discoveries: cancel, visible action, repeat, persistence, no patrol credit.

const HALL: PackedScene = preload("res://scenes/library_hall.tscn")


func _run() -> void:
	state.persistence_enabled = false
	state.notes.clear()
	state.flags.clear()
	var hall: Node2D = await _new_hall()
	hall.kath.position.x = 800.0
	if not await _capture("optional-hall-before"):
		return
	hall.kath.position.x = 967.0
	hall._process(0.0)
	var icon_at: Vector2 = hall.interaction_icon.position
	hall.kath.position.x = 1054.0
	hall._process(0.0)
	if not hall.interaction_icon.visible or not hall.interaction_icon.position.is_equal_approx(icon_at):
		_fail("The clock showed a separate entrance for the inner cover.")
		return
	if not await _capture("s01-01-single-clock-icon"):
		return
	hall._unhandled_input(_mouse_button(icon_at, true))
	await create_timer(FOCUS_IN).timeout
	if hall.focus_part != 0 or hall.focus_subject != &"clock" or hall.interaction_icon.visible:
		_fail("The clock icon did not open the shared overview.")
		return
	hall._unhandled_input(_mouse_button(hall.focus.primary_prompt.get_global_rect().get_center(), true))
	hall._unhandled_input(_mouse_button(Vector2.ZERO, false))
	await create_timer(FOCUS_IN).timeout
	if not hall.focus.primary_prompt.text.contains("hold") or hall.focus.alternate_prompt.visible:
		_fail("The open clock should offer only winding.")
		return
	var clock: Control = hall.focus.clock_view
	var lid: Vector2 = clock.world.to_global(Vector2(97, 500))
	hall._unhandled_input(_mouse_button(lid, true))
	hall._unhandled_input(_mouse_button(lid, false))
	await _tap(KEY_LEFT)
	await create_timer(0.55).timeout
	if clock.phase != &"detail" or hall.focus.completed or not state.notes.is_empty() or state.flags.get("line_O05", false) or hall.clock_winding_progress != 0:
		_fail("The plain cover or left arrow still triggered an interaction.")
		return
	if not await _capture("clock-plain-cover"):
		return
	await _dismiss(hall)
	hall.queue_free()
	await process_frame
	_reset_story()
	state.flags["hall_intro_seen"] = true
	hall = await _new_hall()
	hall.kath.position.x = 800
	await _tap(KEY_UP)
	if hall.shelf_observation.head != null:
		_fail("Up started a shelf glance outside the observation area.")
		return
	hall.kath.position.x = 1115
	Input.action_press("move_right")
	await create_timer(0.2).timeout
	Input.action_release("move_right")
	if hall.shelf_observation.head != null or state.has_note(&"catalogue-card"):
		_fail("Passing the shelves recorded an observation.")
		return
	hall.kath.position.x = 1115
	await create_timer(0.8).timeout
	if hall.shelf_observation.head != null:
		_fail("Stopping started a shelf glance without pressing Up.")
		return
	await _tap(KEY_W)
	await _tap(KEY_E)
	if hall.shelf_observation.head != null or hall.mode != &"roam":
		_fail("The shelf eye did not preserve Up as its keyboard shortcut.")
		return
	if not hall.interaction_icon.visible or hall.interaction_icon.kind != &"observe":
		_fail("A stopped player in the shelf zone did not see an eye icon.")
		return
	await _tap(KEY_UP)
	if hall.shelf_observation.head == null or state.has_note(&"catalogue-card"):
		_fail("A tap of Up did not start the glance without immediately recording it.")
		return
	hall._unhandled_input(_key(KEY_J))
	await process_frame
	if hall.shelf_observation.head != null or state.has_note(&"catalogue-card"):
		_fail("Opening the notebook failed to interrupt the glance.")
		return
	hall._unhandled_input(_key(KEY_ESCAPE))
	await create_timer(FOCUS_OUT + 0.5).timeout
	if hall.shelf_observation.head != null:
		_fail("Closing the notebook automatically restarted the interrupted glance.")
		return
	state.save_path_override = "user://shelf-test-%d.json" % OS.get_process_id()
	state.persistence_enabled = true
	await _tap(KEY_UP)
	await create_timer(0.7).timeout
	var first_head: Node2D = hall.shelf_observation.head
	if first_head == null:
		_fail("A second tap after closing the notebook did not start the glance.")
		return
	hall.shelf_observation.set_process(false)
	if not await _capture("shelf-looking"):
		return
	hall._unhandled_input(_key(KEY_UP))
	var repeat_event := _key(KEY_UP)
	repeat_event.echo = true
	hall._unhandled_input(repeat_event)
	if hall.shelf_observation.head != first_head:
		_fail("Pressing or holding Up restarted the active glance.")
		return
	hall.shelf_observation.set_process(true)
	await create_timer(0.85).timeout
	if not state.has_note(&"catalogue-card") or not state.flags.get("line_O06", false) or state.hall_checks_complete():
		_fail("Retrying the glance failed or changed patrol progress.")
		return
	if not await _capture("shelf-discovered"):
		return
	_reset_story()
	if not state.resume_checkpoint():
		_fail("Completing the glance did not save a checkpoint.")
		return
	await process_frame
	hall = current_scene
	hall.kath.position.x = 1115
	await _tap(KEY_UP)
	if hall.shelf_observation.head != null or state.notes.size() != 1 or state.notes[0].title != "An unlabelled shelf" or hall.ui.caption_text.text == "What used to go here?":
		_fail("Reloading the completed glance lost its note or replayed the discovery.")
		return
	state.persistence_enabled = false
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(state.save_path_override + suffix))
	hall.queue_free()
	await process_frame
	_reset_story()
	state.flags["hall_catalogue_flipped"] = true
	state.add_note_once(&"catalogue-card", "Old card", "Old headings")
	hall = await _new_hall()
	hall.kath.position.x = 1115
	await _tap(KEY_UP)
	if state.notes.size() != 1 or state.notes[0].title != "An unlabelled shelf" or hall.ui.caption_text.text == "What used to go here?" or hall.shelf_observation.head != null:
		_fail("Legacy card migration duplicated or replayed the discovery.")
		return
	print("HALL_OPTIONAL_SMOKE_OK: cancel, visible actions, repeat, revisit, patrol isolation, two resolutions")
	quit(0)


func _dismiss(hall: Node2D) -> void:
	await _tap(KEY_ESCAPE)
	await create_timer(FOCUS_OUT).timeout
	if hall.mode == &"dialogue":
		hall._close_dialogue(false)
