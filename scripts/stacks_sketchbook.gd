extends CanvasLayer
## Player marks and their earlier revisions remain version-2 notebook coordinates.

const Type := preload("res://scripts/prologue_typography.gd")

signal closed
signal watch_requested(focus_index: int)
signal completed

enum MarkLayer { PENCIL, REVISION, REPLAY }

const BOOK := preload("res://prologue-asset-pack-v1/props/hall-notebook-front.png")
const Art := preload("res://scripts/stacks_sketch_illustrations.gd")
const BEAT := preload("res://prologue-asset-pack-v1/audio/water-drop.wav")
const TITLES := ["At the seam", "In the air", "Toward the floor", "At the water"]
const OBS := ["seam", "speed", "direction", "splash"]
const QUESTIONS := ["Why did it wait before falling?", "Why did it move farther each time?", "Why does it fall downward here?", "What made the splash rise?"]
const STEPS := [
	["Choose the first moment.", "Choose what comes next.", "Choose the last moment."],
	["Place the drop at the first beat.", "Place the drop at the second beat.", "Place the drop at the third beat."],
	["Start where the drop leaves the seam.", "Mark where it reaches the water."],
	["Mark where the drop hits the water.", "Mark how high one little drop rises.", "Mark where that little drop lands."],
]
const HELP_TEXT := [
	"Choose a water bead, then click a frame or press Enter.",
	"Click a point, or press Enter and move with the arrows.",
	"Click the release point, then the point at the water.",
	"Click each point, or move it with the arrows and press Enter.",
]
const REVIEW_TEXT := [
	"Which bead was still touching the seam?",
	"Watch how far the drop moves after the second beat.",
	"Follow the drop after it leaves the slanted copper.",
	"Follow the little splash back to the water.",
]
const WATCH := Rect2(308, 717, 420, 37)
const COMPARE := Rect2(889, 729, 421, 40)
const HELP := Rect2(1408, 129, 51, 44)
const CIRCLE := Rect2(331, 766, 430, 37)
const PLOT := Rect2(969, 303, 478, 302)
const AIR_PLOT := Rect2(969, 276, 478, 302)
const INK := Color("493628")
const TRACE := Color("578393")
const WATERLINE := 0.66

var panel := Control.new()
var drawing := Node2D.new()
var selected := 0
var editing := false
var dragging := false
var cursor := Vector2(0.5, 0.5)
var edit_index := -1
var tile := 0
var feedback := ""
var help_visible := false
var idle_left := 7.0
var replay := -1.0
var replay_beat := -1
var handwriting := Type.HANDWRITING
var reveal: Tween
@onready var state := get_node("/root/PrologueState")
@onready var settings := get_node("/root/GameSettings")


func _ready() -> void:
	layer = 32
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.size = Vector2(1672, 941)
	add_child(panel)
	panel.add_child(drawing)
	drawing.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	drawing.draw.connect(_draw_page)
	panel.hide()


static func all_done(flags: Dictionary) -> bool:
	return bool(flags.get("stacks_sketches_done", false)) or bool(flags.get("stacks_page_collected", false))


func open_page(index: int = -1) -> void:
	_choose(index if index >= 0 else int(state.flags.get("stacks_sketch_selected", 0)))
	panel.show()
	panel.modulate.a = 0.0
	if reveal != null:
		reveal.kill()
	reveal = create_tween()
	reveal.tween_property(panel, "modulate:a", 1.0, 0.24).set_delay(0.09)


func _process(delta: float) -> void:
	if not panel.visible:
		return
	if idle_left > 0.0:
		idle_left -= delta
		if idle_left <= 0.0 and settings.hints_enabled and _seen() and not _full():
			_show_help()
	if replay >= 0.0 and replay < 1.8:
		replay += delta
		if selected == 1:
			var beat := mini(2, floori(replay / 0.38))
			if beat != replay_beat:
				replay_beat = beat
				get_parent()._play_effect(BEAT, -24.0)
		drawing.queue_redraw()


func cell_rect(index: int) -> Rect2:
	return Rect2(347, 205 + index * 104, 414, 91)


func ink_rect(index: int) -> Rect2:
	return AIR_PLOT if index in [1, 2] else PLOT


