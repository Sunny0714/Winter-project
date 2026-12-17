extends Area2D

@onready var trail: Line2D = $Trail

@export var speed: float = 2000.0
@export var damage: float = 7.0
@export var max_distance: float = 1000.0
@export var trail_length: int = 100
@export var trail_min_delay: float = 0.03
@export var trail_max_delay: float = 0.15
@export var smg_max_damage: float = 14.0
@export var smg_min_damage: float = 9.0
@export var smg_spread: float = 5.0

var rand_distance: float = randf_range(400.0, 550.0)
var knockback: float = 0.0
var weapon_id: String = ""
var direction := Vector2.UP
var distance_travelled := 0.0
var trail_active := false
var trail_points: Array[Vector2] = []
var starting_damage: float = 7.0
var has_hit := false


func _ready():
	show()
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	add_to_group("bullets")

	match weapon_id:
		"mp5":
			damage = smg_max_damage
			starting_damage = smg_max_damage
			knockback = 30.0
			trail.width = 7.0
			speed = 3200.0
			max_distance = rand_distance

		"pistol":
			damage = 7.0
			starting_damage = 7.0
			knockback = 60.0
			trail.width = 2.0
			speed = 2000.0
			max_distance = 1000.0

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

	if weapon_id == "mp5":
		direction = direction.rotated(
			deg_to_rad(randf_range(-smg_spread, smg_spread))
		)

	rotation = direction.angle() + PI / 2


func _physics_process(delta):
	var movement = direction * speed * delta

	global_position += movement
	distance_travelled += movement.length()

	if weapon_id == "mp5":
		var progress = clampf(distance_travelled / max_distance, 0.0, 1.0)
		damage = lerpf(smg_max_damage, smg_min_damage, progress)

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

func hit_enemy(enemy: Node, hit_position: Vector2 = Vector2.ZERO):
	if has_hit or not is_instance_valid(enemy):
		return
	if enemy.is_in_group("enemy_mirror_hitboxes"):
		var mirror_hitbox = enemy
		enemy = mirror_hitbox.get_parent()
		if not is_instance_valid(enemy):
			return
		hit_position = mirror_hitbox.global_position
	elif hit_position == Vector2.ZERO:
		hit_position = enemy.global_position
	if not enemy.is_in_group("enemies"):
		return
	has_hit = true
	if enemy.has_method("take_damage"):
		enemy.take_damage(damage)
	if enemy.has_method("spawn_splat_at"):
		enemy.spawn_splat_at(hit_position, direction)
	elif enemy.has_method("spawn_splat"):
		enemy.spawn_splat(direction)
	if enemy.has_method("apply_knockback"):
		enemy.apply_knockback(direction, knockback)
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	queue_free()


func _on_area_entered(area):
	if has_hit or not is_instance_valid(area):
		return

	if area.is_in_group("enemy_mirror_hitboxes"):
		hit_enemy(area, area.global_position)


func _on_body_entered(body):
	if has_hit or not is_instance_valid(body):
		return

	if body.is_in_group("airdrops"):
		has_hit = true
		queue_free()
		return

	hit_enemy(body, body.global_position)
