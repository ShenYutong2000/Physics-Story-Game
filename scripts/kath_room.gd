extends StoryRoom
## Notebook comparison, rest, and departure preparation.

const UPPER_SCENE := "res://scenes/upper_stacks.tscn"
const AMBIENCE: AudioStream = preload("res://prologue-asset-pack-v1/audio/amb-room.wav")
const PAGE_SOUND: AudioStream = preload("res://prologue-asset-pack-v1/audio/page-turn.wav")
const RAIN_SOUND: AudioStream = preload("res://prologue-asset-pack-v1/audio/amb-library.wav")
const BAG_SOUND: AudioStream = preload("res://prologue-asset-pack-v1/audio/gate-latch.wav")
const RestView := preload("res://scripts/room_rest_view.gd")
const NOTEBOOK_NOTE := {
	"title": "A matching page",
	"body": "The torn edge fits the empty place in Kath's notebook. An old entry names the Observatory Castle. The equation remains unexplained.",
}

const DOOR_X := 100.0
const LAMP_X := 1281.0
const NOTEBOOK_X := 1028.0
const BED_X := 560.0
const COAT_X := 881.0
var page_focus: CanvasLayer
var rest_view := RestView.new()
var rain_audio: AudioStreamPlayer
var room_motion: Tween
var tidying := false
var pending_room_lines: Array[String] = []
@onready var camera := $Camera2D

## Room objects in priority order: id, centre x, reach, prompt name.
const TARGETS := [
	[&"door", DOOR_X, 94.0, "Stairway to Upper Stacks"],
	[&"lamp", LAMP_X, 75.0, "Desk lamp"],
	[&"notebook", NOTEBOOK_X, 75.0, "Old notebook"],
	[&"bed", BED_X, 55.0, "Bed"],
	[&"coat", COAT_X, 55.0, "Hanging coat"],
]

@onready var far: Sprite2D = $Far
@onready var rain_streaks: Node2D = $RainStreaks
@onready var night_tint: CanvasModulate = $NightTint
@onready var lamp: AnimatedSprite2D = $DeskLamp
@onready var satchel: AnimatedSprite2D = $Satchel


func _ready() -> void:
	page_focus = preload("res://scripts/room_page_focus.gd").new()
	add_child(page_focus)
	add_child(rest_view)
	page_focus.dismissed.connect(func() -> void:
		kath.stop_reaching()
		camera.release()
		_set_mode(&"roam")
	)
	page_focus.match_requested.connect(_commit_comparison)
	page_focus.mark_selected.connect(_look_at_mark)
	page_focus.index_viewed.connect(func() -> void:
		state.flags["room_castle_index_seen"] = true
		if not _flag("line_D24") and not pending_room_lines.has("D24"):
			pending_room_lines.append("D24")
		state.save_checkpoint(scene_file_path)
	)
	page_focus.marks_viewed.connect(func() -> void:
		state.flags["room_notes_seen_together"] = true
		state.save_checkpoint(scene_file_path)
	)
	state.take_spawn_tag()
	kath.position = Vector2(210.0, 801.0)
	_apply_archive_weather(far, rain_streaks, false)
	lamp.frame = 1 if _flag("room_lamp_on") else 0
	satchel.frame = 1 if _flag("room_bag_packed") else 0
	if _flag("dawn_reached"):
		_show_dawn()
	elif _flag("room_lamp_on"):
		night_tint.color = Color(0.88, 0.87, 0.94)
	_add_audio("RoomAmbience", AMBIENCE, -16.0, true)
	rain_audio = _add_audio("RoomRain", RAIN_SOUND, -26.0, true, not _flag("dawn_reached"))
	$Notebook.visible = not _flag("room_bag_packed")
	if not _flag("room_intro_seen") and not _flag("room_lamp_on") and not _flag("dawn_reached"):
		state.flags["room_intro_seen"] = true
		pending_room_lines.append("D_ROOM_ENTRY")
	if _flag("room_match_line_pending") and not _flag("line_D23"):
		pending_room_lines.append("D23")


func _flag(key: String) -> bool:
	return bool(state.flags.get(key, false))


func _notes_tidied() -> bool:
	return _flag("room_notes_tidied") or _flag("room_rested") or _flag("dawn_reached")


func _look_at_mark(index: int) -> void:
	state.flags["room_mark_seen_%d" % index] = true
	if _flag("room_mark_seen_0") and _flag("room_mark_seen_1") and not _flag("room_marks_compared"):
		state.flags["room_marks_compared"] = true
		# Older records can have no pencil drawings to compare.
		if not String(state.flags.get("stacks_sketch_0", "[]")) == "[]":
			pending_room_lines.append("D_ROOM_MARKS")
			pending_room_lines.append("D_ROOM_KEEP")
	state.save_checkpoint(scene_file_path)


func _target_at(x: float) -> Dictionary:
	for target in TARGETS:
		var id: StringName = target[0]
		if absf(x - float(target[1])) <= float(target[2]) and not _target_finished(id):
			return {"id": id, "x": target[1], "name": target[3]}
	return {}


