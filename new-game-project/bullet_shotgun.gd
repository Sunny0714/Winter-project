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

var weapon_id := "shotgun"
var direction := Vector2.UP
var distance_travelled := 0.0
var shot_id := 0
var player: Node2D
var trail_active := false
var trail_points: Array[Vector2] = []
var has_hit := false


func _ready():
	show()
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)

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

	get_tree().create_timer(
		randf_range(trail_min_delay, trail_max_delay)
	).timeout.connect(_on_trail_delay_finished)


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

	var final_damage = damage

	if is_instance_valid(player):
		var distance = player.global_position.distance_to(enemy.global_position)
		var proximity = 1.0 - clampf(distance / proximity_range, 0.0, 1.0)
		var multiplier = lerpf(1.0, max_damage_multiplier, proximity)
		final_damage *= multiplier

	if enemy.has_method("take_damage"):
		enemy.take_damage(final_damage, shot_id)

	if enemy.has_method("spawn_splat"):
		enemy.spawn_splat(direction)

	if enemy.has_method("apply_knockback"):
		enemy.apply_knockback(direction, 900.0)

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