func marks(index: int, ghost := false) -> Array:
	var value: Variant = JSON.parse_string(String(state.flags.get("stacks_sketch_%d%s" % [index, "_ghost" if ghost else ""], "[]")))
	return value if value is Array else []


func _save() -> void:
	state.flags["stacks_sketch_selected"] = selected
	state.save_checkpoint(get_parent().scene_file_path)
	drawing.queue_redraw()


func _choose(index: int) -> void:
	selected = posmod(index, 4)
	editing = false
	dragging = false
	replay = -1.0
	feedback = ""
	help_visible = false
	idle_left = 7.0
	state.flags["stacks_sketch_selected"] = selected
	drawing.queue_redraw()


func handle_event(event: InputEvent) -> bool:
	if event.is_action_pressed("ui_cancel"):
		if editing:
			editing = false
			dragging = false
			drawing.queue_redraw()
		else:
			_close()
		return true
	if event.is_action_pressed("toggle_journal"):
		_close()
		return true
	if event.is_action_pressed("request_hint"):
		_show_help()
		return true
	if event is InputEventKey and event.pressed:
		if event.unicode == 63 or event.keycode == KEY_QUESTION:
			_show_help()
			return true
		_handle_key(event)
		drawing.queue_redraw()
		return true
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press(event.position)
		elif dragging:
			dragging = false
			if selected != 0 or PLOT.has_point(event.position):
				_point_at(event.position)
				_place()
		drawing.queue_redraw()
		return true
	if event is InputEventMouseMotion and dragging:
		_point_at(event.position)
		drawing.queue_redraw()
		return true
	return false


func _handle_key(event: InputEventKey) -> void:
	if event.keycode == KEY_R:
		_revise()
	elif event.keycode == KEY_O:
		_watch()
	elif event.keycode == KEY_B:
		_compare()
	elif event.keycode == KEY_C:
		_circle()
	elif event.is_action_pressed("interact") or event.is_action_pressed("advance_dialogue"):
		if editing:
			_place()
		elif _full():
			_compare()
		else:
			_begin_mark()
	else:
		var dir := Vector2(int(event.is_action_pressed("move_right")) - int(event.is_action_pressed("move_left")), int(event.is_action_pressed("move_down")) - int(event.is_action_pressed("move_up")))
		if dir.is_zero_approx():
			return
		if not editing:
			if not is_zero_approx(dir.x):
				_choose(selected + int(dir.x))
		elif selected == 0:
			tile = posmod(tile + int(dir.x + dir.y), 3)
		else:
			if selected == 1:
				dir.x = 0
			cursor = (cursor + dir * 0.06).clamp(Vector2.ZERO, Vector2.ONE)


func _press(at: Vector2) -> void:
	if WATCH.has_point(at):
		_watch()
	elif COMPARE.has_point(at):
		if editing:
			_place()
		elif _full():
			_compare()
		else:
			_begin_mark()
	elif HELP.has_point(at):
		_show_help()
	elif CIRCLE.has_point(at):
		_circle()
	elif selected == 0 and _seen() and Rect2(322, 628, 422, 78).has_point(at):
		if not editing:
			_begin_mark(_next_edit())
		tile = clampi(int((at.x - 322.0) / 140.0), 0, 2)
		dragging = editing
	elif ink_rect(selected).grow(24).has_point(at):
		var slot := _mark_at(at)
		if not editing or (slot >= 0 and selected != 0):
			_begin_mark(slot)
		if editing:
			_point_at(at)
			dragging = true
	else:
		for index in 4:
			if cell_rect(index).has_point(at):
				_choose(index)
				return


func _mark_at(at: Vector2) -> int:
	var points := marks(selected)
	if selected == 0:
		var slot := clampi(int((at.x - PLOT.position.x) / (PLOT.size.x / 3.0)), 0, 2)
		return slot if slot < points.size() else -1
	for index in points.size():
		if _screen_point(points[index]).distance_to(at) < 28.0:
			return index
	return -1


func _point_at(at: Vector2) -> void:
	if selected == 0:
		var slot := clampi(int((at.x - PLOT.position.x) / (PLOT.size.x / 3.0)), 0, 2)
		edit_index = mini(slot, marks(selected).size())
		return
	var field := ink_rect(selected)
	cursor = ((at - field.position) / field.size).clamp(Vector2.ZERO, Vector2.ONE)
	if selected == 1:
		cursor.x = 0.5


