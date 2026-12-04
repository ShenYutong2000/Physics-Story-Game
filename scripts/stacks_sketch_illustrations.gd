extends RefCounted
## Ink vignettes keep the room's objects beside the observed motion.

const COPPER := Color("bb845d")
const OAK := Color("ba9974")
const INK := Color("574236")
const WATER := Color("517784")
const BUCKET := preload("res://prologue-asset-pack-v1/props/leak-bucket.png")
const BUCKET_CROP := Rect2(240, 204, 877, 826)
const FIELD := Vector2(560, 470)


static func draw(target: Node2D, index: int, rect: Rect2) -> void:
	target.draw_set_transform(rect.position, 0.0, rect.size / FIELD)
	match index:
		0:
			for frame in 3:
				var x := 187.0 * frame
				target.draw_rect(Rect2(x + 5, 48, 172, 304), Color("d1b297"), false, 2)
				for i in 3:
					var stone := Vector2(x + 16, 82 + i * 26)
					target.draw_line(stone, stone + Vector2(150, -4), Color("dfc1a3"), 1.5, true)
					target.draw_line(stone + Vector2(36 + i * 24, -1), stone + Vector2(36 + i * 24, 24), Color("dfc1a3"), 1.3, true)
				_beam(target, Vector2(x + 20, 168), Vector2(x + 151, 168))
				_seam(target, Vector2(x + 93, 201), 0.44)
				target.draw_line(Vector2(x + 75, 199), Vector2(x + 112, 199), Color("9ba9ac"), 2.0, true)
		1, 2:
			_beam(target, Vector2(38, 38 if index == 1 else 97), Vector2(512, 38 if index == 1 else 14))
			_seam(target, Vector2(280, 76), 0.85)
			_window(target, Vector2(51, 141))
			_floor(target, 388)
			target.draw_texture_rect_region(BUCKET, Rect2(200, 352, 160, 118), BUCKET_CROP, Color(0.91, 0.8, 0.66, 0.89))
		3:
			_floor(target, 335)
			target.draw_texture_rect_region(BUCKET, Rect2(46, 251, 468, 215), BUCKET_CROP, Color(0.91, 0.8, 0.66, 0.93))
	target.draw_set_transform(Vector2.ZERO)


static func bead(target: Node2D, at: Vector2, radius: float, color: Color) -> void:
	var outline := PackedVector2Array([Vector2(0, -1.48), Vector2(0.65, -0.45), Vector2(1, 0.20),
		Vector2(0.74, 0.79), Vector2(0, 1), Vector2(-0.74, 0.79), Vector2(-1.0, 0.20),
		Vector2(-0.65, -0.45), Vector2(0, -1.48)])
	for i in outline.size():
		outline[i] = at + outline[i] * radius
	target.draw_colored_polygon(outline.slice(0, -1), Color(color, color.a * 0.38))
	target.draw_polyline(outline, color, 2.2, true)


static func _beam(target: Node2D, a: Vector2, b: Vector2) -> void:
	target.draw_line(a, b, INK, 28, true)
	target.draw_line(a - Vector2(0, 2), b - Vector2(0, 2), OAK, 23, true)
	target.draw_line(a + Vector2(13, 0), b - Vector2(9, 0), Color("8d7157"), 1.8, true)


static func _seam(target: Node2D, at: Vector2, size: float) -> void:
	var rect := Rect2(at - Vector2(86, 33) * size, Vector2(172, 33) * size)
	target.draw_rect(rect, COPPER)
	target.draw_rect(rect, INK, false, 3)
	target.draw_line(at - Vector2(0, 31) * size, at, Color("805c46"), 2, true)
	for side: float in [-1.0, 1.0]:
		var rivet := at + Vector2(side * 56, -17) * size
		target.draw_circle(rivet, 4 * size, INK, true, -1, true)
		target.draw_circle(rivet - Vector2(1, 1), 1.8 * size, Color("f3c490"), true, -1, true)


static func _window(target: Node2D, at: Vector2) -> void:
	var rect := Rect2(at, Vector2(77, 145))
	target.draw_rect(rect, Color("9cabb0", 0.35))
	target.draw_rect(rect, Color("987b64"), false, 5)
	target.draw_line(at + Vector2(38, 0), at + Vector2(38, 145), Color("987b64"), 3, true)
	target.draw_line(at + Vector2(0, 68), at + Vector2(77, 68), Color("987b64"), 3, true)
	for x: float in [11.0, 30.0, 55.0]:
		target.draw_line(at + Vector2(x + 8, 16), at + Vector2(x, 56), Color("758d9a", 0.52), 2, true)


static func _floor(target: Node2D, y: float) -> void:
	for i in 3:
		target.draw_line(Vector2(26, y + i * 23), Vector2(533, y + i * 23), Color("b19574"), 2, true)
		target.draw_line(Vector2(109 + 57 * i, y + i * 23), Vector2(123 + 57 * i, y + i * 23 + 23), Color("b19574"), 2, true)

