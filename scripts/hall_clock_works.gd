extends Node2D
## Both camera distances use the same dimensions, measured on the tall clock sheet.
## The winding train and the going train have independent angles.

const CRANK := preload("res://prologue-asset-pack-v1/hall-closeups-v2/layer-clock-crank.png")
const COVER := preload("res://prologue-asset-pack-v1/hall-closeups-v2/clock-inner-cover-states.png")
const PLAIN_PANEL := Rect2(251, 429, 384, 194)
const LID := Rect2(150, 438, 246, 128)
const AXLE := Vector2(473, 502)
const DRUM := Vector2(249, 498)
const WEIGHT_X := 233.0
const MARK := 605.0
const LIFT := 196.0
const TURNS := 2.0
const TEETH := 16
const INK := Color("24192b")
const SHADE := Color("734021")
const BRASS := Color("c4863d")
const LIGHT := Color("ffdc82")
const BLUE := Color("252649")
const PIVOT := Vector2(296, 545)
const REST := Vector2(33, -38)

var overnight := false
var progress := 0.0
var phase := 0.0
var lid_angle := 0.0
var play := 0.0
var guide := false
var pendulum := Sprite2D.new()
var grip_shape := Polygon2D.new()


func _ready() -> void:
	pendulum.texture = preload("res://prologue-asset-pack-v1/hall-closeups-v2/layer-clock-pendulum.png")
	pendulum.centered = false
	pendulum.offset = -Vector2(443, 180)
	pendulum.scale = Vector2.ONE * 0.201
	pendulum.position = PIVOT
	pendulum.show_behind_parent = true
	add_child(pendulum)
	_make_grip()


func pose(amount: float, swing: float) -> void:
	progress = amount
	phase = swing
	grip_shape.position = grip()
	pendulum.rotation = sin(phase) * 0.038
	queue_redraw()


func grip() -> Vector2:
	return AXLE + REST.rotated(progress * TAU * TURNS + play)


func weight_top() -> float:
	# A night uses roughly a third of the daily lift. Never undo the patrol check.
	return MARK + LIFT * (1.0 - progress + (1.0 / 3.0 if overnight else 0.0))


func _pin(p: Vector2, radius: float) -> void:
	draw_circle(p, radius + 1, INK, true, -1, true)
	draw_circle(p, radius, SHADE, true, -1, true)
	draw_circle(p + Vector2(-0.1, -0.14) * radius, radius * 0.81, BRASS, true, -1, true)
	draw_circle(p - Vector2.ONE * radius * 0.29, radius * 0.29, LIGHT, true, -1, true)


func _bar(a: Vector2, b: Vector2, width: float) -> void:
	draw_line(a, b, INK, width + 2, true)
	# Take the gold, reflected light and brush grain from the painted crank shaft.
	draw_set_transform(a, (b-a).angle() - PI/2)
	draw_texture_rect_region(CRANK, Rect2(-width/2, 0, width, a.distance_to(b)), Rect2(854, 347, 72, 203))
	draw_set_transform(Vector2.ZERO)


func _wheel(center: Vector2, radius: float, teeth: int, angle: float, ratchet := false) -> void:
	var pitch := TAU / teeth
	var rim := PackedVector2Array()
	for i in teeth:
		var start := angle + pitch * i
		rim.append(center + Vector2.from_angle(start) * (radius - 4))
		rim.append(center + Vector2.from_angle(start + pitch * (0.06 if ratchet else 0.22)) * radius)
		rim.append(center + Vector2.from_angle(start + pitch * (0.13 if ratchet else 0.79)) * radius)
		rim.append(center + Vector2.from_angle(start + pitch * (0.99 if ratchet else 0.86)) * (radius - 4))
	rim.append(rim[0])
	draw_set_transform(Vector2(1, 3))
	draw_colored_polygon(rim, INK)
	draw_set_transform(Vector2(0, 1.5))
	draw_colored_polygon(rim, SHADE)
	draw_set_transform(Vector2.ZERO)
	var colors := PackedColorArray()
	for p in rim:
		var light := clampf(0.48 - (p.x + p.y - center.x - center.y) / (radius * 2.7), 0.0, 1.0)
		colors.append(Color("985626").lerp(Color("efb458"), light))
	draw_polygon(rim, colors)
	draw_polyline(rim, SHADE, 1.5, true)
	draw_arc(center, radius - 4, 3.32, 5.55, 42, LIGHT, 1.1, true)
	draw_circle(center, radius - 8, INK, true, -1, true)
	draw_arc(center, radius - 6, PI, TAU, 32, LIGHT, 1.2, true)
	for spoke in 5:
		var end := center + Vector2.from_angle(angle + spoke * TAU / 5) * (radius - 7)
		_bar(center, end, 3.5)
	_pin(center, 5.0)