func _watch() -> void:
	editing = false
	dragging = false
	panel.hide()
	watch_requested.emit([0, 1, 1, 2][selected])


func _close() -> void:
	panel.hide()
	closed.emit()


func _show_help() -> void:
	help_visible = true
	if not _seen():
		feedback = "Watch this part of the drop, then come back to the page."
	elif _full() and not editing:
		feedback = "Compare again, or press R to move a mark." if _valid(selected, marks(selected)) else REVIEW_TEXT[selected]
	else:
		feedback = HELP_TEXT[selected]
	drawing.queue_redraw()


func _circle() -> void:
	if all_done(state.flags):
		state.flags["stacks_favorite_question"] = selected
		_save()


func _seen() -> bool:
	return bool(state.flags.get("stacks_observed_" + OBS[selected], false))


func _full() -> bool:
	return marks(selected).size() >= STEPS[selected].size()


func _begin_mark(replace: int = -1) -> void:
	if not _seen():
		feedback = "Watch this moment before adding a mark."
		return
	var points := marks(selected)
	if replace < 0 and _full():
		feedback = "Pick a mark or press R to move it."
		return
	edit_index = replace if replace >= 0 else points.size()
	cursor = Vector2(points[edit_index][0], points[edit_index][1]) if edit_index < points.size() else Vector2(0.5, 0.5)
	tile = _seam_slots(points)[edit_index] if edit_index < points.size() and selected == 0 else 0
	if replace < 0 and selected == 2:
		cursor.y = 0.10 if edit_index == 0 else 0.87
	if replace < 0 and selected == 3 and edit_index != 1:
		cursor.y = WATERLINE
	editing = true
	help_visible = false
	feedback = ""
	idle_left = 7.0


func _next_edit() -> int:
	var points := marks(selected)
	if not _full():
		return points.size()
	if editing:
		return posmod(edit_index + 1, points.size())
	return 1 if selected == 1 else 0


func _revise() -> void:
	_begin_mark(_next_edit())


func _seam_slots(points: Array, ghost: bool = false) -> Array:
	var key := "stacks_seam_tiles_ghost" if ghost else "stacks_seam_tiles"
	var stored: Variant = JSON.parse_string(String(state.flags.get(key, "[]")))
	if stored is Array and stored.size() == points.size():
		return stored
	var slots := []
	for index in points.size():
		slots.append(2 if float(points[index][1]) >= 0.3 else mini(index, 1))
	return slots


func _valid(index: int, points: Array) -> bool:
	if points.size() != STEPS[index].size():
		return false
	var a := Vector2(points[0][0], points[0][1])
	var b := Vector2(points[1][0], points[1][1])
	if index == 2:
		return b.y - a.y >= 0.32 and absf(b.x - a.x) <= 0.24
	var c := Vector2(points[2][0], points[2][1])
	match index:
		0:
			var slots := _seam_slots(points)
			return int(slots[0]) == 0 and int(slots[1]) == 1 and int(slots[2]) == 2
		1: return b.y - a.y >= 0.05 and c.y - b.y - (b.y - a.y) >= 0.025
		3:
			var rises_and_falls := a.y - b.y >= 0.10 and c.y - b.y >= 0.10
			if not state.flags.get("stacks_splash_waterline", false):
				return rises_and_falls and absf(a.y - c.y) < 0.31
			var on_water := absf(a.y - WATERLINE) <= 0.075 and absf(c.y - WATERLINE) <= 0.075
			var in_bucket := absf(a.x - 0.5) <= 0.38 and absf(c.x - 0.5) <= 0.38
			return rises_and_falls and on_water and in_bucket and absf(c.x - a.x) >= 0.045
	return false


