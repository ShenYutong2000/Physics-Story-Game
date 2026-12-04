extends Node2D
## Read-only pages are assembled from the same notes and marks the interactions save.

const Type := preload("res://scripts/prologue_typography.gd")

const Sketch := preload("res://scripts/stacks_sketch_illustrations.gd")
const Archive := preload("res://prologue-asset-pack-v1/ui/grand-archive-sketch.png")
const TornPage := preload("res://prologue-asset-pack-v1/props/newton-note.png")
const Wing := preload("res://scripts/castle_bridge_span.gd").WING
const IncidentPage := preload("res://scripts/incident_arrival_page.gd")
const MatchedLeaf := preload("res://prologue-asset-pack-v1/props/room-torn-leaf.png")
const TravelIndex := preload("res://prologue-asset-pack-v1/props/room-index-castle.png")
const Route := preload("res://prologue-asset-pack-v1/props/machine-route-diagram.png")
const OPENINGS_NOTE := "The door is set for the night. It’ll lock behind me. The high window is fastened too."
const CLOCK_NOTE := "I wound the clock up to the usual mark."
const INK := Color("493628")
const PENCIL := Color("527886")
const SKETCH_TITLES := ["At the seam", "In the air", "Toward the floor", "At the water"]
const SKETCH_QUESTIONS := [
	"Why did it wait before falling?",
	"Why did it move farther each time?",
	"Why does it fall downward here?",
	"What made the splash rise?",
]

var pages: Array[Dictionary] = []
var entry: Dictionary = {}
var flags: Dictionary = {}
var title: Label
var body: Label
var hand := Type.HANDWRITING


func _ready() -> void:
	title = _label(Vector2(355, 184), Vector2(440, 110), 42)
	body = _label(Vector2(355, 308), Vector2(440, 455), 32)
	hide()


func _label(at: Vector2, bounds: Vector2, font_size: int) -> Label:
	var label := Label.new()
	label.position = at
	label.size = bounds
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_override("font", hand)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", INK)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label


func collect(state: Node) -> void:
	flags = state.flags
	pages.clear()
	var added_sketches := false
	var added_dawn := false
	if flags.get("hall_clock_wound", false) and not state.has_note(&"clock-housing"):
		_append(&"clock-housing", "The hall clock", CLOCK_NOTE)
	if flags.get("machine_baseline_recorded", false) and not state.has_note(&"machine-reading"):
		_append(&"machine-reading", "Machine-room reading", "I marked the evening auxiliary load below red. Castle home was confirmed.")
	for note: Dictionary in state.notes:
		var id := StringName(note["id"])
		if id in [&"evening-round-filed", &"clock-inner-cover"]:
			# Neither the filed checklist nor the retired lid has a separate page.
			continue
		if id in [&"newton-note", &"notebook-match", &"castle-alarm", &"service-road-arrival"] and not added_sketches:
			_append_sketches()
			added_sketches = true
		if id in [&"castle-alarm", &"service-road-sign", &"road-gravity-observation", &"road-wing-observation", &"service-road-arrival"] and not added_dawn:
			_append_dawn()
			added_dawn = true
		# Older saves describe a spring. Keep the original page position and ID.
		if id == &"clock-housing":
			_append(id, "The hall clock", CLOCK_NOTE)
		elif id == &"archive-door":
			_append(id, "Doors and windows", OPENINGS_NOTE)
		else:
			pages.append(note)
	if not added_sketches:
		_append_sketches()
	if not added_dawn:
		_append_dawn()
	if flags.get("incident_complete", false) and not state.has_note(&"castle-alarm"):
		_append(&"castle-alarm", "Remote tilt observed", "The fixed tower stayed upright. The bridge did not line up.")
	if flags.get("service_road_end_reached", false) and not state.has_note(&"service-road-arrival"):
		_append(&"service-road-arrival", "At the Castle entrance", "The gate is open. The control walkway is just ahead.")


