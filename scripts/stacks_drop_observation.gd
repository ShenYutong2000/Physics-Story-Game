extends Control
## Follow the room's live drop. A focus change discards partial evidence from
## the previous framing, never the drop itself or a completed observation.

const Type := preload("res://scripts/prologue_typography.gd")

enum Focus { SEAM, FALLING, WATER }
const TITLES := ["Copper seam", "In the air", "At the water"]
const QUESTIONS := {
	"seam": "Why does it wait?",
	"speed": "Why does it speed up?",
	"direction": "Why down?",
	"splash": "Why does it splash up?",
}
const LINES := {"seam": "D13", "speed": "D14", "direction": "D15", "splash": "D16"}
const KEYS := [["seam"], ["speed", "direction"], ["splash"]]
const TAB := Rect2(44, 94, 237, 42)
const ACTION := Rect2(44, 246, 315, 44)
const BACK := Rect2(44, 34, 182, 40)
const RECORD := Rect2(44, 305, 325, 42)
const INK := Color("#293137")
const PAPER := Color("#eadcbf")

@onready var room := get_parent().get_parent()
@onready var leak := room.get_node("Leak")
var focus := Focus.SEAM
var transition_left := 0.0
var saw_start := false
var trace_requested := false
var probe_available := false
var probe_selected := false
var return_line := false
var question_alpha := 1.0


func _ready() -> void:
	leak.landed.connect(_on_impact)


func _on_impact(_in_bucket: bool) -> void:
	if visible and focus == Focus.WATER and transition_left <= 0.0:
		saw_start = true


func begin(at_ladder: bool) -> void:
	room._set_mode(&"observe")
	room.kath.hide()
	room.wick.hide()
	room.ui.hint.hide()
	room.ui.hide_prompt()
	room.inspection_camera_time = 0.0
	probe_available = at_ladder
	if at_ladder:
		room.ladder.hide()
	probe_selected = false
	return_line = not room._flag("line_D18")
	show()
	_frame(Focus.SEAM)


func finish() -> void:
	hide()
	saw_start = false
	trace_requested = false
	probe_selected = false
	room.kath.show()
	room.wick.show()
	leak.probe_visible = false
	room.ladder.show()
	leak.trace_time = 0.0
	leak.queue_redraw()
	room.camera.release()
	room._set_mode(&"roam")


func _frame(index: int) -> void:
	focus = clampi(index, Focus.SEAM, Focus.WATER)
	leak.probe_visible = probe_selected and focus == Focus.SEAM
	var target: Vector2 = leak.SEAM
	var zoom := 2.8
	if focus == Focus.FALLING:
		target.y = 345.0
		zoom = 1.55
	elif focus == Focus.WATER:
		target.y = leak.BUCKET_WATER_Y if leak.over_mouth(room.placed_x) else leak.FLOOR_WATER_Y
		zoom = 2.45
	transition_left = 0.38
	room.camera.focus_on(target, zoom, transition_left)
	saw_start = false
	trace_requested = false
	leak.trace_time = 0.0
	question_alpha = 1.0
	queue_redraw()


