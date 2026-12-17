extends Area2D

@onready var trail: Line2D = $Trail

@export var speed: float = 2500.0
@export var damage: float = 85.0
@export var max_distance: float = 1400.0
@export var trail_length: int = 15
@export var min_damage_multiplier: float = 0.3
@export var max_damage_multiplier: float = 1.7

var weapon_id: String = ""
var direction := Vector2.UP
var distance_travelled := 0.0
var trail_points: Array[Vector2] = []
var has_hit := false

func _ready():
	show()
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)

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

	var distance_ratio = clampf(distance_travelled / max_distance, 0.0, 1.0)
	var damage_multiplier = lerpf(min_damage_multiplier, max_damage_multiplier, distance_ratio)
	var final_damage = damage * damage_multiplier

	if enemy.has_method("take_damage"):
		enemy.take_damage(final_damage, 2)

	if enemy.has_method("spawn_splat"):
		enemy.spawn_splat(direction)

	if enemy.has_method("apply_knockback"):
		enemy.apply_knockback(direction, 35.0)

	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	queue_free()


func _on_body_entered(body):
	if has_hit or not is_instance_valid(body):
		return

	if body.is_in_group("airdrops"):
		explode()
		return

	hit_enemy(body)


func _on_area_entered(area):
	if has_hit or not is_instance_valid(area):
		return

	if area.is_in_group("enemy_mirror_hitboxes"):
		hit_enemy(area)


func explode():
	if has_hit:
		return

	has_hit = true
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	queue_free()
