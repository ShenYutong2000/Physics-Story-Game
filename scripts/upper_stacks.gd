extends StoryRoom
## Exploration, leak response, and the rolling ladder in the Upper Stacks.

const Type := preload("res://scripts/prologue_typography.gd")
const HALL_SCENE := "res://scenes/library_hall.tscn"
const ROOM_SCENE := "res://scenes/kath_room.tscn"
const AMBIENCE: AudioStream = preload("res://prologue-asset-pack-v1/audio/amb-library.wav")
const DRIP_SOUND: AudioStream = preload("res://prologue-asset-pack-v1/audio/water-drop.wav")
const BUCKET_SOUND: AudioStream = preload("res://prologue-asset-pack-v1/audio/drop-into-bucket.wav")
const BOOKS_TEXTURE := preload("res://prologue-asset-pack-v1/foregrounds/03-upper-stacks-front.png")
const CASE_SOUND: AudioStream = preload("res://prologue-asset-pack-v1/audio/case-open.wav")
const LADDER_SOUND: AudioStream = preload("res://prologue-asset-pack-v1/audio/ladder-step.wav")
const PAGE_SOUND: AudioStream = preload("res://prologue-asset-pack-v1/audio/page-turn.wav")
const BOOK_IMPACT: AudioStream = preload("res://prologue-asset-pack-v1/audio/step-wood.wav")
const LEAK_NOTE := "Rain slips through a copper seam. The drop made a flat ring on the boards. Over the bucket, it struck the water with a hollow plink."
const NEWTON_NOTE := "A torn page reads F = ma. The measurements are crossed out and repeated. Beneath them is a faint, incomplete sketch of a hanging basket. At the bottom: ‘Next time at the castle, try again.’ The handwriting is Kath's."

const FLOOR_Y := 708.0
const LADDER_START_X := 1198.0
const LADDER_MIN_X := 800.0
const LADDER_MAX_X := 1430.0
const LADDER_REACH := 162.0
const LADDER_TOP_Y := 294.0
const DampShelf := preload("res://scripts/stacks_damp_shelf.gd")
const CASE_X := DampShelf.DOCK_X
const SHELF_FRAME := Vector2(996, 418)
const SHELF_RUNG_Y := 526.0
const SHELF_REACH_Y := 562.0
const LEAK_X := 1410.0
const DROP_REACH := 245.0
const DROP_HIT := Rect2(LEAK_X - 65, 86, 130, 469)
const BUCKET_START_X := 430.0
const BUCKET_MIN_X := BUCKET_START_X
const BUCKET_MAX_X := 1530.0
const BUCKET_REACH := 116.0
const PUSH_OFFSET := 78.0
const WET_BOOKS_X := 1584.0
const RETURN_X := 500.0
const ROOM_DOOR_X := 100.0
const DESK_X := 285.0
const Sketchbook := preload("res://scripts/stacks_sketchbook.gd")
const BucketPose := preload("res://scripts/stacks_bucket_pose.gd")
const LadderPose := preload("res://scripts/stacks_ladder_pose.gd")
const SHELF_REACH := preload("res://prologue-asset-pack-v1/characters/kath-shelf-reach.png")
var sketchbook: CanvasLayer
var bucket_pose := BucketPose.new()
var ladder_pose := LadderPose.new()
var damp_shelf := DampShelf.new()
var shelf_reach := Sprite2D.new()
var previous_ladder_x := 0.0
var original_ladder_x := 0.0
var ladder_offset := 0.0
var ladder_pointer_offset := 0.0
var ladder_dragging := false
var climb_click_y := -1.0
var shelf_motion: Tween
var shelf_framed := false
var shelf_discovery_time := 0.0
var watch_icon: Sprite2D
var watch_prompt: Label
var previous_bucket_x := 0.0
var pending_story_lines: Array[String] = []
var return_to_sketch := false
var sketch_at_leak := false


@onready var ladder: Sprite2D = $RollingLadder
@onready var case_sprite: AnimatedSprite2D = $WoodenCase/AnimatedSprite2D
@onready var bucket: Sprite2D = $Bucket
@onready var leak := $Leak
@onready var observation := $HallUI/DropObservation
@onready var camera := $Camera2D
@onready var first_drop := $FirstDrop
@onready var far: Sprite2D = $Far
@onready var rain_streaks: Node2D = $RainStreaks

var drip_player: AudioStreamPlayer
var placed_x := BUCKET_START_X
var push_offset := PUSH_OFFSET
var drag_offset := 0.0
var mouse_dragging := false
var pending_leak_line := ""
var inspection_camera_time := 0.0
var wet_edge := 0.4
var has_climbed_above_floor := false
var leak_inspected := false
var case_open := false