func _append_dawn() -> void:
	if flags.get("room_castle_index_seen", false):
		_append(&"travel-index", "Old travel index", "Observatory Castle\nService visit noted. Return visit pending.")
	if flags.get("room_bag_packed", false):
		_append(&"packed-notebook", "Ready to leave", "I tucked the matched page and my notes into the notebook, then packed it for the walk to the Castle.")
	if flags.get("machine_alarm_gauge_compared", false):
		var observation := "Home remained unconfirmed. I saw the needle after isolation."
		if flags.get("incident_over_red_seen", false) or flags.get("line_D28", false):
			observation = "The auxiliary load was over red. Home was unconfirmed."
		_append(&"morning-reading", "The morning reading", observation)


func _append_sketches() -> void:
	for index in SKETCH_TITLES.size():
		var marks: Variant = JSON.parse_string(String(flags.get("stacks_sketch_%d" % index, "[]")))
		if marks is Array and not marks.is_empty():
			_append(StringName("drop-sketch-%d" % index), SKETCH_TITLES[index], SKETCH_QUESTIONS[index])
			pages.back()["marks"] = marks
			pages.back()["sketch"] = index


func _append(id: StringName, heading: String, words: String) -> void:
	pages.append({"id": id, "title": heading, "body": words})


func show_page(index: int) -> void:
	entry = pages[index]
	title.text = entry["title"]
	# The old scrolling panel used blank lines between paragraphs.
	body.text = String(entry["body"]).replace("\n\n", "\n")
	_fit(title, Vector2(440, 110), 42)
	_fit(body, Vector2(440, 455), 32)
	show()
	queue_redraw()


func _fit(label: Label, bounds: Vector2, preferred: int) -> void:
	var breaks := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	var font_size := preferred
	for size in range(preferred, 15, -1):
		font_size = size
		var measured := hand.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, bounds.x, size, -1, breaks)
		if measured.y + 20.0 <= bounds.y:
			break
	label.add_theme_font_size_override("font_size", font_size)
	label.size = bounds


func _draw() -> void:
	if entry.is_empty():
		return
	var id := StringName(entry["id"])
	if entry.has("marks"):
		_draw_sketch(entry["sketch"], entry["marks"])
		return
	match id:
		&"clock-housing":
			_draw_clock_study()
		&"machine-reading":
			_draw_dial(Vector2(1180, 586), float(flags.get("machine_baseline_pos", (PI - 1.22) / PI)), "Home confirmed")
		&"morning-reading":
			if flags.has("machine_alarm_reading_angle"):
				var value := (float(flags["machine_alarm_reading_angle"]) + PI) / PI
				_draw_dial(Vector2(1180, 586), value, "Home unconfirmed")
		&"old-plaque":
			draw_texture_rect(Archive, Rect2(915, 343, 514, 131), false)
		&"newton-note":
			_draw_art(TornPage, Rect2(943, 209, 483, 530))
		&"notebook-match":
			_draw_art(MatchedLeaf, Rect2(943, 209, 483, 530))
		&"travel-index":
			draw_texture_rect_region(TravelIndex, Rect2(929, 341, 490, 250), Rect2(590, 174, 965, 493))
		&"service-route":
			_draw_art(Route, Rect2(917, 280, 527, 425))
		&"castle-alarm", &"road-wing-observation":
			draw_texture_rect_region(IncidentPage.INCIDENT, Rect2(911, 238, 535, 409), IncidentPage.TILT_DRAWING)
		&"road-inverted-wing":
			var angle := 180.0
			draw_set_transform(Vector2(1185, 458), deg_to_rad(angle))
			var size := Wing.get_size() * (465.0 / Wing.get_width())
			draw_texture_rect(Wing, Rect2(-size * 0.5, size), false, Color(0.73, 0.71, 0.68, 0.9))
			draw_set_transform(Vector2.ZERO)
		&"service-road-arrival":
			draw_texture_rect_region(IncidentPage.ARRIVAL, Rect2(929, 303, 513, 352), IncidentPage.GATE_DRAWING)
		&"road-gravity-observation":
			var cable := PackedVector2Array([Vector2(972, 301), Vector2(1070, 320), Vector2(1165, 375), Vector2(1200, 465)])
			draw_polyline(cable, INK, 5.0, true)
			Sketch.bead(self, Vector2(1200, 508), 13, PENCIL)
			Sketch.bead(self, Vector2(1200, 576), 11, PENCIL)
			draw_line(Vector2(990, 632), Vector2(1385, 628), INK, 2.0, true)
		&"leak-observation":
			Sketch.draw(self, 3, Rect2(935, 285, 490, 408))