func _target_finished(id: StringName) -> bool:
	match id:
		&"lamp":
			return _flag("room_lamp_on")
		&"notebook":
			return false
		&"bed":
			return _flag("room_rested")
	return false


func _process(_delta: float) -> void:
	if tidying and mode == &"roam":
		if Input.get_axis("move_left", "move_right") != 0 or kath.is_walking:
			tidying = false
			kath.stop_reaching()
		else:
			kath.reach_toward(NOTEBOOK_X)
	if mode == &"resting" and not ui.caption_panel.visible and not is_instance_valid(room_motion):
		_begin_dawn()
	if not pending_room_lines.is_empty() and not ui.caption_panel.visible and mode in [&"roam", &"comparison"]:
		var line: String = pending_room_lines.pop_front()
		if _say(line):
			if line == "D23":
				state.flags.erase("room_match_line_pending")
			state.save_checkpoint(scene_file_path)
	_update_proximity_icon()


func _proximity_target() -> Dictionary:
	var target := _target_at(kath.position.x)
	if target.is_empty():
		return {}
	var kind: StringName = &"operate"
	var y := 505.0
	match target.id:
		&"door":
			kind = &"observe" if _flag("dawn_reached") and not _flag("room_bag_packed") else &"travel"
		&"lamp":
			y = 439.0
		&"bed":
			kind = &"operate" if _notes_tidied() else &"observe"
			y = 575.0
		&"notebook":
			y = 493.0
			if not _flag("room_lamp_on") and not _flag("dawn_reached"):
				kind = &"observe"
		&"coat":
			kind = &"observe"
	return {"kind": kind, "anchor": Vector2(target.x, y)}


func _room_input(event: InputEvent) -> bool:
	if mode == &"comparison":
		return page_focus.handle_event(event)
	if mode == &"rest_choice":
		if event.is_action_pressed("ui_cancel"):
			_answer_rest(false)
		elif event.is_action_pressed("move_left"):
			rest_view.select(true)
		elif event.is_action_pressed("move_right"):
			rest_view.select(false)
		elif event is InputEventKey and event.keycode == KEY_TAB and event.pressed:
			rest_view.select(not rest_view.yes_selected)
		elif event.is_action_pressed("advance_dialogue") or event.is_action_pressed("interact"):
			_answer_rest(rest_view.yes_selected)
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			if RestView.YES.has_point(event.position) or RestView.NO.has_point(event.position):
				_answer_rest(RestView.YES.has_point(event.position))
		return true
	if mode == &"resting" or mode == &"packing":
		if event.is_action_pressed("ui_cancel"):
			if mode == &"resting":
				_finish_dawn()
			else:
				_end_pack(false)
		return true
	if mode == &"roam" and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var point: Vector2 = get_canvas_transform().affine_inverse() * event.position
		var target := _target_at(kath.position.x)
		for item in [[Rect2(1220, 395, 125, 166), &"lamp"], [Rect2(945, 487, 180, 95), &"notebook"], [Rect2(432, 540, 194, 198), &"bed"], [Rect2(50, 365, 145, 430), &"door"]]:
			if item[0].has_point(point) and target.get("id") == item[1]:
				_activate(item[1])
				return true
	return false


func _cancel() -> void:
	if mode == &"comparison":
		page_focus.close_view()
		return
	super()


func _close_overlay() -> void:
	page_focus.screen.hide()
	kath.stop_reaching()
	camera.release()
	super()


func _interact() -> void:
	var target := _target_at(kath.position.x)
	if not target.is_empty():
		_activate(target["id"])


func _activate(id: StringName) -> void:
	if tidying:
		tidying = false
		kath.stop_reaching()
	match id:
		&"door":
			if _flag("dawn_reached") and not _flag("room_bag_packed"):
				_say("D_ROOM_PACK_REMINDER", false)
				return
			state.flags["prologue_departure_ready"] = state.room_preparation_complete()
			_travel(UPPER_SCENE, &"from-kath-room")
		&"lamp":
			state.flags["room_lamp_on"] = true
			lamp.frame = 1
			_play_effect(PAGE_SOUND)
			var light := create_tween()
			light.tween_property(night_tint, "color", Color(0.88, 0.87, 0.94), 0.5)
			state.save_checkpoint(scene_file_path)
			pending_room_lines.append("D_ROOM_LIGHT")
		&"notebook":
			if _flag("dawn_reached") and not _flag("room_bag_packed"):
				_begin_pack()
				return
			if _flag("room_notebook_compared") and not _notes_tidied():
				_tidy_notes()
				return
			if not _flag("room_lamp_on"):
				_say("D_ROOM_DARK", false)
				return
			if not _flag("stacks_page_collected") and not state.has_note(&"newton-note") and not _flag("room_notebook_compared"):
				_say("D_ROOM_NO_PAGE", false)
				return
			_set_mode(&"comparison")
			kath.reach_toward(NOTEBOOK_X)
			camera.focus_on(Vector2(1120, 530), 1.35)
			page_focus.open_view(_flag("room_notebook_compared"))
			_play_effect(PAGE_SOUND)
		&"bed":
			if not _notes_tidied():
				_say("D_ROOM_TIDY_FIRST" if _flag("room_notebook_compared") else "D_ROOM_COMPARE_FIRST", false)
				return
			ui.caption_panel.hide()
			_set_mode(&"rest_choice")
			rest_view.show_choice(true)
		&"coat":
			_start_dialogue(["Still warm from the pipes. I'll need this for the road."])


