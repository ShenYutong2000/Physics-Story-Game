extends CanvasLayer
## Personal checklist and notebook records. The wall notice has a separate entrance.

const Type := preload("res://scripts/prologue_typography.gd")

signal opened
signal unfolding
signal unfolded
signal dismissed

const SLIP_HOME := Vector2(881, 314)
const SLIP_SIZE := Vector2(585, 236)
const CHECKLIST_HOME := Vector2(878, 174)
const CHECKLIST_SIZE := Vector2(615, 552)
const CHECK_START_Y := 108.0
const CHECK_SPACING := 119.0
const LIFT_SECONDS := 0.13
const TASK_NAMES := preload("res://scripts/prologue_state.gd").ROUND_NAMES

var notebook: TextureRect
var folio: Control
var cover: Node2D
var downstairs: Label
var slip: Control
var old_page: Node2D
var slip_title: Label
var pulling := false
var pull_start := Vector2.ZERO


const INK := Color("33314a")
const RED := Color("9b3547")
const GOLD := Color("f5dba6")
const GRAPHITE := Color("322120")
const OLD_GRAPHITE := Color("5c3f35")
const COVER_HINGE := Vector2(852, 104)

var screen: Control
var shade: ColorRect
var task_rows: Array[Label] = []
var emergency_title: Label
var emergency_body: Label
const PROMPT_FONT: Font = Type.CONTROLS

var page_instruction: Label
var status_label: Label
var page_kind: StringName = &"current"
var tasks := [false, false, false]
var busy := false
var _tween: Tween
var handwriting := Type.HANDWRITING
var records := preload("res://scripts/prologue_notebook_records.gd").new()
var page_index := 0
var checklist_discovered := false
@onready var settings := get_node("/root/GameSettings")


func _ready() -> void:
	layer = 31
	screen = Control.new()
	screen.size = Vector2(1672, 941)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(screen)
	shade = ColorRect.new()
	shade.size = screen.size
	shade.color = Color(0.07, 0.055, 0.05, 0.77)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(shade)
	folio = Control.new()
	folio.size = screen.size
	folio.pivot_offset = Vector2(410, 590)
	folio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(folio)
	notebook = TextureRect.new()
	notebook.texture = preload("res://prologue-asset-pack-v1/props/hall-notebook-front.png")
	notebook.stretch_mode = TextureRect.STRETCH_SCALE
	notebook.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	notebook.size = screen.size
	notebook.mouse_filter = Control.MOUSE_FILTER_IGNORE
	folio.add_child(notebook)
	old_page = Node2D.new()
	folio.add_child(old_page)
	old_page.draw.connect(_draw_earlier_rounds)
	slip = Control.new()
	slip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slip.position = SLIP_HOME
	slip.size = SLIP_SIZE
	folio.add_child(slip)
	slip_title = Label.new()
	slip_title.text = "EVENING ROUNDS"
	slip_title.position = Vector2(51, 71)
	slip_title.rotation = -0.076
	slip_title.add_theme_color_override("font_color", GRAPHITE)
	slip_title.add_theme_font_override("font", handwriting)
	slip_title.add_theme_font_size_override("font_size", 45)
	slip_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slip.add_child(slip_title)
	slip.draw.connect(_draw_slip)
	slip.resized.connect(slip.queue_redraw)
	for i in 3:
		var row := _label(Rect2(113, CHECK_START_Y - 30 + i * CHECK_SPACING, 393, 63), 27, GRAPHITE, slip)
		row.add_theme_font_override("font", handwriting)
		row.rotation = -0.046
		task_rows.append(row)
	downstairs = _label(Rect2(46, 455, 532, 54), 21, GRAPHITE, slip)
	downstairs.add_theme_font_override("font", handwriting)
	downstairs.rotation = -0.046
	downstairs.text = "Then downstairs for the evening reading."
	cover = Node2D.new()
	cover.position = COVER_HINGE
	folio.add_child(cover)
	folio.add_child(records)
	cover.z_index = 1
	cover.draw.connect(_draw_cover)
	var notice_paper := Polygon2D.new()
	notice_paper.name = "NoticePaper"
	notice_paper.color = Color("e6cba3")
	notice_paper.polygon = PackedVector2Array([Vector2(300,175), Vector2(1370,180), Vector2(1366,675), Vector2(1326,723), Vector2(307,718)])
	var wall_seams := Node2D.new()
	wall_seams.name = "NoticeWall"
	screen.add_child(wall_seams)
	wall_seams.draw.connect(func() -> void:
		for x in [180, 570, 960, 1350]:
			wall_seams.draw_line(Vector2(x, 0), Vector2(x, 941), Color(0.1, 0.10, 0.15, 0.3), 4)
	)
	screen.add_child(notice_paper)
	for at in [Vector2(330, 225), Vector2(1338, 228)]:
		var pin := Polygon2D.new()
		pin.color = Color("947452")
		var points := PackedVector2Array()
		for i in 12:
			points.append(at + Vector2(6, 0).rotated(i * TAU / 12))
		pin.polygon = points
		notice_paper.add_child(pin)
	var header := Polygon2D.new()
	header.polygon = PackedVector2Array([Vector2(300,175),Vector2(1370,180),Vector2(1369,206),Vector2(301,201)])
	header.color = Color("943d39")
	notice_paper.add_child(header)
	emergency_title = _label(Rect2(370, 253, 930, 70), 43, RED)
	emergency_title.add_theme_font_override("font", Type.ENGRAVING)
	emergency_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	emergency_body = _label(Rect2(370, 350, 930, 290), 33, INK)
	emergency_body.add_theme_font_override("font", Type.CONTROLS)
	emergency_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page_instruction = _label(Rect2(1200, 250, 400, 240), 26, Color.WHITE)
	page_instruction.add_theme_font_override("font", PROMPT_FONT)
	status_label = _label(Rect2(180, 864, 1320, 50), 25, Color.WHITE)
	status_label.z_index = 2
	status_label.add_theme_font_override("font", PROMPT_FONT)
	screen.visible = false


