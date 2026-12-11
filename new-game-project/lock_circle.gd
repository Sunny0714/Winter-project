extends Control

var needle_angle: float = 0.0
var target_angle: float = 0.0
var target_width: float = 0.5

func set_state(new_needle_angle: float, new_target_angle: float, new_target_width: float):
	needle_angle = new_needle_angle
	target_angle = new_target_angle
	target_width = new_target_width
	queue_redraw()

func _draw():
	var radius = min(size.x, size.y) / 2.0 - 10.0
	var center = size / 2.0

	draw_arc(center, radius, 0, TAU, 100, Color.GRAY, 8.0)

	var start_angle = target_angle - target_width / 2.0
	var end_angle = target_angle + target_width / 2.0

	draw_arc(center, radius, start_angle, end_angle, 30, Color.GREEN, 10.0)

	var needle_end = center + Vector2.RIGHT.rotated(needle_angle) * radius
	draw_line(center, needle_end, Color.WHITE, 4.0)
	draw_circle(needle_end, 6.0, Color.WHITE)
