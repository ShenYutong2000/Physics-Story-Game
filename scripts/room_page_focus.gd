extends CanvasLayer
## A movable leaf over its surviving stub, followed by two readable records.
signal dismissed
signal match_requested
signal index_viewed
signal marks_viewed
signal mark_selected(index: int)

const Type := preload("res://scripts/prologue_typography.gd")

const BOOK := preload("res://prologue-asset-pack-v1/props/hall-notebook-front.png")
const TORN_LEAF := preload("res://prologue-asset-pack-v1/props/room-torn-leaf.png")
const INDEX_CASTLE := preload("res://prologue-asset-pack-v1/props/room-index-castle.png")
const DAWN_DESK := preload("res://prologue-asset-pack-v1/props/room-packing-dawn.png")
const PACK_HANDS := preload("res://prologue-asset-pack-v1/props/room-packing-hands.png")
const SHOT_SIZE := Vector2(1672, 941)
const LEAF_TARGET := Vector2(1008, 105)
const LEAF_SIZE := Vector2(360, 570)
const INITIAL_OFFSET := 140.0
const TOLERANCE := 24.0
const CONFIRM := Rect2(327, 624, 464, 58)
const TABS := [Rect2(290, 917, 240, 24), Rect2(542, 917, 275, 24), Rect2(830, 917, 280, 24)]
const FOOTER_FONT_SIZE := Type.RETURN_SIZE
const PAGE_TITLES := ["The torn leaf", "Old travel index", "Tonight's marks"]
const SKETCH_TITLES := ["At the seam", "In the air", "Toward the floor", "At the water"]
const INK := Color("493025")
const PENCIL := Color("614435")
const FOOTER := Color("f5dfb9")
var screen := Control.new()
var drawing := Node2D.new()
var offset_x := INITIAL_OFFSET
var matched := false
var tab := 0
var selected_mark := 0
var dragging := false
var drag_start := 0.0
var offset_start := 0.0
var feedback := ""
var packing := false
var pack_progress := 0.0
var reveal: Tween
var handwriting := Type.HANDWRITING
@onready var state := get_node("/root/PrologueState")
@onready var settings := get_node("/root/GameSettings")


func _ready() -> void:
	layer = 32
	screen.size = SHOT_SIZE
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(screen)
	screen.add_child(drawing)
	drawing.draw.connect(_draw_view)
	screen.hide()


func open_view(done: bool) -> void:
	packing = false
	matched = done
	offset_x = float(state.flags.get("room_alignment_x", 0.0)) if done else INITIAL_OFFSET
	tab = 0
	dragging = false
	feedback = ""
	_show_spread()


func close_view() -> void:
	dragging = false
	packing = false
	if reveal != null:
		reveal.kill()
	screen.hide()
	dismissed.emit()


func open_pack() -> void:
	packing = true
	pack_progress = 0.0
	_show_spread()


func _show_spread() -> void:
	if reveal != null:
		reveal.kill()
	screen.modulate.a = 0.0
	screen.show()
	drawing.queue_redraw()
	reveal = create_tween().set_trans(Tween.TRANS_SINE)
	reveal.tween_property(screen, "modulate:a", 1.0, 0.24).set_delay(0.10)


func set_pack_progress(value: float) -> void:
	pack_progress = value
	drawing.queue_redraw()


func leaf_rect() -> Rect2:
	return Rect2(LEAF_TARGET + Vector2(offset_x, 0), LEAF_SIZE)


func _select_tab(index: int) -> void:
	if index == 2 and not matched:
		feedback = "Match the torn leaf before comparing the new marks."
		drawing.queue_redraw()
		return
	tab = clampi(index, 0, 2)
	dragging = false
	feedback = ""
	if tab == 1:
		index_viewed.emit()
	if tab == 2:
		marks_viewed.emit()
		mark_selected.emit(selected_mark)
	drawing.queue_redraw()


