extends RefCounted
## All distances are in the painted service-road landscape, before the window zoom.
## The fixed rail is slightly elliptical and leans right in this illustration.

const CENTER := Vector2(1448, 200)
const RADII := Vector2(172, 157)
const BEAM_Y := 58.0
const GUIDE_Y := BEAM_Y + 14.0
const WING := preload("res://prologue-asset-pack-v1/props/castle-steam-gallery.png")
const DISTANCE_TINT := Color("d2dcfa")
const WING_SCALE := 0.164
# Register the gallery by its floor beam. The left arch opens onto the bridge.
const ART_OFFSET := Vector2(0, BEAM_Y / WING_SCALE) - Vector2(792, 810)
const FLUE := (ART_OFFSET + Vector2(1348, 306)) * WING_SCALE
const LUG_Y := BEAM_Y + (947 - 810) * WING_SCALE
const LUG_X := 517 * WING_SCALE
const IRON := Color("302b47")
const BRONZE := Color("956041")
const BRASS := Color("d69a55")
const FIXED_START := Vector2(1188, 256)
const FIXED_END := Vector2(1253, 256)
const WING_START := FIXED_END - CENTER
const WING_END := Vector2(-107, 56)


static func pose(angle: float) -> Transform2D:
	return Transform2D(angle, CENTER)


static func _rail_space(v: Vector2) -> Vector2:
	return Vector2(v.x - 0.14 * v.y, v.y) / RADII


static func contact(angle: float, side: int) -> Vector2:
	# Intersect the guide axle line with the painted ellipse. Only the two
	# short end fittings slide. The towers and their spacing stay rigid.
	var origin := _rail_space(Vector2(0, GUIDE_Y).rotated(angle))
	var axis := _rail_space(Vector2.RIGHT.rotated(angle))
	var a := axis.length_squared()
	var b := axis.dot(origin)
	var span := sqrt(maxf(0, b * b - a * (origin.length_squared() - 1.0)))
	return Vector2((-b + side * span) / a, GUIDE_Y)


static func lower_contact(angle: float, side: int) -> Vector2:
	# A radial follower allows for the foreshortened rail without stretching
	# the painted building. Its pin stays on the track even during inversion.
	var ray := Vector2(side * 0.26, 1.0)
	return ray / _rail_space(ray.rotated(angle)).length()


static func _strut(canvas: Node2D, start: Vector2, end: Vector2, tint: Color) -> void:
	var normal := (end - start).normalized().orthogonal()
	var sleeve := start.lerp(end, 0.52)
	canvas.draw_line(start, end, IRON * tint, 7, true)
	canvas.draw_line(start, end, BRASS * tint, 3, true)
	canvas.draw_line(start, sleeve, IRON * tint, 11, true)
	canvas.draw_line(start, sleeve, BRONZE * tint, 8, true)
	canvas.draw_line(start + normal, sleeve + normal, BRASS * tint, 2, true)
	for pin in [start.lerp(sleeve, 0.2), sleeve]:
		canvas.draw_line(pin - normal * 5, pin + normal * 5, BRASS * tint, 2.5, true)


static func _guide(canvas: Node2D, point: Vector2, side: int, angle: float, tint: Color) -> void:
	# A low, capped guide clears the walking surface, including the left doorway.
	var socket := Vector2(side * 122, BEAM_Y)
	var heel := socket + Vector2(0, GUIDE_Y - BEAM_Y)
	canvas.draw_line(socket, heel, IRON * tint, 9, true)
	canvas.draw_line(socket, point, IRON * tint, 5, true)
	canvas.draw_line(socket, point, BRONZE * tint, 2, true)
	_strut(canvas, heel, point, tint)
	canvas.draw_circle(point, 9, IRON * tint, true, -1, true)
	canvas.draw_circle(point, 7.4, BRONZE * tint, true, -1, true)
	canvas.draw_arc(point, 6.4, PI, TAU - 0.3, 12, BRASS * tint, 1.4, true)
	canvas.draw_circle(point, 2.4, IRON * tint, true, -1, true)
	var rivet := point + Vector2.from_angle(-angle * RADII.y / 7.4) * 4.5
	canvas.draw_circle(rivet, 1.3, BRASS * tint, true, -1, true)


static func _roller(canvas: Node2D, point: Vector2, angle: float, tint: Color) -> void:
	# The axle travels with the carriage. The spokes roll back against the
	# stationary outer track, independently of the gallery's own rotation.
	var spin := -angle * RADII.y / 10.0
	canvas.draw_circle(point, 12, IRON * tint, true, -1, true)
	canvas.draw_circle(point, 10, BRONZE * tint, true, -1, true)
	canvas.draw_circle(point, 7.6, IRON * tint, true, -1, true)
	for i in 3:
		var spoke := Vector2.from_angle(spin + i * PI / 3.0) * 8
		canvas.draw_line(point - spoke, point + spoke, Color("b47b45") * tint, 1.9, true)
	canvas.draw_arc(point, 9, 2.9, 5.95, 18, BRASS * tint, 1.5, true)
	canvas.draw_circle(point, 3.4, BRASS * tint, true, -1, true)
	canvas.draw_circle(point, 1.5, BRONZE * tint, true, -1, true)