func input_event(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		finish()
	elif event.is_action_pressed("toggle_journal"):
		finish()
		if not room.return_to_sketch and room.mode == &"roam":
			room._open_journal()
	elif event is InputEventKey and event.pressed and event.physical_keycode == KEY_R and _record_cell() >= 0:
		_open_record()
	elif event.is_action_pressed("move_up"):
		_step(-1)
	elif event.is_action_pressed("move_down"):
		_step(1)
	elif event.is_action_pressed("advance_dialogue") and focus == Focus.FALLING:
		trace_requested = true
	elif event.is_action_pressed("interact") and probe_available and focus == Focus.SEAM:
		_probe()
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP: _step(-1)
			MOUSE_BUTTON_WHEEL_DOWN: _step(1)
			MOUSE_BUTTON_LEFT:
				if BACK.has_point(event.position):
					finish()
				elif RECORD.has_point(event.position) and _record_cell() >= 0:
					_open_record()
				elif ACTION.has_point(event.position):
					if focus == Focus.FALLING:
						trace_requested = true
					elif probe_available and focus == Focus.SEAM:
						_probe()
				elif probe_available and probe_selected and focus == Focus.SEAM and _bead_hit(event.position):
					_probe()
				else:
					for index in TITLES.size():
						if _tab_rect(index).has_point(event.position) and index != focus:
							_frame(index)
	queue_redraw()


func _record_cell() -> int:
	if not room.observation_notebook_available() or room.kath.locomotion_mode == &"climb":
		return -1
	var selected: int = int(room.state.flags.get("stacks_sketch_selected", -1))
	if focus == Focus.FALLING and selected == 2 and room._flag("stacks_observed_direction"):
		return 2
	var cell: int = [0, 1, 3][focus]
	return cell if room._flag("stacks_observed_" + room.Sketchbook.OBS[cell]) else -1


func _open_record() -> void:
	var cell := _record_cell()
	finish()
	if room.return_to_sketch:
		return
	if cell >= 0:
		room._open_sketch(cell, true)
	else:
		room._open_journal()


func _bead_hit(screen_point: Vector2) -> bool:
	var world_point: Vector2 = room.get_canvas_transform().affine_inverse() * screen_point
	return world_point.distance_to(leak.drop.position) <= 22.0


func _step(direction: int) -> void:
	var next := clampi(focus + direction, Focus.SEAM, Focus.WATER)
	if next != focus:
		_frame(next)


func _probe() -> void:
	if transition_left > 0.0:
		return
	if not probe_selected:
		probe_selected = true
		leak.probe_visible = true
	elif leak.touch_small_drop():
		room.state.flags["touched_small_drop"] = true
		room.state.save_checkpoint(room.scene_file_path)


func advance(delta: float) -> void:
	transition_left = maxf(0.0, transition_left - delta)
	if transition_left > 0.0:
		return
	question_alpha = minf(1.0, question_alpha + delta * 3.0)
	var fall: float = (leak.elapsed - leak.release_time) / leak.FALL_SECONDS
	match focus:
		Focus.SEAM:
			if leak.splash_age >= 0.0:
				saw_start = false
			elif fall < 0.0 and leak.elapsed < leak.GROW_SECONDS * 0.65:
				saw_start = true
			elif saw_start and fall >= 0.0:
				if leak.release_time == leak.GROW_SECONDS:
					_record("seam")
				saw_start = false
		Focus.FALLING:
			if leak.splash_age >= 0.0 or fall < 0.0:
				saw_start = false
			elif fall < 0.30:
				saw_start = true
			elif fall >= 0.85:
				if trace_requested:
					leak.show_trace()
					trace_requested = false
					_record("speed")
				if saw_start:
					_record("speed")
					_record("direction")
					saw_start = false
		Focus.WATER:
			if leak.splash_age < 0.0:
				saw_start = false
			elif saw_start and leak.splash_age >= leak.SPLASH_SECONDS * 0.65:
				_record("splash")
				saw_start = false
	_caption()
	queue_redraw()


func _record(key: String) -> void:
	var flag := "stacks_observed_" + key
	if not room._flag(flag):
		room.state.flags[flag] = true
		room.state.save_checkpoint(room.scene_file_path)
		question_alpha = 0.0


func _caption() -> void:
	if room.ui.caption_panel.visible:
		return
	var line := ""
	if return_line and room._flag("stacks_bucket_moved"):
		return_line = false
		line = "D18"
	elif probe_selected and room._flag("touched_small_drop") and not room._flag("line_D17"):
		line = "D17"
	else:
		for key: String in KEYS[focus]:
			if room._flag("stacks_observed_" + key) and not room._flag("line_" + LINES[key]):
				line = LINES[key]
				break
	if not line.is_empty() and room._say(line):
		room.state.save_checkpoint(room.scene_file_path)


func _tab_rect(index: int) -> Rect2:
	return Rect2(TAB.position + Vector2(0, index * 43), TAB.size)


func _text(at: Vector2, words: String, pixels: int, color: Color) -> void:
	draw_string(Type.CONTROLS, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, color)


func _draw() -> void:
	var paper_height := 276.0 if focus == Focus.FALLING or (focus == Focus.SEAM and probe_available) else 228.0
	var paper := Rect2(28, 23, 378, paper_height)
	draw_rect(Rect2(paper.position + Vector2(3, 4), paper.size), Color("#161c2460"))
	draw_rect(paper, PAPER)
	draw_rect(Rect2(28, 23, 7, paper_height), Color("#8a5b49"))
	_text(BACK.position + Vector2(12, 27), "‹   Esc   ·   Step back", 19, INK)
	draw_line(Vector2(56, 83), Vector2(378, 83), Color("#ae9b7b"), 1.5)
	_text(Vector2(256, 62), "↑ / ↓  Focus", 17, INK)
	for index in TITLES.size():
		var box := _tab_rect(index)
		var baseline := box.position + Vector2(32, 28)
		var selected := index == focus
		draw_circle(box.position + Vector2(16, 20), 4.0, INK, selected, -1.0 if selected else 1.4, true)
		_text(baseline, TITLES[index], 22, INK)
	if focus == Focus.FALLING or (focus == Focus.SEAM and probe_available):
		var action := "Enter   ·   Trace one drop"
		if focus == Focus.SEAM:
			var tool: String = "Select repair probe"
			if probe_selected:
				tool = "Touch small bead" if leak.splash_age < 0.0 and leak.elapsed < leak.release_time and leak.elapsed < leak.GROW_SECONDS * 0.58 else "Wait for a small bead"
			action = "%s   ·   %s" % [room.settings.key_label("interact"), tool]
		elif trace_requested:
			action = "Watching the drop…"
		_text_on_card(ACTION.position, action, 19, ACTION.size.x)
	if _record_cell() >= 0:
		_text_on_card(RECORD.position, "R / click   ·   Record this drop", 19, RECORD.size.x)
	var y := 365.0
	for key: String in KEYS[focus]:
		if room._flag("stacks_observed_" + key):
			draw_rect(Rect2(0, y, 318, 44), Color(PAPER, question_alpha))
			draw_line(Vector2(25, y), Vector2(25, y + 44), Color(Color("#bd8b78"), question_alpha), 1.5)
			_text(Vector2(42, y + 29), QUESTIONS[key], 23, Color(INK, question_alpha))
			y += 44.0


func _text_on_card(at: Vector2, words: String, pixels: int, width: float) -> void:
	draw_rect(Rect2(at, Vector2(width, pixels + 17)), Color("#292b2bf4"))
	var size := Type.fit(Type.CONTROLS, words, width - 20.0, Type.ACTION_SIZE)
	_text(at + Vector2(10, pixels + 5), words, size, Color.WHITE)