func handle_event(event: InputEvent) -> bool:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("toggle_journal"):
		close_view()
		return true
	if event is InputEventKey and event.pressed:
		if not matched and event.keycode == KEY_TAB:
			_select_tab(1 if tab == 0 else 0)
		elif matched and (event.is_action_pressed("move_left") or event.is_action_pressed("move_right")):
			_select_tab(tab + (-1 if event.is_action_pressed("move_left") else 1))
		elif tab == 0:
			if event.is_action_pressed("move_left") and not matched:
				offset_x = maxf(-180, offset_x - 12)
			elif event.is_action_pressed("move_right") and not matched:
				offset_x = minf(180, offset_x + 12)
			elif event.is_action_pressed("advance_dialogue"):
				_confirm()
		elif tab == 2:
			if event.is_action_pressed("advance_dialogue"):
				selected_mark = 1 - selected_mark
				mark_selected.emit(selected_mark)
		drawing.queue_redraw()
		return true
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			for index in 3:
				if TABS[index].has_point(event.position):
					_select_tab(index)
					return true
			if tab == 0 and not matched and leaf_rect().grow(25).has_point(event.position):
				dragging = true
				drag_start = event.position.x
				offset_start = offset_x
			elif CONFIRM.has_point(event.position):
				_confirm()
			elif tab == 2:
				selected_mark = 0 if event.position.x < 880 else 1
				mark_selected.emit(selected_mark)
		else:
			dragging = false
		drawing.queue_redraw()
		return true
	if event is InputEventMouseMotion and dragging:
		offset_x = clampf(offset_start + event.position.x - drag_start, -180, 180)
		drawing.queue_redraw()
		return true
	return false


func _confirm() -> void:
	if matched or tab != 0:
		return
	if absf(offset_x) > TOLERANCE:
		feedback = "Look at the torn edge and the two binding holes."
		drawing.queue_redraw()
		return
	match_requested.emit()


func set_matched() -> void:
	matched = true
	dragging = false
	feedback = ""
	drawing.queue_redraw()


func _text(at: Vector2, text: String, size: int = 22, color: Color = INK) -> void:
	drawing.draw_string(Type.CONTROLS, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, color)


func _ink(at: Vector2, text: String, size: int) -> void:
	drawing.draw_string(handwriting, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, INK)


func _heading(at: Vector2, text: String, width: float) -> void:
	_ink(at, text, Type.fit(Type.HANDWRITING, text, width, 40))
	var line := PackedVector2Array([at + Vector2(-6, 21), at + Vector2(width * 0.52, 15), at + Vector2(width, 19)])
	drawing.draw_polyline(line, INK, 3.0, true)


func _draw_view() -> void:
	if packing:
		_draw_pack()
		return
	drawing.draw_rect(Rect2(0, 0, 1672, 941), Color("282437"))
	drawing.draw_texture(BOOK, Vector2.ZERO)
	match tab:
		0:
			_draw_alignment()
		1:
			_draw_index()
		2:
			_draw_comparison()
	_draw_footer()


func _draw_footer() -> void:
	for index in TABS.size():
		var target: Rect2 = TABS[index]
		var baseline := target.position + Vector2(19, 17)
		_text(baseline, PAGE_TITLES[index], FOOTER_FONT_SIZE, Color.WHITE if index == tab else Color("dec4a3"))
		if index == tab:
			var width := Type.CONTROLS.get_string_size(PAGE_TITLES[index], HORIZONTAL_ALIGNMENT_LEFT, -1, FOOTER_FONT_SIZE).x
			drawing.draw_line(baseline + Vector2(1, 4), baseline + Vector2(width, 4), FOOTER, 2, true)
	var navigation := "← / →  Turn page" if matched else "Tab  Check index"
	_text(Vector2(1126, 934), "%s    ·    Esc / %s  Close" % [navigation, settings.key_label("toggle_journal")], FOOTER_FONT_SIZE, FOOTER)


func _draw_leaf(rect: Rect2) -> void:
	drawing.draw_texture_rect(TORN_LEAF, Rect2(rect.position + Vector2(3, 7), rect.size), false, Color(0.27, 0.13, 0.08, 0.22))
	drawing.draw_texture_rect(TORN_LEAF, rect, false)