func _draw_art(texture: Texture2D, bounds: Rect2) -> void:
	var original := texture.get_size()
	var size := original * minf(bounds.size.x / original.x, bounds.size.y / original.y)
	draw_texture_rect(texture, Rect2(bounds.get_center() - size * 0.5, size), false)


func _draw_dial(center: Vector2, value: float, caption: String) -> void:
	draw_arc(center, 195, -PI, 0.0, 56, INK, 3, true)
	draw_arc(center, 195, -0.99, 0.0, 15, Color("9d5148"), 6, true)
	for tick in 13:
		var mark := Vector2.from_angle(lerpf(-PI, 0.0, tick / 12.0))
		draw_line(center + mark * 178.0, center + mark * 202.0, INK, 3, true)
	var old := Vector2.from_angle(-1.5)
	draw_line(center + old * 176, center + old * 216, Color("ad9479"), 6, true)
	var recorded := Vector2.from_angle(lerpf(-PI, 0.0, clampf(value, 0.0, 1.0)))
	draw_line(center + recorded * 175, center + recorded * 220, INK, 6, true)
	draw_string(hand, center + Vector2(-190, 95), caption, HORIZONTAL_ALIGNMENT_CENTER, 380, 33, INK)


func _draw_sketch(index: int, marks: Array) -> void:
	# Keep the exact relationship of the pencil marks to the original scene drawing.
	var art := Rect2(966, 193, 483, 490) if index == 0 else Rect2(910, 193, 609, 490)
	var scale_factor := 0.84
	var origin := Vector2(921, 254) - art.position * scale_factor
	Sketch.draw(self, index, Rect2(origin + art.position * scale_factor, art.size * scale_factor))
	var ghost: Variant = JSON.parse_string(String(flags.get("stacks_sketch_%d_ghost" % index, "[]")))
	if ghost is Array:
		_draw_marks(index, ghost, origin, scale_factor, true)
	_draw_marks(index, marks, origin, scale_factor, false)


