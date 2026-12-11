
extends Area2D

@onready var trail: Line2D = $Trail

@export var speed: float = 2500.0
@export var damage: float = 85.0
@export var max_distance: float = 1400.0
@export var trail_length: int = 15

@export var min_damage_multiplier: float = 0.3
@export var max_damage_multiplier: float = 1.7

var direction := Vector2.UP
var distance_travelled := 0.0
var trail_points: Array[Vector2] = []
var hit_targets: Array[Node2D] = []
var max_targets := 2

func _ready():
	show()
	body_entered.connect(_on_body_entered)

	trail.top_level = true
	trail.begin_cap_mode = Line2D.LINE_CAP_NONE
	trail.end_cap_mode = Line2D.LINE_CAP_NONE
	trail.joint_mode = Line2D.LINE_JOINT_SHARP

	var curve = Curve.new()
	curve.add_point(Vector2(0.0, 1.0))
	curve.add_point(Vector2(1.0, 0.0))
	trail.width_curve = curve

func setup(new_direction: Vector2):
	direction = new_direction.normalized()
	rotation = direction.angle() + PI / 2

func _physics_process(delta):
	var movement = direction * speed * delta
	global_position += movement
	distance_travelled += movement.length()

	update_trail()

	if distance_travelled >= max_distance:
		queue_free()

func update_trail():
	trail_points.push_front(trail.to_local(global_position))

	while trail_points.size() > trail_length:
		trail_points.pop_back()

	trail.clear_points()

	for point in trail_points:
		trail.add_point(point)

func _on_body_entered(body):
	if body.is_in_group("airdrops"):
		explode()
		return

	if not body.is_in_group("enemies"):
		return

	if body.has_method("take_damage"):
		var distance_ratio = clampf(distance_travelled / max_distance, 0.0, 1.0)
		var damage_multiplier = lerpf(min_damage_multiplier, max_damage_multiplier, distance_ratio)
		var final_damage = damage * damage_multiplier
		body.take_damage(final_damage, 2)

	if body.has_method("spawn_splat"):
		body.spawn_splat(direction)

	if body.has_method("apply_knockback"):
		body.apply_knockback(direction, 35.0)

	set_deferred("monitoring", false)
	queue_free()

func explode():
	set_deferred("monitoring", false)
	queue_free()