func _draw_alignment() -> void:
	_heading(Vector2(338, 126), "Match the torn edge", 442.0)
	# Trace the surviving part of the tear against the source leaf's silhouette.
	var edge := PackedVector2Array([Vector2(885, 393), Vector2(929, 393), Vector2(966, 404)])
	for point: Vector2 in [Vector2(100, 790), Vector2(93, 850), Vector2(112, 910), Vector2(104, 970), Vector2(112, 1000), Vector2(100, 1060), Vector2(88, 1120), Vector2(54, 1180), Vector2(66, 1240), Vector2(76, 1300), Vector2(48, 1360), Vector2(80, 1420), Vector2(78, 1480)]:
		edge.append(LEAF_TARGET + point / Vector2(1024.0, 1536.0) * LEAF_SIZE)
	edge.append_array(PackedVector2Array([Vector2(976, 674), Vector2(953, 690), Vector2(917, 700), Vector2(883, 731)]))
	drawing.draw_colored_polygon(edge, Color("efd09a"))
	drawing.draw_polyline(edge, Color("875b3b"), 2.4, true)
	drawing.draw_line(Vector2(936, 153), Vector2(938, 394), Color("b68b60"), 2.2, true)
	for y in [245.0, 342.0]:
		drawing.draw_circle(Vector2(913, y + 2), 13.2, Color("b58458"), true, -1, true)
		drawing.draw_circle(Vector2(914, y), 10.0, Color("614232"), true, -1, true)
	_draw_leaf(leaf_rect())
	if matched:
		_ink(Vector2(339, 269), "The torn edges fit.", 34)
	else:
		_text(Vector2(338, 605), "← / →  Move leaf   ·   Drag the paper", 24, PENCIL)
		_text(CONFIRM.position + Vector2(10, 35), "Enter / Click  Confirm the fit", 25)
		drawing.draw_line(CONFIRM.position + Vector2(10, 42), CONFIRM.position + Vector2(351, 42), Color("ac7c4d"), 1.8, true)
	if not feedback.is_empty():
		_text(Vector2(338, 710), feedback, 21)


func _draw_index() -> void:
	_heading(Vector2(968, 124), "Old travel index", 469.0)
	_ink(Vector2(968, 261), "Observatory Castle", 45)
	_ink(Vector2(975, 353), "Service visit · noted", 37)
	var visit := Vector2(970, 445)
	_ink(visit, "Return visit · pending", 37)
	var prefix_width := handwriting.get_string_size("Return visit · ", HORIZONTAL_ALIGNMENT_LEFT, -1, 37).x
	var word_width := handwriting.get_string_size("pending", HORIZONTAL_ALIGNMENT_LEFT, -1, 37).x
	var center := visit + Vector2(prefix_width + word_width * 0.54, -12)
	drawing.draw_set_transform(center, -0.12)
	var oval := PackedVector2Array()
	for segment in 49:
		oval.append(Vector2.from_angle(segment * TAU / 48.0) * Vector2(word_width * 0.6, 34))
	drawing.draw_polyline(oval, INK, 2.6, true)
	drawing.draw_set_transform(Vector2.ZERO)
	drawing.draw_texture_rect_region(INDEX_CASTLE, Rect2(1095, 485, 435, 221), Rect2(590, 174, 965, 493))
	if not feedback.is_empty():
		_text(Vector2(340, 713), feedback, 21)


func _draw_comparison() -> void:
	_draw_leaf(Rect2(335, 96, 405, 593))
	_heading(Vector2(974, 118), "Tonight's marks", 465.0)
	drawing.draw_line(Vector2(950, 413), Vector2(1499, 417), PENCIL, 2.2, true)
	drawing.draw_line(Vector2(1221, 156), Vector2(1226, 680), PENCIL, 2.2, true)
	var has_marks := false
	for index in 4:
		var origin := Vector2(964 + (index % 2) * 275, 165 + floori(index / 2.0) * 263)
		_ink(origin + Vector2(4, 25), SKETCH_TITLES[index], 22)
		var plot := Rect2(origin + Vector2(22, 49), Vector2(203, 169))
		if index == 0:
			drawing.draw_line(plot.position - Vector2(4, 8), plot.position + Vector2(208, -8), Color("ac8458"), 1.6, true)
		for ghost in [true, false]:
			var data: Variant = JSON.parse_string(String(state.flags.get("stacks_sketch_%d%s" % [index, "_ghost" if ghost else ""], "[]")))
			if data is Array and _draw_sketch(index, data, plot, Color(INK, 0.22) if ghost else INK):
				has_marks = true
	if not has_marks:
		_text(Vector2(968, 715), "No drawn marks in this earlier record.", 22)
	var emphasis := Vector2(363 if selected_mark == 0 else 972, 694)
	drawing.draw_line(emphasis, emphasis + Vector2(102, 0), Color("987249"), 2, true)
	_text(Vector2(339, 730), "Enter or click a page to compare", 22)