func open_view(door_done: bool, window_done: bool, clock_done: bool, discovered: bool = true) -> void:
	_stop_tween()
	records.collect(get_node("/root/PrologueState"))
	page_index = 0
	checklist_discovered = discovered
	tasks = [door_done, window_done, clock_done]
	page_kind = &"current" if discovered else &"tucked"
	pulling = false
	if not discovered:
		opened.emit()
	slip.position = SLIP_HOME
	slip.size = SLIP_SIZE
	busy = false
	screen.visible = true
	screen.modulate.a = 0.0
	_refresh()
	folio.scale = Vector2.ONE * 0.94
	folio.position = Vector2(0, 24)
	cover.show()
	cover.scale.x = 1.0
	_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.tween_property(screen, "modulate:a", 1.0, 0.26).set_delay(LIFT_SECONDS)
	_tween.tween_property(folio, "scale", Vector2.ONE, 0.3).set_delay(LIFT_SECONDS)
	_tween.tween_property(folio, "position", Vector2.ZERO, 0.3).set_delay(LIFT_SECONDS)
	_tween.tween_property(cover, "scale:x", 0.02, 0.24).set_delay(0.19)
	_tween.chain().tween_callback(cover.hide)


func is_raising_book() -> bool:
	return screen.visible and page_kind != &"notice" and screen.modulate.a < 0.6


func open_notice() -> void:
	_stop_tween()
	screen.visible = true
	screen.modulate.a = 0.0
	page_kind = &"notice"
	busy = false
	cover.hide()
	_refresh()
	_tween = create_tween()
	_tween.tween_property(screen, "modulate:a", 1.0, 0.3).set_delay(0.1)


func open_records(state: Node) -> void:
	var checks: Array[bool] = state.hall_task_checks()
	open_view(checks[0], checks[1], checks[2])
	if not records.pages.is_empty():
		page_index = records.pages.size()
		page_kind = &"record"
		_refresh()