func _ready() -> void:
	kath.add_child(bucket_pose)
	bucket_pose.hide()
	kath.add_child(ladder_pose)
	ladder_pose.attach_wheels(ladder)
	kath.add_child(shelf_reach)
	shelf_reach.texture = SHELF_REACH
	shelf_reach.region_enabled = true
	shelf_reach.centered = false
	shelf_reach.scale = Vector2(0.31, 0.34)
	shelf_reach.hide()
	damp_shelf.z_index = -6
	add_child(damp_shelf)
	watch_icon = _new_proximity_icon()
	watch_prompt = Label.new()
	watch_prompt.text = "↑ Watch the drip"
	watch_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Type.control(watch_prompt)
	proximity_layer.add_child(watch_prompt)
	watch_prompt.hide()
	sketchbook = Sketchbook.new()
	add_child(sketchbook)
	sketchbook.closed.connect(_close_sketch)
	sketchbook.completed.connect(func() -> void:
		pending_story_lines.append("D19")
	)
	sketchbook.watch_requested.connect(func(index: int) -> void:
		return_to_sketch = true
		kath.stop_reaching()
		kath.holding_notebook = false
		observation.begin(false)
		observation._frame(index)
	)
	# Already-open boxes and collected pages must remain accessible in old saves.
	if _flag("stacks_case_open") or _flag("stacks_page_collected"):
		state.flags["stacks_sketches_done"] = true
	var spawn_tag: StringName = state.take_spawn_tag()
	var spawn_x := RETURN_X
	if spawn_tag == &"from-upper-stacks":
		spawn_x = 1530.0
	elif spawn_tag == &"from-kath-room":
		spawn_x = ROOM_DOOR_X
	kath.position = Vector2(spawn_x, FLOOR_Y)
	_apply_archive_weather(far, rain_streaks, false)
	ladder.position = Vector2(clampf(float(state.flags.get("stacks_ladder_x", LADDER_START_X)), LADDER_MIN_X, LADDER_MAX_X), FLOOR_Y)
	previous_ladder_x = ladder.position.x
	case_open = _flag("stacks_case_open") or _flag("stacks_page_collected")
	case_sprite.frame = 2 if _flag("stacks_page_collected") else (1 if case_open else 0)
	case_sprite.visible = _case_revealed()
	damp_shelf.progress = 1.0 if case_sprite.visible else 0.0
	if _flag("stacks_sketches_done") and not _flag("line_D19") and not _case_revealed():
		pending_story_lines.append("D19")
	placed_x = clampf(float(state.flags.get("stacks_bucket_x", LEAK_X if _flag("stacks_bucket_moved") else BUCKET_START_X)), BUCKET_MIN_X, BUCKET_MAX_X)
	bucket.position = Vector2(placed_x, FLOOR_Y - 48.0)
	# Reload the actual shoreline instead of enlarging a contained leak.
	wet_edge = clampf(float(state.flags.get("stacks_wet_edge", 0.4)), 0.4, 1.0)
	if _flag("stacks_catch_line_pending") and _flag("stacks_bucket_moved"):
		pending_leak_line = "D12_CAUGHT"
	leak.landed.connect(_on_drop_landed)
	leak_inspected = _flag("stacks_leak_inspected")
	_add_audio("UpperStacksAmbience", AMBIENCE, -16.0, true)
	drip_player = _add_audio("DripAudio", DRIP_SOUND, -11.0, false, false)
	if not _flag("stacks_intro_seen") and not _flag("stacks_bucket_moved") and (spawn_tag == &"from-hall" or _flag("stacks_intro_pending")):
		state.flags["stacks_intro_pending"] = true
		first_drop.arm()
		state.save_checkpoint(scene_file_path)


func _flag(key: String) -> bool:
	return bool(state.flags.get(key, false))


func _ladder_at_case() -> bool:
	return absf(ladder.position.x - CASE_X) <= DampShelf.ALIGN


func _ladder_can_climb() -> bool:
	return bool(state.flags.get("stacks_ladder_locked", true)) \
		and (_flag("stacks_ladder_ready_to_climb") or _ladder_at_case())


func _case_revealed() -> bool:
	return _flag("stacks_case_revealed") or case_open


func _case_available() -> bool:
	return Sketchbook.all_done(state.flags) and not _flag("stacks_page_collected")


func _ladder_hit(point: Vector2) -> bool:
	return Rect2(ladder.position + Vector2(-112, -585), Vector2(224, 594)).has_point(point)


func _at_seam_access() -> bool:
	return kath.locomotion_mode == &"climb" and _flag("stacks_ladder_locked") \
		and absf(ladder.position.x - LEAK_X) <= 46.0 and kath.position.y <= LADDER_TOP_Y + 30.0