func _weight() -> void:
	var top := weight_top()
	var eye := Vector2(WEIGHT_X, top - 7)
	draw_line(Vector2(WEIGHT_X, DRUM.y), eye - Vector2(0, 6), INK, 4, true)
	draw_line(Vector2(WEIGHT_X, DRUM.y), eye - Vector2(0, 6), Color("d5bb94"), 1.6, true)
	draw_arc(eye, 6, 0, TAU, 24, BRASS, 3, true)
	_pin(eye - Vector2(0, 6), 2.2)
	# The same rubbed mark lines up with the top collar at the end of the round.
	draw_line(Vector2(183, MARK + 2), Vector2(216, MARK + 1), INK, 4, true)
	draw_polyline(PackedVector2Array([Vector2(182, MARK+1), Vector2(201, MARK), Vector2(217, MARK)]), LIGHT, 1.7, true)
	draw_line(Vector2(195, MARK + 4), Vector2(211, MARK + 3), BRASS, 1, true)
	draw_set_transform(Vector2(WEIGHT_X, top))
	draw_rect(Rect2(-16, 0, 32, 91), INK)
	# Narrow reflected bands keep the cylinder distinct from the round bob.
	draw_texture_rect_region(CRANK, Rect2(-15, 1, 30, 89), Rect2(855, 350, 69, 196))
	draw_line(Vector2(-7, 10), Vector2(-7, 78), Color(LIGHT, 0.45), 1.8, true)
	draw_set_transform(Vector2.ZERO)
	for y in [4, 85]:
		var collar := Vector2(WEIGHT_X, top + y)
		draw_circle(collar + Vector2.LEFT * 15, 4, SHADE, true, -1, true)
		draw_circle(collar + Vector2.RIGHT * 15, 4, SHADE, true, -1, true)
		_bar(collar + Vector2.LEFT * 16, collar + Vector2.RIGHT * 16, 8)
		draw_line(collar + Vector2(-14, 8), collar + Vector2(14, 8), SHADE, 1)
	_pin(Vector2(WEIGHT_X, top + 94), 4)


func _train() -> void:
	var turn := progress * TURNS * TAU
	# A two-turn drum of radius LIFT / (4*pi) takes the cable up on its left tangent.
	_bar(Vector2(369, AXLE.y), AXLE, 18)
	for x in [413, 451]:
		_bar(Vector2(x, 489), Vector2(x, 515), 8)
	if lid_angle > 0.001:
		_movement(turn)
	_cover()


func _movement(turn: float) -> void:
	draw_rect(LID.grow(3), INK)
	draw_rect(LID, Color("39304a"))
	draw_rect(LID.grow(-8), Color("171728"))
	draw_rect(LID.grow(-11), Color("29243a"))
	# The winding shaft runs behind the escapement in its own bearing housing.
	_bar(Vector2(249, 502), Vector2(388, 502), 10)
	for x in [283, 375]:
		_bar(Vector2(x, 491), Vector2(x, 513), 6)
	for x in [249, 326]:
		draw_circle(Vector2(x, 492), 41, Color("171627"), true, -1, true)
		draw_arc(Vector2(x, 492), 41, 0.4, 2.6, 44, SHADE, 1.7, true)
	draw_line(Vector2(153, 440), Vector2(394, 440), LIGHT, 2, true)
	draw_rect(LID, BRASS, false, 4)
	draw_rect(LID.grow(-5), Color("422c28"), false, 2)
	_wheel(DRUM, 35, TEETH, turn, true)
	draw_circle(DRUM, 17, SHADE, true, -1, true)
	for i in 1 + floori(progress * 2):
		draw_arc(DRUM, 15.6 - i * 1.6, PI, PI + TAU * clampf(progress * 2 + 1 - i, 0, 1), 44, Color("dac299"), 1.5, true)
	draw_line(Vector2(WEIGHT_X, DRUM.y), Vector2(WEIGHT_X, LID.end.y), INK, 4, true)
	draw_line(Vector2(WEIGHT_X, DRUM.y), Vector2(WEIGHT_X, LID.end.y), Color("d5bb94"), 1.6, true)
	_bar(Vector2(224, 558), Vector2(242, 558), 5)
	_bar(DRUM, DRUM + Vector2.from_angle(turn) * 13, 3)
	_pin(DRUM, 6)
	var lift := fposmod(progress * TURNS * TEETH, 1.0)
	var tip := DRUM + Vector2.from_angle(PI * 1.25) * (32.0 + lift * 4.0)
	var pawl := tip - Vector2(3, 7)
	_bar(Vector2(188, 464), pawl, 8)
	_bar(pawl, tip, 5)
	_pin(pawl, 2.2)
	_pin(Vector2(188, 464), 5)
	# The escape wheel advances half a tooth per beat, near each vertical crossing.
	var beat := phase / PI
	var step := floorf(beat) + smoothstep(0.0, 0.09, fposmod(beat, 1.0))
	var escape := Vector2(326, 482)
	# Pallets are 5½ tooth pitches apart. One catches the next tooth while
	# the other lifts clear. The short locking faces follow the half-step.
	_wheel(escape, 28, 20, (step * 0.5 - 0.09) * TAU / 20.0, true)
	var fork := Vector2(326, 530)
	var lock_left := 0.5 + 0.5 * cos(step * PI)
	for side in [-1, 1]:
		var opening: float = (1.0 - lock_left) if side < 0 else lock_left
		var face := Vector2.from_angle(deg_to_rad(144 if side < 0 else 45))
		var contact := escape + face * (28.4 + opening * (4.0 + absf(sin(phase)) * 1.6))
		var end := contact + Vector2(9 * side, 3)
		_bar(fork, end, 5)
		_bar(end, contact, 4)
		_pin(end, 2)
	_bar(fork, PIVOT + Vector2(-sin(phase) * 2, 1), 5)
	_bar(PIVOT, Vector2(PIVOT.x, 565), 4)
	_pin(fork, 6)
	_pin(PIVOT, 5)
	for corner in [Vector2(160,448), Vector2(385,448), Vector2(160,556), Vector2(385,556)]:
		_pin(corner, 3)