func _draw_sketch(index: int, data: Array, plot: Rect2, ink: Color) -> bool:
	var previous := Vector2.ZERO
	var step := 0
	for item in data:
		if not item is Array or item.size() != 2:
			continue
		if not (item[0] is float or item[0] is int) or not (item[1] is float or item[1] is int):
			continue
		var point := plot.position + Vector2(float(item[0]), float(item[1])).clamp(Vector2.ZERO, Vector2.ONE) * plot.size
		if index >= 2 and step > 0:
			drawing.draw_line(previous, point, ink, 3, true)
			if index == 2 and not point.is_equal_approx(previous):
				var back := (previous - point).normalized() * 17
				drawing.draw_polyline(PackedVector2Array([point + back.rotated(-0.47), point, point + back.rotated(0.47)]), ink, 3, true)
		if index != 2:
			var radius := 6.5 + step * 2.7 if index == 0 else 7.3
			var filled := index != 0
			drawing.draw_circle(point, radius, ink, filled, -1.0 if filled else 2.2, true)
		previous = point
		step += 1
	return step > 0


func _draw_pack() -> void:
	drawing.draw_texture(DAWN_DESK, Vector2.ZERO)
	var fold := smoothstep(0.08, 0.43, pack_progress)
	var carry := smoothstep(0.36, 0.88, pack_progress)
	var tuck := smoothstep(0.78, 1.0, pack_progress)
	if fold > 0.0:
		var center := Vector2(676, 555).lerp(Vector2(1333, 461), carry)
		var scale := lerpf(1.0, 0.68, carry)
		drawing.draw_set_transform(center + Vector2(0, 108 * tuck), lerpf(-0.23, 0.16, carry), Vector2.ONE * scale)
		_draw_closed_book(fold)
		drawing.draw_set_transform(Vector2.ZERO)
	if fold < 1.0:
		var rest := Rect2(Vector2(-142 * fold, 74 + 178 * fold), Vector2.ONE * 995)
		drawing.draw_texture_rect(PACK_HANDS, rest, false, Color(1, 1, 1, 1.0 - fold))
	if carry > 0.52:
		_draw_bag_front()


func _draw_closed_book(alpha: float) -> void:
	var cover := PackedVector2Array([Vector2(-245, -176), Vector2(220, -164), Vector2(231, 143), Vector2(-223, 170)])
	var pages := PackedVector2Array([cover[0] + Vector2(0, 17), cover[1] + Vector2(0, 18), cover[2] + Vector2(0, 30), cover[3] + Vector2(0, 30)])
	drawing.draw_colored_polygon(pages, Color(Color("e1bb86"), alpha))
	drawing.draw_colored_polygon(cover, Color(Color("84323e"), alpha))
	cover.append(cover[0])
	drawing.draw_polyline(cover, Color(Color("3f2227"), alpha), 9, true)
	var border := PackedVector2Array()
	for corner in cover:
		border.append(corner * 0.9)
	drawing.draw_polyline(border, Color(Color("cd944a"), alpha), 3.5, true)


func _draw_bag_front() -> void:
	# The book passes behind the lip while the existing world sprite owns the final buckle state.
	var rim := PackedVector2Array([Vector2(1087, 353), Vector2(1120, 380), Vector2(1182, 399), Vector2(1280, 415), Vector2(1400, 438), Vector2(1504, 448), Vector2(1591, 420), Vector2(1672, 381), Vector2(1672, 941), Vector2(1060, 941)])
	var uv := PackedVector2Array()
	var colors := PackedColorArray()
	for point in rim:
		uv.append(point / SHOT_SIZE)
		colors.append(Color.WHITE)
	drawing.draw_polygon(rim, colors, uv, DAWN_DESK)

