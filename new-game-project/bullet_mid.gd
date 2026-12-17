extends Area2D

@onready var trail: Line2D = $Trail

@export var speed: float = 2100.0
@export var damage: float = 11.0
@export var max_distance: float = 1200.0
@export var trail_length: int = 5
@export var trail_min_delay: float = 0.03
@export var trail_max_delay: float = 0.15

var weapon_id: String = ""
var knockback: float = 0.0
var direction := Vector2.UP
var distance_travelled := 0.0
var trail_points: Array[Vector2] = []
var trail_active := false
var has_hit := false

func _ready():
	show()

	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)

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

	get_tree().create_timer(
		randf_range(trail_min_delay, trail_max_delay)
	).timeout.connect(_on_trail_delay_finished)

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

func hit_enemy(enemy: Node):
	if has_hit or not is_instance_valid(enemy):
		return

	if enemy.is_in_group("enemy_mirror_hitboxes"):
		enemy = enemy.get_meta("original_enemy", null)

	if not is_instance_valid(enemy):
		return

	if not enemy.is_in_group("enemies"):
		return

	has_hit = true

	if enemy.has_method("take_damage"):
		enemy.take_damage(damage)

	if enemy.has_method("spawn_splat"):
		enemy.spawn_splat(direction)

	if enemy.has_method("apply_knockback"):
		enemy.apply_knockback(direction, knockback)

	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	queue_free()

func _on_body_entered(body):
	if has_hit or not is_instance_valid(body):
		return

	if body.is_in_group("airdrops"):
		has_hit = true
		queue_free()
		return

	hit_enemy(body)

func _on_area_entered(area):
	if has_hit or not is_instance_valid(area):
		return

	if area.is_in_group("enemy_mirror_hitboxes"):
		hit_enemy(area)