func _cover() -> void:
	var span := cos(lid_angle) * LID.size.x
	if absf(span) > 1:
		var door := Rect2(LID.position + Vector2(minf(span, 0), 0), Vector2(absf(span), LID.size.y))
		draw_rect(door.grow(2), INK)
		# The inside is the same painted cabinet in shadow.
		var tint := Color(0.72, 0.72, 0.78) if span < 0 else Color.WHITE
		draw_texture_rect_region(COVER, door, PLAIN_PANEL, tint)
		draw_rect(door, BRASS, false, 3)
	for y in [453, 524]:
		_bar(Vector2(141, y+12), Vector2(163, y+12), 6)
		_bar(Vector2(150, y), Vector2(150, y + 25), 9)
		_pin(Vector2(150, y), 4)
		_pin(Vector2(150, y+25), 4)


func _make_grip() -> void:
	# Trace the original painted handle. Only the arm rotates on the spindle.
	var contour := PackedVector2Array([
		Vector2(846,248), Vector2(850,217), Vector2(861,195), Vector2(876,187),
		Vector2(916,188), Vector2(930,201), Vector2(985,195), Vector2(1086,191),
		Vector2(1151,197), Vector2(1164,191), Vector2(1184,196), Vector2(1203,213),
		Vector2(1216,236), Vector2(1220,264), Vector2(1214,290), Vector2(1198,311),
		Vector2(1176,326), Vector2(1155,326), Vector2(1143,320), Vector2(1060,329),
		Vector2(975,325), Vector2(922,318), Vector2(912,330), Vector2(864,329),
		Vector2(851,308), Vector2(845,279)
	])
	var points := PackedVector2Array()
	for p in contour:
		points.append((p - Vector2(908,258)) * 0.15)
	grip_shape.texture = CRANK
	grip_shape.polygon = points
	grip_shape.uv = contour
	grip_shape.position = grip()
	add_child(grip_shape)


func _draw() -> void:
	var center := Vector2(278, 316)
	var seconds := phase / PI + (8.0 * 3600.0 if overnight else 0.0)
	draw_line(center, center + Vector2(-33, -22).rotated(seconds * TAU / 43200.0), INK, 5, true)
	draw_line(center, center + Vector2(0, -64).rotated(seconds * TAU / 3600.0), INK, 3, true)
	_pin(center, 5)
	_weight()
	_train()
	draw_circle(AXLE, 24, INK, true, -1, true)
	draw_circle(AXLE, 22, BRASS, true, -1, true)
	draw_circle(AXLE, 18, BLUE, true, -1, true)
	_bar(AXLE, grip(), 14)
	_pin(AXLE, 9)
	if guide:
		draw_arc(AXLE, 76, -2.12, -0.87, 32, LIGHT, 2.8, true)
		var end := AXLE + Vector2.from_angle(-0.87) * 76
		draw_polyline(PackedVector2Array([end + Vector2(-13,0), end, end + Vector2(-2,-13)]), LIGHT, 3, true)