func _place() -> void:
	var points := marks(selected)
	var original := points.duplicate(true)
	var value: Array = [cursor.x, cursor.y]
	var original_slots: Array
	if selected == 0:
		var slots := _seam_slots(points).duplicate()
		original_slots = slots.duplicate()
		value = [[0.16, 0.13], [0.5, 0.13], [0.84, 0.7]][tile]
		for i in points.size():
			if i != edit_index and int(slots[i]) == tile:
				if edit_index >= points.size():
					feedback = "That moment is already in a frame. Choose another bead."
					return
				points[i] = points[edit_index]
				slots[i] = slots[edit_index]
				break
		if edit_index < slots.size():
			slots[edit_index] = tile
		else:
			slots.append(tile)
		state.flags["stacks_seam_tiles"] = JSON.stringify(slots)
	if edit_index < points.size():
		points[edit_index] = value
	else:
		points.append(value)
	editing = false
	if original.size() == STEPS[selected].size() and original != points and marks(selected, true).is_empty():
		state.flags["stacks_sketch_%d_ghost" % selected] = JSON.stringify(original)
		if selected == 0:
			state.flags["stacks_seam_tiles_ghost"] = JSON.stringify(original_slots)
	state.flags["stacks_sketch_%d" % selected] = JSON.stringify(points)
	if selected == 3:
		state.flags["stacks_splash_waterline"] = true
	replay = -1.0
	feedback = ""
	get_parent()._play_effect(get_parent().PENCIL_SOUND, -12)
	if _full():
		_compare()
	_save()


func _compare() -> void:
	if not _seen():
		_show_help()
		return
	if not _full():
		feedback = "Finish placing these marks, then compare with the drop."
		drawing.queue_redraw()
		return
	editing = false
	dragging = false
	help_visible = false
	replay = 0.0
	replay_beat = -1
	feedback = "Matches this drop." if _valid(selected, marks(selected)) else REVIEW_TEXT[selected]
	if not all_done(state.flags):
		for index in 4:
			if not _valid(index, marks(index)):
				drawing.queue_redraw()
				return
		state.flags["stacks_sketches_done"] = true
		_save()
		completed.emit()
	drawing.queue_redraw()


func _evidence() -> Array:
	var leak: Node = get_parent().leak
	match selected:
		0: return [[0.16, 0.13], [0.5, 0.13], [0.84, 0.7]]
		1:
			var points := []
			for fraction: float in leak.TRACE_FRACTIONS:
				var at: Vector2 = leak.fall_position(fraction, leak.GROW_SECONDS)
				points.append([0.5, inverse_lerp(leak.SEAM.y, leak.BUCKET_WATER_Y, at.y)])
			return points
		2: return [[0.5, 0.035], [0.5, 0.95]]
		3:
			var marks_here := marks(3)
			var side := -1.0 if marks_here.size() >= 2 and float(marks_here[1][0]) < float(marks_here[0][0]) else 1.0
			var particle := Vector2(-33, 26) if side < 0.0 else Vector2(19, 39)
			var peak: Vector2 = leak.splash_offset(particle, 0.5)
			var landing: Vector2 = leak.splash_offset(particle, 1.0)
			var impact := Vector2(0.5, WATERLINE)
			return [[impact.x, impact.y], [impact.x + peak.x / 160.0, impact.y + peak.y / 130.0], [impact.x + landing.x / 160.0, impact.y + landing.y / 130.0]]
	return []