func _watch_x() -> float:
	# Leave a stance beside the drip even when the bucket and ladder share its x.
	var best := LEAK_X
	var clearance := -1.0
	for x: float in [LEAK_X, LEAK_X + 68.0, LEAK_X + 112.0]:
		var gap := minf(absf(x - placed_x), absf(x - ladder.position.x))
		if gap >= 60.0:
			return x
		if gap > clearance:
			best = x
			clearance = gap
	return best


func _shelf_in_reach() -> bool:
	return _case_revealed() and _case_available() and mode == &"roam" and kath.locomotion_mode == &"climb" \
		and bool(state.flags.get("stacks_ladder_locked", true)) and _ladder_at_case() \
		and kath.position.y <= SHELF_REACH_Y


func _process(delta: float) -> void:
	if return_to_sketch and mode == &"roam":
		return_to_sketch = false
		_open_sketch(-1, sketch_at_leak)
	if not pending_story_lines.is_empty() and not ui.caption_panel.visible and mode in [&"roam", &"sketch", &"paper"] \
			and (mode != &"sketch" or sketchbook.replay < 0.0 or sketchbook.replay >= 1.8):
		var line: String = pending_story_lines.pop_front()
		if _say(line):
			state.save_checkpoint(scene_file_path)
	if mode == &"case_discovery":
		_advance_case_discovery(delta)
	elif mode == &"roam" and _flag("stacks_bucket_moved") and _case_available() and not _case_revealed() \
			and _flag("line_D19") and not ui.caption_panel.visible:
		_begin_case_discovery()
	if mode == &"bucket":
		kath.animated_sprite.flip_h = push_offset < 0
		bucket.position.x = clampf(kath.position.x + push_offset, BUCKET_MIN_X, BUCKET_MAX_X)
	elif mode == &"ladder_move":
		ladder.position.x = clampf(kath.position.x + ladder_offset, LADDER_MIN_X, LADDER_MAX_X)
	bucket_pose.advance(delta, bucket.position.x - previous_bucket_x, push_offset)
	previous_bucket_x = bucket.position.x
	var ladder_travel := ladder.position.x - previous_ladder_x
	ladder_pose.advance(delta, ladder_travel if mode == &"ladder_move" else 0.0, _ladder_rail_x())
	previous_ladder_x = ladder.position.x
	damp_shelf.update_dock(_ladder_at_case(), _case_available() and _case_revealed())
	if kath.locomotion_mode == &"climb" and mode == &"roam":
		if climb_click_y >= 0.0:
			if Input.is_action_pressed("move_up") or Input.is_action_pressed("move_down"):
				climb_click_y = -1.0
			else:
				kath.position.y = move_toward(kath.position.y, climb_click_y, kath.climb_speed * delta)
				if kath.position.y == climb_click_y:
					climb_click_y = -1.0
		if kath.position.y < FLOOR_Y - 5.0:
			has_climbed_above_floor = true
		if kath.position.y >= FLOOR_Y - 0.1 and (has_climbed_above_floor or Input.is_action_pressed("move_down")):
			kath.stop_climbing()
			has_climbed_above_floor = false
			_play_effect(LADDER_SOUND)
	_update_shelf_camera()
	if mode != &"paused":
		leak.advance(delta)
	if inspection_camera_time > 0.0:
		inspection_camera_time = maxf(0.0, inspection_camera_time - delta)
		if inspection_camera_time == 0.0:
			camera.release()
	if mode in [&"roam", &"observe"] and not pending_leak_line.is_empty() and not ui.caption_panel.visible:
		if pending_leak_line == "D12_CAUGHT":
			state.flags.erase("stacks_catch_line_pending")
		if _say(pending_leak_line):
			state.save_checkpoint(scene_file_path)
		pending_leak_line = ""
	if mode == &"observe":
		observation.advance(delta)
	_update_proximity_icon()
	_update_watch_icon()


func _can_watch_drop() -> bool:
	return (mode == &"bucket" or (mode == &"roam" and kath.locomotion_mode == &"walk")) \
		and not first_drop.pose.visible and absf(kath.position.x - LEAK_X) <= DROP_REACH


func _update_watch_icon() -> void:
	var primary := _proximity_target() if mode == &"roam" else {}
	var can_watch := _can_watch_drop()
	var primary_watch: bool = primary.get("id") == &"drip"
	if can_watch and not primary_watch:
		var drop := get_canvas_transform() * Vector2(LEAK_X, 231)
		watch_icon.present(&"observe", drop + Vector2(-43, 0))
	else:
		watch_icon.hide()
	var eye := roam_icon if primary_watch else watch_icon
	watch_prompt.visible = can_watch and eye.visible
	if not watch_prompt.visible:
		return
	if primary_watch:
		eye.key_hint.hide()
	var text_size := watch_prompt.get_combined_minimum_size()
	var offset: float = ProximityIcon.SIZE * 0.5 + ProximityIcon.KEY_GAP
	var label_x := eye.position.x + offset
	if label_x + text_size.x > get_viewport_rect().end.x - ProximityIcon.KEY_GAP:
		label_x = eye.position.x - offset - text_size.x
	watch_prompt.position = Vector2(label_x, eye.position.y - text_size.y * 0.5)


