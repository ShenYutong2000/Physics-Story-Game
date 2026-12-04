extends Node2D
## The moving books share the original shelf board and land on the gallery floor.

const BOARD_Y := 349.0
const BAY := Rect2(969, 301, 82, 48)
const BOX := Vector2(1013, 322.25)
const DOCK_X := 916.0
const ALIGN := 43.0
const HIT_AREA := Rect2(974, 292, 78, 65)
const DURATION := 1.92
const TIP_TIME := 0.30
const FALL_TIME := 0.53
const START_TIMES := [0.27, 0.51, 0.79]
const SHELF_X := [988.0, 1010.0, 1035.0]
const BOOK_SIZES := [Vector2(22, 41), Vector2(24, 39), Vector2(26, 37)]
const LANDING := [Vector2(1029, 704), Vector2(1076, 695), Vector2(1078, 711)]
const COVERS := [Color("565071"), Color("325370"), Color("5e4157")]
const INK := Color("2c2436")

var progress := 0.0:
	set(value):
		progress = value
		books.queue_redraw()
var books := Node2D.new()
var near_dock := false
var clue_active := false


func _ready() -> void:
	books.z_index = 7
	add_child(books)
	books.draw.connect(_draw_books)


func update_dock(aligned: bool, show_clue: bool) -> void:
	if near_dock == aligned and clue_active == show_clue:
		return
	near_dock = aligned
	clue_active = show_clue
	queue_redraw()


func _draw() -> void:
	# The original painted shelf lip remains visible below the insert.
	draw_rect(BAY, Color("26253d"))
	draw_rect(Rect2(969, 301, 82, 7), Color("2c2638"))
	draw_rect(Rect2(969, 338, 82, 11), Color("332940"))
	draw_line(Vector2(975, BOARD_Y - 1), Vector2(1049, BOARD_Y - 1), Color("715063"), 1.0, true)
	draw_line(Vector2(984, 348), Vector2(1043, 348), Color(0.10, 0.07, 0.13, 0.62), 2.0, true)
	var wet_join := PackedVector2Array([Vector2(1056, 274), Vector2(1054, 298), Vector2(1052, 326), Vector2(1048, 341)])
	draw_polyline(wet_join, Color(0.33, 0.44, 0.59, 0.33), 2.0, true)
	if clue_active:
		draw_line(Vector2(DOCK_X - 17, 695), Vector2(DOCK_X + 17, 695), Color("382d3d"), 6.0, true)
		draw_line(Vector2(DOCK_X - 14, 694), Vector2(DOCK_X + 14, 694), Color("d0a168") if near_dock else Color("a57850"), 3.0, true)
		for x: float in [-11.0, 11.0]:
			draw_circle(Vector2(DOCK_X + x, 694), 1.7, Color("efd19a"), true, -1.0, true)


func _draw_books() -> void:
	var elapsed := progress * DURATION
	for index in BOOK_SIZES.size():
		var tipping := clampf((elapsed - START_TIMES[index]) / TIP_TIME, 0.0, 1.0)
		var falling := clampf((elapsed - START_TIMES[index] - TIP_TIME) / FALL_TIME, 0.0, 1.0)
		var size: Vector2 = BOOK_SIZES[index]
		var cover: Color = COVERS[index]
		var landing: Vector2 = LANDING[index]
		if falling >= 1.0:
			_draw_landed_book(landing, size.y, cover)
			continue
		var direction := -1.0 if index == 1 else 1.0
		var tilt := direction * (tipping * 0.21 + falling * 1.36)
		var foot := Vector2(SHELF_X[index] + tipping * (5.0 + index), BOARD_Y)
		foot.x = lerpf(foot.x, landing.x, falling)
		foot.y = lerpf(BOARD_Y, landing.y, falling * falling)
		size.x = lerpf(size.x, 10.0, smoothstep(0.72, 1.0, falling))
		# Pivot the sprite around its lowest point while it still touches the board.
		var lower_edge := (absf(sin(tilt)) * size.x + absf(cos(tilt)) * size.y) * 0.5
		books.draw_set_transform(foot - Vector2(0, lower_edge), tilt)
		var top_left := -size * 0.5
		books.draw_rect(Rect2(top_left, size), cover)
		books.draw_rect(Rect2(top_left, size), INK, false, 1.0)
		var trim := top_left + Vector2(2.5, 5)
		books.draw_line(trim, trim + Vector2(size.x - 5, 0), Color("a58565"), 1.0, true)
		books.draw_line(top_left + Vector2(size.x - 3, 3), -top_left - Vector2(3, 2), cover.lightened(0.16), 1.0, true)
		books.draw_circle(top_left + size * Vector2(0.60, 0.52), 2.0, Color("9b7859"), true, -1.0, true)
		books.draw_circle(top_left + size * Vector2(0.36, 0.19), 4.0, Color(0.14, 0.20, 0.32, 0.53), true, -1.0, true)
		books.draw_set_transform(Vector2.ZERO)


func _draw_landed_book(landing: Vector2, width: float, cover: Color) -> void:
	var left := landing + Vector2(-width * 0.5, -1.0)
	var right := left + Vector2(width, 0)
	books.draw_line(left - Vector2(3, 0), right + Vector2(3, 0), Color(0.12, 0.07, 0.17, 0.60), 2.0, true)
	books.draw_colored_polygon(PackedVector2Array([left, right, right + Vector2(7, -8), left + Vector2(7, -8)]), cover.darkened(0.22))
	books.draw_colored_polygon(PackedVector2Array([left + Vector2(0, -3), right + Vector2(0, -3), right + Vector2(7, -10), left + Vector2(7, -10)]), cover)
	books.draw_line(left + Vector2(2, -2), right - Vector2(2, 2), Color("a18a79"), 1.2, true)
	books.draw_line(left + Vector2(6, -5), left + Vector2(11, -10), Color("a58565"), 1.1, true)