func _draw_marks(index: int, marks: Array, origin: Vector2, zoom: float, earlier: bool) -> void:
	var field := Rect2(969, 276 if index in [1, 2] else 303, 478, 302)
	var slots: Variant = JSON.parse_string(String(flags.get("stacks_seam_tiles_ghost" if earlier else "stacks_seam_tiles", "[]")))
	var points := PackedVector2Array()
	var color := Color(INK, 0.24) if earlier else PENCIL
	for step in marks.size():
		var mark: Variant = marks[step]
		if not mark is Array or mark.size() < 2:
			continue
		var point := field.position + Vector2(float(mark[0]), float(mark[1])).clamp(Vector2.ZERO, Vector2.ONE) * field.size
		var radius := 9.0
		if index == 0:
			var piece := 2 if float(mark[1]) >= 0.3 else mini(step, 1)
			if slots is Array and slots.size() == marks.size():
				piece = clampi(int(slots[step]), 0, 2)
			point = Vector2(field.position.x + (step + 0.5) * field.size.x / 3.0, 487 if piece == 2 else 413)
			radius = [8.0, 15.0, 11.0][piece]
		point = origin + point * zoom
		points.append(point)
		Sketch.bead(self, point, radius, color)
		if index == 1:
			draw_string(hand, point + Vector2(15, 4), str(step + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, color)
	if index == 3 and points.size() == 3:
		var handle := 2.0 * points[1] - (points[0] + points[2]) * 0.5
		var arc := PackedVector2Array()
		for segment in 17:
			var t := segment / 16.0
			arc.append(points[0].lerp(handle, t).lerp(handle.lerp(points[2], t), t))
		draw_polyline(arc, color, 3, true)
		if not earlier:
			for segment in [4, 14]:
				_draw_arrow(arc[segment], arc[segment - 1].direction_to(arc[segment + 1]), color)
	elif index >= 2 and points.size() >= 2:
		draw_polyline(points, color, 3, true)
		if not earlier:
			_draw_arrow(points[0].lerp(points[1], 0.63), points[0].direction_to(points[1]), color)


func _draw_arrow(point: Vector2, direction: Vector2, color: Color) -> void:
	draw_line(point, point - direction.rotated(0.48) * 14, color, 3, true)
	draw_line(point, point - direction.rotated(-0.48) * 14, color, 3, true)


func _draw_clock_study() -> void:
	# The left sketch records the winding. Kath adds the beat only after watching.
	var brass := Color("d6a750")
	var drum := Vector2(521, 551)
	draw_circle(drum, 38, brass, true, -1, true)
	draw_arc(drum, 38, 0, TAU, 42, INK, 3, true)
	draw_arc(drum + Vector2(1,-1), 30, 0, TAU, 39, INK, 1.8, true)
	draw_line(drum, drum + Vector2(45,-34), INK, 6, true)
	draw_circle(drum + Vector2(45,-34), 9, INK, true, -1, true)
	draw_circle(drum, 5, INK, true, -1, true)
	draw_arc(drum, 63, -0.44, 0.56, 19, PENCIL, 3, true)
	_draw_arrow(drum + Vector2.from_angle(0.56)*63, Vector2.from_angle(0.56 + PI/2), PENCIL)
	draw_line(Vector2(483,551), Vector2(482,626), INK, 3, true)
	draw_arc(Vector2(482,633), 8, 0, TAU, 18, INK, 2.5, true)
	var weight := PackedVector2Array([Vector2(457,642),Vector2(505,641),Vector2(507,730),Vector2(460,732)])
	draw_colored_polygon(weight, brass)
	weight.append(weight[0])
	draw_polyline(weight, INK, 3, true)
	for y in [650, 719]:
		draw_line(Vector2(456,y), Vector2(509,y-1), INK, 3, true)
	for i in 9:
		draw_line(Vector2(492,665+i*6), Vector2(503,658+i*6), INK, 1.2, true)
	draw_line(Vector2(380,645), Vector2(449,642), PENCIL, 3, true)
	draw_line(Vector2(546,716), Vector2(545,650), PENCIL, 3, true)
	_draw_arrow(Vector2(545,650), Vector2.UP, PENCIL)
	draw_string(hand, Vector2(567,675), "up to here", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, PENCIL)
	if not flags.get("hall_notice_pendulum", false):
		return
	draw_string(hand, Vector2(956,278), "I listened as I wound it.", HORIZONTAL_ALIGNMENT_LEFT, -1, 31, INK)
	draw_string(hand, Vector2(956,325), "Same beat all the way.", HORIZONTAL_ALIGNMENT_LEFT, -1, 31, INK)
	var pivot := Vector2(1175,436)
	draw_arc(pivot, 42, 0, TAU, 42, INK, 3, true)
	for i in 20:
		var ray := Vector2.from_angle(i * TAU / 20)
		draw_line(pivot + ray*42, pivot + ray.rotated(0.1)*51, INK, 2.3, true)
	var hinge := pivot + Vector2(0,78)
	draw_polyline(PackedVector2Array([pivot+Vector2(-36,24),pivot+Vector2(-47,34),hinge,pivot+Vector2(46,34),pivot+Vector2(35,24)]),INK,4,true)
	for side in [-1, 1]:
		var bob := hinge + Vector2(76 * side, 162)
		var ink := INK if side == 1 else Color(PENCIL, 0.65)
		draw_line(hinge,bob,ink,3,true)
		draw_circle(bob,31,brass if side == 1 else Color(brass,0.23),true,-1,true)
		draw_arc(bob,31,0,TAU,36,ink,3,true)
		draw_string(hand,bob+Vector2(-28,78),"tick" if side < 0 else "tock",HORIZONTAL_ALIGNMENT_LEFT,-1,29,ink)
	draw_circle(hinge,6,INK,true,-1,true)
	draw_arc(hinge,179,1.39,1.75,22,PENCIL,2,true)