func _tidy_notes() -> void:
	pending_room_lines.erase("D_ROOM_ENTRY")
	pending_room_lines.erase("D_ROOM_LIGHT")
	state.flags["room_notes_tidied"] = true
	state.save_checkpoint(scene_file_path)
	var leaf := Sprite2D.new()
	leaf.texture = page_focus.TORN_LEAF
	leaf.scale = Vector2(28, 42) / leaf.texture.get_size()
	leaf.position = $Notebook.position + Vector2(46, -10)
	leaf.rotation = 0.17
	leaf.z_index = -3
	add_child(leaf)
	tidying = true
	kath.reach_toward(NOTEBOOK_X)
	var motion := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	motion.tween_property(leaf, "position", $Notebook.position + Vector2(1, -2), 0.6)
	motion.tween_property(leaf, "rotation", 0.0, 0.6)
	motion.tween_property(leaf, "modulate:a", 0.0, 0.2).set_delay(0.4)
	motion.chain().tween_callback(func() -> void:
		leaf.queue_free()
		tidying = false
		if mode == &"roam":
			kath.stop_reaching()
			_play_effect(PAGE_SOUND, -9.0)
	)


func _answer_rest(yes: bool) -> void:
	rest_view.show_choice(false)
	_set_mode(&"resting" if yes else &"roam")
	if yes:
		_say("D25")


func _begin_dawn() -> void:
	room_motion = create_tween()
	room_motion.tween_property(rest_view, "darkness", 0.98, 0.95)
	room_motion.parallel().tween_method(rain_streaks.set_strength, float(rain_streaks.strength), 0.0, 0.95)
	room_motion.parallel().tween_property(rain_audio, "volume_db", -65.0, 0.95)
	room_motion.parallel().tween_property(night_tint, "color", Color("494662"), 0.8)
	room_motion.tween_callback(_show_dawn)
	room_motion.tween_property(rest_view, "darkness", 0.0, 1.05)
	room_motion.tween_callback(_finish_dawn)


func _show_dawn() -> void:
	far.texture = DAWN_CITY
	far.modulate = Color.WHITE
	rain_streaks.set_strength(0.0)
	lamp.frame = 0
	night_tint.color = Color.WHITE
	if is_instance_valid(rain_audio):
		rain_audio.stop()


func _finish_dawn() -> void:
	if room_motion != null:
		room_motion.kill()
		room_motion = null
	state.flags["room_rested"] = true
	state.flags["dawn_reached"] = true
	_show_dawn()
	rest_view.darkness = 0.0
	ui.caption_panel.hide()
	_set_mode(&"roam")
	state.save_checkpoint(scene_file_path)


func _begin_pack() -> void:
	if ui.caption_text.text == Lines.text("D_ROOM_PACK_REMINDER"):
		ui.caption_panel.hide()
	_set_mode(&"packing")
	kath.reach_toward(NOTEBOOK_X)
	camera.focus_on(Vector2(1090, 542), 1.35)
	page_focus.open_pack()
	_play_effect(PAGE_SOUND, -10.0)
	room_motion = create_tween()
	room_motion.tween_interval(0.42)
	room_motion.tween_method(page_focus.set_pack_progress, 0.0, 1.0, 0.78)
	room_motion.tween_callback(_end_pack.bind(true))


func _end_pack(done: bool) -> void:
	room_motion.kill()
	room_motion = null
	if done:
		state.flags["room_bag_packed"] = true
		satchel.frame = 1
		$Notebook.hide()
		_play_effect(BAG_SOUND, -13.0)
		state.save_checkpoint(scene_file_path)
	page_focus.close_view()


func _commit_comparison() -> void:
	if mode != &"comparison" or _flag("room_notebook_compared") or absf(page_focus.offset_x) > page_focus.TOLERANCE:
		return
	state.flags["room_notebook_compared"] = true
	state.flags["room_alignment_x"] = page_focus.offset_x
	state.flags["room_match_line_pending"] = true
	state.add_note_once(&"notebook-match", NOTEBOOK_NOTE["title"], NOTEBOOK_NOTE["body"])
	page_focus.set_matched()
	state.save_checkpoint(scene_file_path)
	_play_effect(PENCIL_SOUND)
	pending_room_lines.append("D23")