func turn_page(direction: int) -> void:
	if busy or page_kind == &"notice":
		return
	var next := clampi(page_index + direction, 0, records.pages.size())
	if next == page_index:
		return
	page_index = next
	page_kind = &"record"
	if next == 0:
		page_kind = &"current" if checklist_discovered else &"tucked"
	_refresh()


func act() -> void:
	if not screen.visible or busy:
		return
	if page_kind == &"tucked":
		busy = true
		pulling = false
		unfolding.emit()
		_stop_tween()
		screen.modulate.a = 1.0
		folio.position = Vector2.ZERO
		folio.scale = Vector2.ONE
		cover.hide()
		slip_title.hide()
		_tween = create_tween().set_parallel(true)
		_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_tween.tween_property(slip, "position", CHECKLIST_HOME, 0.42)
		_tween.tween_property(slip, "size", CHECKLIST_SIZE, 0.42)
		_tween.chain().tween_callback(func() -> void:
			checklist_discovered = true
			page_kind = &"current"
			busy = false
			_refresh()
			unfolded.emit()
		)
		return


func pointer(event: InputEvent) -> bool:
	if busy:
		return false
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var point: Vector2 = folio.get_transform().affine_inverse() * event.position
		if event.pressed and page_kind == &"tucked" and slip.get_rect().has_point(point):
			pulling = true
			pull_start = event.position
			return true
		if not event.pressed and pulling:
			pulling = false
			var distance: float = event.position.distance_to(pull_start)
			if distance < 8.0 or distance >= 70.0:
				act()
			else:
				slip.position = SLIP_HOME
			return true
	if event is InputEventMouseMotion and pulling:
		slip.position = SLIP_HOME + (event.position - pull_start).limit_length(80)
		return true
	return false


func close_view() -> void:
	if not screen.visible:
		return
	_stop_tween()
	busy = false
	_tween = create_tween()
	_tween.tween_property(screen, "modulate:a", 0.0, 0.14)
	_tween.tween_callback(func() -> void:
		hide_view()
		dismissed.emit()
	)


func hide_view() -> void:
	_stop_tween()
	screen.hide()
	cover.hide()
	pulling = false


func _refresh() -> void:
	var tucked := page_kind == &"tucked"
	var notice := page_kind == &"notice"
	var checklist := page_kind == &"current"
	shade.color = Color("27283b") if notice else Color(0.045, 0.035, 0.09, 0.58)
	folio.visible = not notice
	records.visible = page_kind == &"record"
	if records.visible:
		records.show_page(page_index - 1)
	old_page.visible = tucked or checklist
	screen.get_node("NoticePaper").visible = notice
	screen.get_node("NoticeWall").visible = notice
	slip.visible = tucked or checklist
	slip_title.visible = tucked
	downstairs.visible = checklist
	slip.position = SLIP_HOME if tucked else CHECKLIST_HOME
	slip.size = SLIP_SIZE if tucked else CHECKLIST_SIZE
	slip.queue_redraw()
	old_page.queue_redraw()
	for i in 3:
		task_rows[i].visible = checklist
		task_rows[i].text = TASK_NAMES[i]
	emergency_title.visible = notice
	emergency_body.visible = notice
	emergency_title.text = "EMERGENCY"
	emergency_body.text = "If the upper needle crosses the red line:\nCompare it with the last pencil mark.\nFollow the procedure plate inside the machine room.\n\nIf it keeps rising, isolate the local drive.\nKeep the upper lift out of use."
	emergency_title.add_theme_color_override("font_color", Color("903d38"))
	emergency_body.add_theme_color_override("font_color", INK)
	# Keep the notice return text away from the full-width caption below.
	status_label.position = Vector2(43, 26) if notice else Vector2(180, 864)
	status_label.size = Vector2(175, 44) if notice else Vector2(1320, 50)
	status_label.add_theme_font_size_override("font_size", 27 if notice else 25)
	status_label.text = "%s / ENTER  UNFOLD" % settings.key_label("interact") if tucked else ("ESC  CLOSE" if notice else "%s / ESC  CLOSE" % settings.key_label("toggle_journal"))
	page_instruction.visible = not notice and not records.pages.is_empty()
	page_instruction.position = Vector2(905, 765)
	page_instruction.size = Vector2(530, 39)
	page_instruction.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var arrows := ("←   " if page_index > 0 else "") + ("%d / %d" % [page_index + 1, records.pages.size() + 1]) + ("   →" if page_index < records.pages.size() else "")
	page_instruction.text = arrows
	page_instruction.add_theme_color_override("font_color", GRAPHITE)


