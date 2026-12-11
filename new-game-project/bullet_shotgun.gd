extends Area2D

@onready var trail: Line2D = $Trail

@export var speed: float = 2600.0
@export var damage: float = 2.0
@export var max_distance: float = 375.0
@export var proximity_range: float = 500.0
@export var max_damage_multiplier: float = 5.4
@export var trail_length: int = 100
@export var trail_min_delay: float = 0.02
@export var trail_max_delay: float = 0.10

var direction := Vector2.UP
var distance_travelled := 0.0
var shot_id := 0
var player: Node2D
var trail_active := false
var trail_points: Array[Vector2] = []

func _ready():
	show()
	body_entered.connect(_on_body_entered)
	player = get_tree().root.find_child("Player", true, false)

	trail.top_level = true
	trail.hide()
	trail.width = 3.0
	trail.begin_cap_mode = Line2D.LINE_CAP_NONE
	trail.end_cap_mode = Line2D.LINE_CAP_NONE
	trail.joint_mode = Line2D.LINE_JOINT_SHARP

	var curve = Curve.new()
	curve.add_point(Vector2(0.0, 1.0))
	curve.add_point(Vector2(0.2, 0.15))
	curve.add_point(Vector2(1.0, 0.15))
	trail.width_curve = curve

	get_tree().create_timer(randf_range(trail_min_delay, trail_max_delay)).timeout.connect(_on_trail_delay_finished)

func setup(new_direction: Vector2, new_shot_id: int = 0):
	direction = new_direction.normalized()
	shot_id = new_shot_id
	rotation = direction.angle() + PI / 2

func _physics_process(delta):
	var movement = direction * speed * delta
	global_position += movement
	distance_travelled += movement.length()

	update_trail()

	if distance_travelled >= max_distance:
		queue_free()

func _on_trail_delay_finished():
	if not is_instance_valid(self):
		return

	trail_active = true
	trail.show()

func update_trail():
	if not trail_active:
		return

	trail_points.push_front(trail.to_local(global_position))

	while trail_points.size() > trail_length:
		trail_points.pop_back()

	trail.clear_points()

	for point in trail_points:
		trail.add_point(point)

func _on_body_entered(body):
	if not body.is_in_group("enemies"):
		return
	if body.is_in_group("airdrops"):
		queue_free()

	var final_damage = damage

	if is_instance_valid(player):
		var distance = player.global_position.distance_to(body.global_position)
		var proximity = 1.0 - clampf(distance / proximity_range, 0.0, 1.0)
		var multiplier = lerpf(1.0, max_damage_multiplier, proximity)
		final_damage *= multiplier

	if body.has_method("take_damage"):
		body.take_damage(final_damage, shot_id)

	if body.has_method("apply_knockback"):
		body.apply_knockback(direction, 900.0)

	queue_free()