func _set_mode(value: StringName) -> void:
	super(value)
	if watch_icon != null and mode not in [&"roam", &"bucket"]:
		watch_icon.hide()
		watch_prompt.hide()


func observation_notebook_available() -> bool:
	if _flag("stacks_bucket_moved") or state.has_note(&"leak-observation") or Sketchbook.all_done(state.flags):
		return true
	# A draft in a legacy checkpoint can predate the contained-leak note.
	for index in Sketchbook.OBS.size():
		if state.flags.has("stacks_sketch_%d" % index):
			return true
	return false


func _nearby_record() -> int:
	if mode != &"roam" or not _can_watch_drop() or not observation_notebook_available() or Sketchbook.all_done(state.flags):
		return -1
	var last := int(state.flags.get("stacks_sketch_selected", -1))
	if last >= 0 and last < Sketchbook.OBS.size() and state.flags.has("stacks_sketch_%d" % last):
		return last
	var recent: int = observation._record_cell()
	if recent >= 0:
		return recent
	for index: int in [1, 0, 2, 3]:
		if _flag("stacks_observed_" + Sketchbook.OBS[index]):
			return index
	return -1


func _on_drop_landed(caught: bool) -> void:
	drip_player.stream = BUCKET_SOUND if caught else DRIP_SOUND
	drip_player.pitch_scale = 1.0 if caught else 0.78
	if not caught and wet_edge < 1.0:
		wet_edge = minf(wet_edge + 0.06, 1.0)
		state.flags["stacks_wet_edge"] = wet_edge
		queue_redraw()
	drip_player.volume_db = -7.0 if caught else -13.0
	drip_player.play()
	first_drop.impact(caught)
	if mode == &"bucket":
		return
	if caught and not _flag("stacks_bucket_moved"):
		state.flags["stacks_bucket_moved"] = true
		if state.add_note_once(&"leak-observation", "A leak contained", LEAK_NOTE):
			if not kath.is_walking and mode == &"roam":
				kath.animated_sprite.flip_h = LEAK_X < kath.position.x
			wick.react_to(LEAK_X + 91.0, 488.0)
			state.flags["stacks_catch_line_pending"] = true
		if _flag("stacks_catch_line_pending"):
			pending_leak_line = "D12_CAUGHT"
		state.save_checkpoint(scene_file_path)
	elif not caught and state.flags.has("stacks_bucket_x") and not leak.over_mouth(placed_x) and not _flag("line_D12_MISS"):
		pending_leak_line = "D12_MISS"


## Use the same nearest target for the visible E prompt and its action where
## the pail, rolling ladder and lower shelves share a stretch of floor.
func _nearby_prop(x: float) -> StringName:
	# When the ladder is parked against the bucket, use opposing approach sides.
	var ladder_x := ladder.position.x
	var bucket_x := placed_x
	if absf(ladder_x - bucket_x) < 64.0:
		var middle := (ladder_x + bucket_x) * 0.5
		ladder_x = middle - 32.0
		bucket_x = middle + 32.0
	var nearest: StringName = &""
	var distance := INF
	for item in [[&"ladder", ladder_x, LADDER_REACH], [&"bucket", bucket_x, BUCKET_REACH], [&"shelves", WET_BOOKS_X, 80.0], [&"drip", _watch_x(), 70.0]]:
		var gap := absf(x - float(item[1]))
		if gap <= float(item[2]) and gap < distance:
			nearest = item[0]
			distance = gap
	return nearest


func _proximity_target() -> Dictionary:
	if first_drop.pose.visible or kath.locomotion_mode == &"push":
		return {}
	var x := kath.position.x
	if kath.locomotion_mode == &"climb":
		if _at_seam_access():
			return {"id": &"seam", "kind": &"observe", "anchor": Vector2(LEAK_X, 210)}
		if _shelf_in_reach():
			return {"id": &"case", "kind": &"operate", "anchor": DampShelf.BOX + Vector2(0, -45)}
		return {}
	if x <= 195.0 and _flag("stacks_page_collected"):
		return {"id": &"room", "kind": &"travel", "anchor": Vector2(ROOM_DOOR_X, 255)}
	# The parked bucket shares the stair approach. Keep the nearer target usable.
	var stair_gap := absf(x - RETURN_X)
	var bucket_gap := absf(x - placed_x)
	if stair_gap <= LADDER_REACH and (bucket_gap > BUCKET_REACH or stair_gap <= bucket_gap):
		return {"id": &"return", "kind": &"travel", "anchor": Vector2(RETURN_X, 300)}
	if absf(x - DESK_X) <= 90 and observation_notebook_available():
		return {"id": &"desk", "kind": &"operate", "anchor": Vector2(DESK_X, 470)}
	match _nearby_prop(x):
		&"drip":
			return {"id": &"drip", "kind": &"observe", "anchor": Vector2(LEAK_X, 231)}
		&"bucket":
			return {"id": &"bucket", "kind": &"operate", "anchor": Vector2(placed_x, FLOOR_Y - 115)}
		&"shelves":
			return {"id": &"shelves", "kind": &"observe", "anchor": Vector2(WET_BOOKS_X, 515)}
		&"ladder":
			var kind: StringName = &"travel" if _ladder_can_climb() else &"operate"
			return {"id": &"ladder", "kind": kind, "anchor": Vector2(ladder.position.x, 439)}
	return {}