func _text(at: Vector2, words: String, size: int = 21, color: Color = INK, hand: bool = false) -> void:
	drawing.draw_string(handwriting if hand else Type.CONTROLS, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func _screen_point(mark: Array) -> Vector2:
	var field := ink_rect(selected)
	return field.position + Vector2(float(mark[0]), float(mark[1])) * field.size


func _draw_marks(points: Array, mark_layer := MarkLayer.PENCIL) -> void:
	var color: Color = [INK, Color(INK, 0.23), Color(TRACE, 0.68)][mark_layer]
	var has_splash_curve := selected == 3 and points.size() == 3
	if has_splash_curve:
		var a := _screen_point(points[0])
		var b := _screen_point(points[1])
		var c := _screen_point(points[2])
		var handle := 2.0 * b - (a + c) * 0.5
		var arc := PackedVector2Array()
		for i in range(17):
			var t := i / 16.0
			arc.append(a.lerp(handle, t).lerp(handle.lerp(c, t), t))
		drawing.draw_polyline(arc, color, 3.0, true)
		if mark_layer == MarkLayer.PENCIL:
			for index: int in [4, 14]:
				var tangent := arc[index + 1] - arc[index - 1]
				_draw_arrowhead(arc[index], tangent, minf(15.0, tangent.length()))
	var previous := Vector2.ZERO
	var slots := _seam_slots(points, mark_layer == MarkLayer.REVISION) if selected == 0 else []
	for index in points.size():
		var at := _screen_point(points[index])
		if selected == 0:
			var piece := clampi(int(slots[index]), 0, 2)
			at = Vector2(PLOT.position.x + (index + 0.5) * PLOT.size.x / 3.0, 413.0 + (74.0 if piece == 2 else 0.0))
			Art.bead(drawing, at, [8.0, 15.0, 11.0][piece], color)
		else:
			if selected >= 2 and index > 0 and not has_splash_curve:
				drawing.draw_line(previous, at, color, 3.0, true)
				if mark_layer == MarkLayer.PENCIL:
					var heading := at - previous
					_draw_arrowhead(previous.lerp(at, 0.62), heading, minf(17.0, heading.length() * 0.24))
			Art.bead(drawing, at, 8 if selected != 3 or index == 0 else 5, color)
			if selected == 1:
				_text(at + Vector2(17, 5), str(index + 1), 17, color)
		previous = at


func _draw_arrowhead(tip: Vector2, heading: Vector2, size: float) -> void:
	if size < 5.0:
		return
	var back := -heading.normalized() * size
	var wing := back.orthogonal() * 0.58
	drawing.draw_polyline(PackedVector2Array([tip + back + wing, tip, tip + back - wing]), INK, 3.0, true)


func _draw_compare() -> void:
	var count := mini(STEPS[selected].size(), floori(replay / 0.38) + 1)
	var points := _evidence()
	if selected == 0:
		# Lift the live sequence over the frames; the player's pieces stay on paper.
		for i in count:
			Art.bead(drawing, Vector2(PLOT.position.x + (i + 0.5) * PLOT.size.x / 3.0, 292), [8.0, 15.0, 11.0][i], TRACE)
	else:
		_draw_marks(points.slice(0, count), MarkLayer.REPLAY)
	if selected == 1 and count == 3:
		for i in 2:
			var a := _screen_point(points[i]) - Vector2(47, 0)
			var b := _screen_point(points[i + 1]) - Vector2(47, 0)
			drawing.draw_polyline(PackedVector2Array([a + Vector2(9, 0), a, b, b + Vector2(9, 0)]), TRACE, 2.5, true)
	elif selected == 3 and count >= 1:
		var impact := _screen_point(points[0])
		for i in 2:
			drawing.draw_ellipse(impact, 22 + 14 * i, 7 + 5 * i, Color(TRACE, 0.6), false, 2, true)
	_draw_replay_motion(points)


func _draw_replay_motion(points: Array) -> void:
	var leak: Node = get_parent().leak
	if selected == 1 and replay < 0.8:
		var phase := lerpf(leak.TRACE_FRACTIONS[0], leak.TRACE_FRACTIONS[2], replay / 0.76)
		var fall: Vector2 = leak.fall_position(phase, leak.GROW_SECONDS)
		var y := inverse_lerp(leak.SEAM.y, leak.BUCKET_WATER_Y, fall.y)
		Art.bead(drawing, _screen_point([0.5, y]) - Vector2(21, 0), 7, TRACE)
	elif selected == 2 and replay < 0.85:
		var fall: Vector2 = leak.fall_position(replay / 0.90, leak.GROW_SECONDS)
		var y := inverse_lerp(leak.SEAM.y, leak.BUCKET_WATER_Y, fall.y)
		Art.bead(drawing, _screen_point([0.5, clampf(y, 0.0, 0.95)]) - Vector2(16, 0), 8, TRACE)
	elif selected == 3 and replay < 1.03:
		var impact := _screen_point(points[0])
		var phase := clampf((replay - 0.15) / 0.85, 0.0, 1.0)
		var particle := Vector2(-33, 26) if float(points[2][0]) < 0.5 else Vector2(19, 39)
		var motion: Vector2 = leak.splash_offset(particle, phase)
		Art.bead(drawing, impact + motion * PLOT.size / Vector2(160, 130), 6, TRACE)


func _draw_page() -> void:
	drawing.draw_rect(Rect2(0, 0, 1672, 941), Color(0.10, 0.09, 0.16, 0.70))
	drawing.draw_texture_rect(BOOK, Rect2(0, 0, 1672, 941), false)
	_text(Vector2(308, 143), "Rainy evening", 41, INK, true)
	for index in 4:
		var area := cell_rect(index)
		if index == selected:
			drawing.draw_rect(area, Color(0.91, 0.70, 0.43, 0.52))
		drawing.draw_line(area.position + Vector2(0, 85), area.position + Vector2(405, 85), Color("c8a582"), 1.3, true)
		_text(area.position + Vector2(14, 35), TITLES[index], 25, INK, true)
		var picked := int(state.flags.get("stacks_favorite_question", -1)) == index
		var status: String = QUESTIONS[index] if _valid(index, marks(index)) else ("Ready to sketch" if state.flags.get("stacks_observed_" + OBS[index], false) else "Watch this part of the drop")
		_text(area.position + Vector2(15, 65), status, 18)
		if picked:
			drawing.draw_circle(area.position + Vector2(390, 30), 10, INK, false, 2, true)
	if selected == 0 and _seen():
		for i in 3:
			var at := Vector2(322 + 140 * i, 628)
			var tray := Rect2(at, Vector2(125, 67))
			drawing.draw_rect(tray, Color("f3d8ab") if editing and i == tile else Color("ead0a9"))
			if help_visible and i == 0:
				drawing.draw_rect(tray, Color("ad794d"), false, 2)
			Art.bead(drawing, at + Vector2(63, 33), [9.0, 16.0, 12.0][i], INK)
			if i < 2:
				drawing.draw_line(at + Vector2(37, 13), at + Vector2(88, 13), Color("aa7756"), 3.2, true)
	_text(WATCH.position + Vector2(6, 26), "O  Watch again", 21)
	if all_done(state.flags):
		_text(CIRCLE.position + Vector2(6, 26), "C  Circle this question", 20)

	_text(Vector2(924, 154), TITLES[selected], 40, INK, true)
	_text(HELP.position + Vector2(12, 29), "?", 28, INK, true)
	var vignette := Rect2(966, 193, 483, 490) if selected == 0 else Rect2(910, 193, 609, 490)
	Art.draw(drawing, selected, vignette)
	_draw_marks(marks(selected, true), MarkLayer.REVISION)
	_draw_marks(marks(selected))
	if replay >= 0.0:
		_draw_compare()
	if editing:
		var at := _screen_point([cursor.x, cursor.y])
		if selected == 0:
			at = Vector2(PLOT.position.x + (edit_index + 0.5) * PLOT.size.x / 3.0, 413.0)
		drawing.draw_circle(at, 17, Color("ad794d"), false, 2.4, true)
	if help_visible and selected == 3 and _seen():
		var at := _screen_point([0.5, WATERLINE])
		drawing.draw_ellipse(at, PLOT.size.x * 0.38, 13, Color(TRACE, 0.65), false, 2.2, true)
	elif help_visible and selected in [1, 2] and _seen() and not _full():
		drawing.draw_rect(ink_rect(selected), Color(0.65, 0.46, 0.3, 0.5), false, 2.2, true)
	var step := clampi(edit_index if editing else marks(selected).size(), 0, STEPS[selected].size() - 1)
	var prompt: String = feedback if not feedback.is_empty() else (STEPS[selected][step] if _seen() else "Watch this part of the drop first.")
	if feedback.is_empty() and _full() and not editing:
		prompt = "Your marks are saved on this page."
	_text(Vector2(928, 713), prompt, 19)
	_text(COMPARE.position + Vector2(40, 27), "B / Enter  Compare with the drop" if _full() and not editing else "%s / Enter  Place   ·   R  Move a mark" % settings.key_label("interact"), 21)
	var tip := "%s / ?  Help    ·    ← / →  Turn page    ·    Esc / %s  Close" % [settings.key_label("request_hint"), settings.key_label("toggle_journal")]
	_text(Vector2(929, 934), tip, Type.fit(Type.CONTROLS, tip, 709.0, Type.RETURN_SIZE), Color.WHITE)

