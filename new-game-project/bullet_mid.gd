extends Area2D

@onready var trail: Line2D = $Trail

@export var speed: float = 2100.0
@export var damage: float = 11.0
@export var max_distance: float = 1200.0
@export var trail_length: int = 5
@export var trail_min_delay: float = 0.03
@export var trail_max_delay: float = 0.15

var weapon_id: String = ""
var knockback: float = 0
var direction := Vector2.UP
var distance_travelled := 0.0
var trail_points: Array[Vector2] = []
var trail_active := false

func _ready():
	show()
	body_entered.connect(_on_body_entered)

	match weapon_id:
		"ak47":
			damage = 13.0
			knockback = 150.0
			trail.width = 5.0
			max_distance = randf_range(1150.0, 1300.0)
		"m4":
			damage = 11.0
			knockback = 210.0
			trail.width = 3.0
			max_distance = 1200.0

	trail.top_level = true
	trail.hide()
	trail.begin_cap_mode = Line2D.LINE_CAP_NONE
	trail.end_cap_mode = Line2D.LINE_CAP_NONE
	trail.joint_mode = Line2D.LINE_JOINT_SHARP

	var curve = Curve.new()
	curve.add_point(Vector2(0.0, 1.0))
	curve.add_point(Vector2(0.2, 0.15))
	curve.add_point(Vector2(1.0, 0.15))
	trail.width_curve = curve

	get_tree().create_timer(randf_range(trail_min_delay, trail_max_delay)).timeout.connect(_on_trail_delay_finished)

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
	if body.is_in_group("airdrops"):
		queue_free()
	if body.is_in_group("enemies"):
		if body.has_method("take_damage"):
			body.take_damage(damage)
			body.spawn_splat(direction)
		if body.has_method("apply_knockback"):
			body.apply_knockback(direction, knockback)
		queue_free()