static func draw_fixed(canvas: Node2D, tint := Color.WHITE) -> void:
	# Turn the painted slit above the landing into a doorway at the same scale
	# as the lit arch across the bridge.
	for inset in [0, 2]:
		var half_width: float = 10.0 - inset
		var sill := FIXED_START.y - 2.0
		var arch := Vector2(FIXED_START.x, sill - 18.0)
		var paint := Color("202b57") if inset == 0 else Color("efae54")
		canvas.draw_rect(Rect2(arch.x - half_width, arch.y, half_width * 2, sill - arch.y), paint * tint)
		canvas.draw_circle(arch, half_width, paint * tint, true, -1, true)
	canvas.draw_line(FIXED_START - Vector2(0, 26), FIXED_START - Vector2(0, 18), Color("725043") * tint, 1.2, true)
	canvas.draw_line(FIXED_START - Vector2(8, 18), FIXED_START + Vector2(8, -18), Color("725043") * tint, 1.2, true)
	# A bracket under the landing ties the walkway to the tower masonry.
	canvas.draw_line(Vector2(1222, 277), Vector2(1246, 257), Color("302947") * tint, 4, true)
	canvas.draw_line(Vector2(1223, 275), Vector2(1246, 256), Color("916047") * tint, 1.2, true)
	_draw_span(canvas, FIXED_START, FIXED_END, tint)
	# A matching pair of little bridge lamps makes the split readable at dawn.
	_lamp(canvas, FIXED_END - Vector2(5, 0), tint)


static func draw_carriage(canvas: Node2D, angle: float, tint := Color.WHITE) -> void:
	# The road revisit after inversion has no projecting approach span.
	if cos(angle) > 0.0:
		_draw_span(canvas, WING_START, WING_END, tint)
		_lamp(canvas, WING_START + Vector2(5, 0), tint)
	for side in [-1, 1]:
		var shoe := contact(angle, side)
		var foot := lower_contact(angle, side)
		var lug := Vector2(side * LUG_X, LUG_Y)
		var brace := Vector2(side * 32, BEAM_Y + 19)
		# The lower trestles carry the floor directly to the rail. Draw behind
		# the artwork so the rods terminate inside its painted brass sockets.
		_guide(canvas, shoe, side, angle, tint)
		canvas.draw_line(brace, foot, IRON * tint, 6, true)
		canvas.draw_line(brace, foot, BRONZE * tint, 2, true)
		_strut(canvas, lug, foot, tint)
		canvas.draw_circle(lug, 3.6, BRASS * tint, true, -1, true)
		_roller(canvas, foot, angle, tint)


static func _lamp(canvas: Node2D, foot: Vector2, tint: Color) -> void:
	var light := foot - Vector2(0, 15)
	canvas.draw_line(foot, light, Color("6b4641") * tint, 2.4, true)
	canvas.draw_circle(light, 6, Color("ffac4728") * tint, true, -1, true)
	canvas.draw_circle(light, 3.3, Color("b47345") * tint, true, -1, true)
	canvas.draw_circle(light, 2, Color("ffe89b") * tint, true, -1, true)


static func draw_steam(canvas: Node2D, angle: float, time: float, tint := Color.WHITE) -> void:
	if cos(angle) <= 0.0:
		return
	# The chimney travels with the wing, but the air rises in world space.
	# Overlapping translucent brush dabs drift left and dissipate above the roof.
	var source := pose(angle) * FLUE
	for i in 32:
		var age := fposmod(time * 0.14 + i / 32.0, 1.0)
		var curl := sin(time * 1.2 - age * 8.0)
		var point := source + Vector2(-36 * age * age + curl * age * 6, -55 * age)
		var ink := Color("ffd6bc") * tint
		ink.a = 0.11 * (1.0 - age) * (0.83 + 0.17 * curl)
		canvas.draw_circle(point, 3.2 + age * 10, ink, true, -1, true)


static func _draw_span(canvas: Node2D, start: Vector2, finish: Vector2, tint: Color) -> void:
	var brass := Color("be854f") * tint
	canvas.draw_line(start, finish, Color("302c4c") * tint, 7, true)
	canvas.draw_line(start, finish, Color("835243") * tint, 2, true)
	canvas.draw_line(start - Vector2(0, 7), finish - Vector2(0, 7), brass, 1.6, true)
	var bays := maxi(1, roundi(start.distance_to(finish) / 14.0))
	for index in range(1, bays):
		var post := start.lerp(finish, float(index) / bays)
		canvas.draw_line(post, post - Vector2(0, 7), brass, 1.6, true)
	for end in [start, finish]:
		canvas.draw_line(end, end - Vector2(0, 7), brass, 1.6, true)