func _update_shelf_camera() -> void:
	if mode != &"roam":
		return
	var in_reach := _shelf_in_reach()
	if in_reach == shelf_framed:
		return
	shelf_framed = in_reach
	if in_reach:
		inspection_camera_time = 0.0
		camera.focus_on(SHELF_FRAME, 1.24, 0.34)
	else:
		camera.release()


func _room_input(event: InputEvent) -> bool:
	first_drop.take_input(event)
	if mode == &"case_discovery":
		if event.is_action_pressed("ui_cancel"):
			_finish_case_discovery()
		return true
	if mode == &"ladder_move":
		return _ladder_move_input(event)
	if mode == &"shelf_reach":
		if event.is_action_pressed("ui_cancel"):
			_cancel_shelf_motion()
		return true
	var click: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	var watch_clicked: bool = click and watch_icon.hit(event.position)
	if _can_watch_drop() and (event.is_action_pressed("move_up") or watch_clicked):
		if mode == &"bucket":
			_release_bucket(true)
		observation.begin(false)
		_update_watch_icon()
		return true
	if mode == &"roam" and event is InputEventKey and event.pressed and event.physical_keycode == KEY_R:
		var record: int = _nearby_record()
		if record >= 0:
			_open_sketch(record, true)
			return true
	if mode == &"sketch":
		return sketchbook.handle_event(event)
	if mode == &"observe":
		observation.input_event(event)
		return true
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var pointer: Vector2 = get_canvas_transform().affine_inverse() * event.position
		if event.pressed and _shelf_in_reach() and DampShelf.HIT_AREA.has_point(pointer):
			_interact_case()
			return true
		if mode == &"roam" and event.pressed and DROP_HIT.has_point(pointer):
			if _at_seam_access() or _can_watch_drop():
				observation.begin(_at_seam_access())
				return true
		if mode == &"bucket" and mouse_dragging and not event.pressed:
			_drag_bucket(pointer.x)
			_release_bucket(true)
			return true
		if event.pressed and mode == &"roam" and kath.locomotion_mode == &"walk":
			if absf(kath.position.x - placed_x) <= BUCKET_REACH and Rect2(bucket.position + Vector2(-73, -96), Vector2(146, 138)).has_point(pointer):
				_grab_bucket()
				mouse_dragging = true
				drag_offset = placed_x - pointer.x
				return true
			if Rect2(75, 500, 345, 185).has_point(pointer) and absf(kath.position.x - DESK_X) <= 90 and observation_notebook_available():
				_open_sketch()
				return true
		if mode == &"roam" and _ladder_hit(pointer):
			if event.pressed and kath.locomotion_mode == &"climb":
				var rung := pointer.y if pointer.y < FLOOR_Y - 96.0 else FLOOR_Y
				climb_click_y = clampf(rung, kath.climb_top_y, FLOOR_Y)
				return true
			if event.pressed and kath.locomotion_mode == &"walk" and absf(kath.position.x - ladder.position.x) <= LADDER_REACH:
				if _ladder_can_climb() and pointer.y < FLOOR_Y - 96.0:
					_begin_climb()
					climb_click_y = clampf(pointer.y, kath.climb_top_y, FLOOR_Y)
				else:
					_begin_ladder_push()
					ladder_dragging = true
					ladder_pointer_offset = ladder.position.x - pointer.x
				return true
	if mode == &"bucket":
		if mouse_dragging and event is InputEventMouseMotion:
			_drag_bucket((get_canvas_transform().affine_inverse() * event.position).x)
		elif event.is_action_pressed("interact"):
			_release_bucket(true)
		elif event.is_action_pressed("ui_cancel"):
			_release_bucket(false)
		return true
	# The page picked up from the case is collected on Enter; Esc puts it back.
	if mode == &"paper" and not page_from_journal:
		if event.is_action_pressed("advance_dialogue"):
			_close_paper(true)
			return true
		if event.is_action_pressed("ui_cancel"):
			_close_paper(false)
			return true
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			var footer: Rect2 = ui.torn_page_instruction.get_global_rect()
			footer.size.x *= 0.48
			if footer.has_point(event.position):
				_close_paper(true)
			return true
	return false


