extends Control

var target: Node2D = null
var player: Node2D = null

@export var edge_margin: float = 65.0

var arrow_position := Vector2.ZERO
var arrow_angle := 0.0

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func set_target(new_target: Node2D):
	target = new_target
	player = get_tree().get_first_node_in_group("player")

func _process(_delta):
	if not is_instance_valid(target) or not is_instance_valid(player):
		hide()
		return

	var camera = get_viewport().get_camera_2d()
	if camera == null:
		hide()
		return

	var target_screen = get_viewport().get_canvas_transform() * target.global_position
	var screen_size = get_viewport_rect().size

	if Rect2(Vector2.ZERO, screen_size).has_point(target_screen):
		hide()
		return

	show()

	var center = screen_size / 2.0
	var direction = (target_screen - center).normalized()
	var half_size = center - Vector2(edge_margin, edge_margin)

	var distance = min(
		half_size.x / max(abs(direction.x), 0.001),
		half_size.y / max(abs(direction.y), 0.001)
	)

	arrow_position = center + direction * distance
	arrow_angle = direction.angle()

	queue_redraw()

func _draw():
	draw_set_transform(arrow_position, arrow_angle)

	var points = PackedVector2Array([
		Vector2(20, 0),
		Vector2(-12, -12),
		Vector2(-7, 0),
		Vector2(-12, 12)
	])

	draw_colored_polygon(points, Color.WHITE)
	draw_polyline(points, Color.BLACK, 2.0, true)

	draw_set_transform(Vector2.ZERO)
