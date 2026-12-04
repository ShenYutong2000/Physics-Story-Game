extends Node2D
## Moving witness marks on the exposed collar, behind the fixed crank arm.

var angle := 0.0


func advance(delta: float, speed: float) -> void:
	if speed <= 0.0:
		return
	angle = fposmod(angle + delta * speed * 5.2, TAU)
	queue_redraw()


func _draw() -> void:
	draw_arc(Vector2.ZERO, 56, 2.65, 5.05, 32, Color("392e3a"), 7, true)
	draw_arc(Vector2.ZERO, 59, 2.65, 5.05, 32, Color("a67549"), 2, true)
	for index in 10:
		var phase := fposmod(angle + index * TAU / 10.0, TAU)
		if phase > 2.69 and phase < 5.01:
			var direction := Vector2.from_angle(phase)
			draw_line(direction * 52, direction * 59, Color("e0a76a"), 2, true)