func _interact() -> void:
	match _proximity_target().get("id", &""):
		&"seam":
			observation.begin(true)
		&"case":
			_interact_case()
		&"room":
			state.travel_to(ROOM_SCENE, &"from-upper-stacks")
		&"return":
			state.travel_to(HALL_SCENE, &"from-upper-stacks")
		&"desk":
			_open_sketch()
		&"bucket":
			_grab_bucket()
		&"drip":
			observation.begin(false)
		&"shelves":
			_inspect_leak()
		&"ladder":
			if _ladder_can_climb() and not Input.is_action_pressed("move_down"):
				_begin_climb()
			else:
				_begin_ladder_push()


func _inspect_leak() -> void:
	kath.animated_sprite.flip_h = kath.position.x > LEAK_X
	camera.focus_on(Vector2(1500, 635), 1.35)
	inspection_camera_time = 1.5
	wick.react_to(LEAK_X, 585.0)
	if not leak_inspected:
		leak_inspected = true
		state.flags["stacks_leak_inspected"] = true
		if not _flag("stacks_bucket_moved"):
			pending_leak_line = "D12_WET"
		state.save_checkpoint(scene_file_path)


func _grab_bucket() -> void:
	if pending_leak_line == "D12_MISS":
		pending_leak_line = ""
	_set_mode(&"bucket")
	kath.controls_enabled = true
	push_offset = -PUSH_OFFSET if kath.position.x > placed_x else PUSH_OFFSET
	kath.begin_pushing(placed_x, BUCKET_MIN_X, BUCKET_MAX_X, push_offset)
	previous_bucket_x = bucket.position.x
	bucket_pose.begin(kath, push_offset)
	kath.animated_sprite.flip_h = push_offset < 0
	ui.show_hint("← / →  SLIDE   ·   %s  SET DOWN   ·   ESC  CANCEL" % settings.key_label("interact"), 60.0)


func _drag_bucket(pointer_x: float) -> void:
	bucket.position.x = clampf(pointer_x + drag_offset, BUCKET_MIN_X, BUCKET_MAX_X)
	kath.position.x = bucket.position.x - push_offset


func _release_bucket(commit: bool) -> void:
	if commit:
		placed_x = clampf(kath.position.x + push_offset, BUCKET_MIN_X, BUCKET_MAX_X)
		state.flags["stacks_bucket_x"] = placed_x
		if not leak.over_mouth(placed_x):
			state.flags["stacks_bucket_moved"] = false
			state.flags.erase("stacks_catch_line_pending")
			if pending_leak_line == "D12_CAUGHT":
				pending_leak_line = ""
		state.save_checkpoint(scene_file_path)
	bucket.position.x = placed_x
	kath.stop_pushing(placed_x)
	bucket_pose.release(commit)
	mouse_dragging = false
	ui.hint.hide()
	_set_mode(&"roam")


func _begin_ladder_push() -> void:
	_set_mode(&"ladder_move")
	kath.controls_enabled = true
	original_ladder_x = ladder.position.x
	ladder_offset = -135.0 if kath.position.x > ladder.position.x else 156.0
	kath.begin_pushing(ladder.position.x, LADDER_MIN_X, LADDER_MAX_X, ladder_offset)
	ladder_pose.begin(kath, signf(ladder_offset), _ladder_rail_x())
	ui.show_hint("← / → MOVE  ·  %s / WHEELS LOCK  ·  ESC CANCEL" % settings.key_label("interact"), 60.0)


func _ladder_rail_x() -> float:
	return ladder.position.x + (-82.0 if ladder_offset >= 0.0 else 55.0)


func _ladder_move_input(event: InputEvent) -> bool:
	if event.is_action_pressed("ui_cancel"):
		_end_ladder_push(false)
	elif event.is_action_pressed("interact"):
		_end_ladder_push()
	elif event is InputEventMouseMotion and ladder_dragging:
		var at: Vector2 = get_canvas_transform().affine_inverse() * event.position
		kath.position.x = clampf(at.x + ladder_pointer_offset, LADDER_MIN_X, LADDER_MAX_X) - ladder_offset
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if not event.pressed and ladder_dragging:
			ladder_dragging = false
			var at: Vector2 = get_canvas_transform().affine_inverse() * event.position
			kath.position.x = clampf(at.x + ladder_pointer_offset, LADDER_MIN_X, LADDER_MAX_X) - ladder_offset
		elif event.pressed:
			var at: Vector2 = get_canvas_transform().affine_inverse() * event.position
			if ui.hint.visible and ui.hint.get_rect().has_point(event.position):
				_end_ladder_push()
			elif _ladder_hit(at):
				if at.y >= FLOOR_Y - 52.0:
					_end_ladder_push()
				else:
					ladder_dragging = true
					ladder_pointer_offset = ladder.position.x - at.x
	return true