func _draw_earlier_rounds() -> void:
	var tucked := page_kind == &"tucked"
	for i in (4 if tucked else 2):
		var top := Vector2(358 + i * 19, 189 - i * 2)
		old_page.draw_line(top, top + Vector2(-22, 52), OLD_GRAPHITE, 4.0, true)
	if tucked:
		old_page.draw_line(Vector2(330, 227), Vector2(433, 197), OLD_GRAPHITE, 4.0, true)
		for i in 3:
			var top := Vector2(367 + i * 22, 282 + i * 2)
			old_page.draw_line(top, top + Vector2(-20, 53), OLD_GRAPHITE, 4.0, true)
		return
	# A little ink study of the longcase clock, as in the approved opening.
	var clock := Vector2(400, 355)
	var outline := PackedVector2Array([
		Vector2(-47, 146), Vector2(-47, 131), Vector2(-38, 128), Vector2(-35, 4),
		Vector2(-45, 7), Vector2(-52, -9), Vector2(-25, -24), Vector2(-14, -44),
		Vector2(0, -51), Vector2(15, -45), Vector2(29, -24), Vector2(53, -7), Vector2(46, 8),
		Vector2(36, 4), Vector2(39, 129), Vector2(46, 132), Vector2(46, 147), Vector2(-47, 146)
	])
	for i in outline.size():
		outline[i] += clock
	old_page.draw_colored_polygon(outline, Color("a47a50"))
	old_page.draw_polyline(outline, GRAPHITE, 4, true)
	old_page.draw_rect(Rect2(clock + Vector2(-22, 47), Vector2(44, 77)), Color("654837"))
	old_page.draw_rect(Rect2(clock + Vector2(-22, 47), Vector2(44, 77)), GRAPHITE, false, 2.5)
	old_page.draw_circle(clock + Vector2(0, 9), 27, Color("f1d6a1"), true, -1, true)
	old_page.draw_arc(clock + Vector2(0, 9), 27, 0, TAU, 32, GRAPHITE, 2.8, true)
	old_page.draw_polyline(PackedVector2Array([clock + Vector2(0, -7), clock + Vector2(0, 9), clock + Vector2(11, 15)]), GRAPHITE, 2.5, true)
	old_page.draw_line(clock + Vector2(-14, 51), clock + Vector2(-14, 78), Color("e1b780"), 1.4, true)
	old_page.draw_rect(Rect2(clock + Vector2(-17, 78), Vector2(6, 19)), Color("e1b780"))
	old_page.draw_line(clock + Vector2(3, 51), clock + Vector2(3, 102), Color("e1b780"), 3, true)
	old_page.draw_circle(clock + Vector2(3, 104), 11, Color("e1b780"), true, -1, true)