func _end_ladder_push(commit: bool = true) -> void:
	ladder.position.x = clampf(kath.position.x + ladder_offset, LADDER_MIN_X, LADDER_MAX_X) if commit else original_ladder_x
	if commit and _case_available() and _case_revealed() and _ladder_at_case():
		ladder.position.x = CASE_X
	if commit:
		state.flags["stacks_ladder_x"] = ladder.position.x
		state.flags["stacks_ladder_locked"] = true
		state.flags["stacks_ladder_ready_to_climb"] = true
		state.save_checkpoint(scene_file_path)
		_play_effect(LADDER_SOUND)
	kath.stop_pushing(ladder.position.x)
	ladder_pose.release(commit, _ladder_rail_x())
	ladder_dragging = false
	ui.hint.hide()
	_set_mode(&"roam")


func _begin_climb() -> void:
	if not state.flags.get("stacks_ladder_locked", true):
		ui.show_hint("Lock the wheels first.")
		return
	var top := SHELF_RUNG_Y if _case_available() and _case_revealed() and _ladder_at_case() else LADDER_TOP_Y
	kath.begin_climbing(ladder.position.x, top, FLOOR_Y)
	kath.animated_sprite.flip_h = top != SHELF_RUNG_Y
	climb_click_y = -1.0
	state.flags["stacks_ladder_ready_to_climb"] = false
	has_climbed_above_floor = false
	_play_effect(LADDER_SOUND)
	ui.show_hint("W / S OR ↑ / ↓  CLIMB   ·   CLICK A RUNG", 4.0)


func _begin_case_discovery() -> void:
	_set_mode(&"case_discovery")
	shelf_discovery_time = 0.0
	inspection_camera_time = 0.0
	shelf_framed = false
	case_sprite.show()
	ui.hint.hide()
	ui.hide_prompt()
	camera.focus_on(Vector2(1040, 497), 1.24, 0.31)
	if kath.locomotion_mode == &"walk":
		kath.animated_sprite.flip_h = kath.position.x > DampShelf.BOX.x
	else:
		kath.reaching = true
	wick.react_to(DampShelf.BOX.x + 63.0, DampShelf.BOX.y - 58.0)
	_play_effect(PAGE_SOUND, -9.0)


func _advance_case_discovery(delta: float) -> void:
	var previous_time := shelf_discovery_time
	shelf_discovery_time += delta
	damp_shelf.progress = minf(shelf_discovery_time / DampShelf.DURATION, 1.0)
	for index in DampShelf.START_TIMES.size():
		var contact: float = DampShelf.START_TIMES[index] + DampShelf.TIP_TIME + DampShelf.FALL_TIME
		if previous_time < contact and shelf_discovery_time >= contact:
			_play_effect(BOOK_IMPACT, -8.0 - index * 2.0)
	if damp_shelf.progress >= 1.0:
		_finish_case_discovery()


func _finish_case_discovery() -> void:
	state.flags["stacks_case_revealed"] = true
	state.flags["stacks_case_hint_seen"] = true
	damp_shelf.progress = 1.0
	case_sprite.show()
	wick.react_to(DampShelf.BOX.x + 63.0, DampShelf.BOX.y - 58.0)
	if kath.locomotion_mode == &"climb":
		kath.reaching = false
	_say("D19_BOX")
	_set_mode(&"roam")
	camera.release()
	state.save_checkpoint(scene_file_path)


func _interact_case() -> void:
	if not _shelf_in_reach():
		return
	if case_open:
		_show_case_page()
		return
	_set_mode(&"shelf_reach")
	climb_click_y = -1.0
	ui.hint.hide()
	ui.hide_prompt()
	shelf_framed = true
	inspection_camera_time = 0.0
	camera.focus_on(SHELF_FRAME, 1.24, 0.34)
	shelf_motion = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if not is_equal_approx(kath.position.y, SHELF_RUNG_Y):
		shelf_motion.tween_property(kath, "position:y", SHELF_RUNG_Y, 0.17)
	shelf_motion.tween_callback(_show_shelf_reach)
	shelf_motion.tween_interval(0.19)
	shelf_motion.tween_callback(_lift_case_lid)
	shelf_motion.tween_interval(0.36)
	shelf_motion.tween_callback(_finish_opening_case)


func _show_shelf_reach() -> void:
	shelf_reach.region_rect = Rect2(768, 0, 768, 1024)
	shelf_reach.offset = Vector2((ladder.position.x + 58.0 - kath.position.x) / shelf_reach.scale.x - 413.0, -949.0)
	kath.animated_sprite.hide()
	shelf_reach.show()


func _restore_climb_pose() -> void:
	shelf_reach.hide()
	kath.animated_sprite.show()
	kath.animated_sprite.flip_h = false
	kath._set_climb_animation()


func _lift_case_lid() -> void:
	case_open = true
	state.flags["stacks_case_open"] = true
	case_sprite.frame = 1
	_play_effect(CASE_SOUND)
	state.save_checkpoint(scene_file_path)


func _finish_opening_case() -> void:
	_restore_climb_pose()
	_show_case_page()


func _cancel_shelf_motion() -> void:
	shelf_motion.kill()
	_restore_climb_pose()
	_set_mode(&"roam")


func _show_case_page() -> void:
	page_from_journal = false
	_play_effect(PAGE_SOUND)
	_set_mode(&"paper")
	ui.show_torn_page(false)
	ui.torn_page_instruction.text = "ENTER / CLICK  KEEP PAGE    ·    ESC  CLOSE"
	if not _flag("line_D20"):
		pending_story_lines.append("D20")
	if not _flag("line_D21"):
		pending_story_lines.append("D21")


func contextual_guide_hint(objective_id: String) -> String:
	if objective_id != "page":
		return ""
	if not _case_revealed():
		return "Listen for something shifting on the shelves."
	if kath.locomotion_mode == &"climb":
		if not _ladder_at_case():
			return "Climb down and move the ladder toward the brass plate."
		if not _shelf_in_reach():
			return "Climb another rung, then look to the right."
		return "Press %s or click to open the box." % settings.key_label("interact")
	if absf(kath.position.x - ladder.position.x) <= LADDER_REACH:
		if _ladder_at_case() and _ladder_can_climb():
			return "Press E to get on the locked ladder, then use Up or click a rung."
		return "Roll the ladder %s to the brass plate and lock the wheels." % ("right" if ladder.position.x < CASE_X else "left")
	return ""


func _close_paper(collect: bool) -> void:
	if not collect:
		pending_story_lines.erase("D20")
		pending_story_lines.erase("D21")
	ui.hide_modals()
	page_from_journal = false
	_set_mode(&"roam")
	if not collect or _flag("stacks_page_collected"):
		return
	state.flags["stacks_page_collected"] = true
	state.add_note_once(&"newton-note", "A torn page", NEWTON_NOTE)
	state.save_checkpoint(scene_file_path)
	case_sprite.frame = 2
	_play_effect(PENCIL_SOUND)
	if not _flag("stacks_page_line_seen"):
		state.flags["stacks_page_line_seen"] = true
		pending_story_lines.append("D22")


func _open_sketch(index: int = -1, near_leak: bool = false) -> void:
	sketch_at_leak = near_leak
	_set_mode(&"sketch")
	ui.hide_modals()
	ui.hide_prompt()
	inspection_camera_time = 0
	var at := kath.position.x if near_leak else DESK_X
	if near_leak:
		kath.holding_notebook = true
	else:
		kath.reach_toward(DESK_X)
	camera.focus_on(Vector2(at, 550), 1.25)
	sketchbook.open_page(index)


func _close_sketch() -> void:
	kath.holding_notebook = false
	kath.stop_reaching()
	camera.release()
	_set_mode(&"roam")


func _draw() -> void:
	# The old damp patch stays on the boards even after the bucket catches a drop.
	# Reuse two clothbound volumes from the scene foreground at shelf scale.
	draw_texture_rect_region(BOOKS_TEXTURE, Rect2(1481, 663, 108, 22), Rect2(1354, 783, 222, 43))
	draw_texture_rect_region(BOOKS_TEXTURE, Rect2(1489, 648, 86, 15), Rect2(1382, 754, 194, 29))
	var edge_x := lerpf(1470, 1524, wet_edge)
	var shore := PackedVector2Array([Vector2(1301, 686), Vector2(1335, 680), Vector2(1389, 679),
		Vector2(1416, 675), Vector2(1454, 679), Vector2(edge_x - 28, 677), Vector2(edge_x, 682),
		Vector2(edge_x - 14, 688), Vector2(1453, 692), Vector2(1391, 698), Vector2(1350, 695), Vector2(1320, 695)])
	draw_colored_polygon(shore, Color(0.28, 0.37, 0.48, 0.55))
	draw_polyline(PackedVector2Array([shore[8], shore[9], shore[10]]), Color(0.65, 0.75, 0.83, 0.56), 2, true)
	var seam: Vector2 = leak.SEAM
	var copper := PackedVector2Array([seam + Vector2(28, -19), seam + Vector2(3, -9), seam])
	draw_polyline(copper, Color("6d4536"), 10, true)
	draw_polyline(copper, Color("b48252"), 5, true)
	draw_line(seam + Vector2(-4, -1), seam + Vector2(4, 1), Color("d1a576"), 3, true)