func _draw_slip() -> void:
	var w := slip.size.x
	var h := slip.size.y
	var edge := PackedVector2Array([Vector2(2, 34), Vector2(w * 0.48, 12), Vector2(w - 17, 2), Vector2(w - 4, 17), Vector2(w - 1, h - 80), Vector2(w - 45, h - 24), Vector2(20, h - 2), Vector2(5, h - 9), Vector2(2, 34)])
	var shadow := edge.duplicate()
	for index in shadow.size():
		shadow[index] += Vector2(4, 6)
	slip.draw_colored_polygon(shadow, Color(0.23, 0.13, 0.13, 0.25))
	slip.draw_colored_polygon(edge, Color("f8d29c"))
	slip.draw_polyline(edge, GRAPHITE, 5.0, true)
	var corner := PackedVector2Array([Vector2(w - 45, h - 24), Vector2(w - 28, h - 57), Vector2(w - 1, h - 80), Vector2(w - 45, h - 24)])
	slip.draw_colored_polygon(corner, Color("ecc18d"))
	slip.draw_polyline(corner, GRAPHITE, 3.0, true)
	if h < SLIP_SIZE.y + 1.0:
		slip.draw_polyline(PackedVector2Array([Vector2(144, 172), Vector2(254, 156), Vector2(380, 148)]), GRAPHITE, 3.2, true)
		return
	if page_kind != &"current":
		return
	for i in 3:
		var point := Vector2(48, CHECK_START_Y + i * CHECK_SPACING)
		_draw_round_sketch(i, Vector2(540, point.y - 18))
		var box := PackedVector2Array([Vector2(-1,-18), Vector2(42,-20), Vector2(44,18), Vector2(0,20), Vector2(-1,-18)])
		for j in box.size():
			box[j] += point
		slip.draw_polyline(box, GRAPHITE, 4.0, true)
		if tasks[i]:
			slip.draw_polyline(PackedVector2Array([point + Vector2(7,-2), point + Vector2(20,11), point + Vector2(55,-25)]), GRAPHITE, 5.4, true)
		slip.draw_line(Vector2(5, point.y + 65), Vector2(w - 19, point.y + 33), Color(0.54, 0.36, 0.22, 0.16), 1.4, true)


# Small graphite margin sketches on the same slip, following its slant.
func _draw_round_sketch(index: int, at: Vector2) -> void:
	slip.draw_set_transform(at, [-0.12, 0.04, -0.065][index], Vector2.ONE)
	match index:
		0:
			_stroke([-35,-29, 16,-31, 18,32, -34,33, -35,-29])
			_stroke([-23,29, -23,-17, 6,-19, 7,31])
			slip.draw_circle(Vector2(1,6), 2.8, GRAPHITE)
			_stroke([41,-38, 32,-34, 29,-27, 31,-19, 39,-15, 47,-18, 51,-24, 44,-22, 38,-26, 38,-33, 41,-38])
		1:
			_stroke([-27,29, -26,-9, -22,-20, -12,-29, 0,-33, 13,-30, 22,-20, 26,-9, 26,28, -27,29])
			_stroke([-1,-31, 1,28])
			_stroke([-26,-6, 25,-7])
			_stroke([-9,10, 10,6])
			_stroke([-34,34, 34,33])
		2:
			_stroke([-18,32, -17,-12, -21,-14, -20,-28, -12,-33, 0,-38, 13,-34, 20,-28, 21,-15, 17,-12, 18,32, -18,32])
			slip.draw_arc(Vector2(0,-18), 12, 0, TAU, 27, GRAPHITE, 2.5, true)
			_stroke([-6,-22, 0,-18, 3,-26])
			_stroke([0,-3, 4,14])
			slip.draw_circle(Vector2(4,17), 5, GRAPHITE, true, -1, true)
			_stroke([-23,36, 24,35])
	slip.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)


func _stroke(coords: Array) -> void:
	var points := PackedVector2Array()
	for i in range(0, coords.size(), 2):
		points.append(Vector2(coords[i], coords[i + 1]))
	slip.draw_polyline(points, GRAPHITE, 3, true)


func _draw_cover() -> void:
	var shape := PackedVector2Array([Vector2(0,27), Vector2(597,-36), Vector2(643,-18), Vector2(716,707), Vector2(682,743), Vector2(-7,740), Vector2(0,27)])
	cover.draw_colored_polygon(shape, Color("633644"))
	cover.draw_polyline(shape, Color("39232d"), 4.0, true)
	cover.draw_polyline(PackedVector2Array([Vector2(23,44), Vector2(618,-8), Vector2(690,714), Vector2(17,717)]), Color("a36e5b"), 2.0, true)


func _label(rect: Rect2, font_size: int, color: Color, parent: Control = null) -> Label:
	var label := Label.new()
	label.position = rect.position
	label.size = rect.size
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(screen if parent == null else parent).add_child(label)
	return label


func _stop_tween() -> void:
	if _tween != null and _tween.is_running():
		_tween.kill()
