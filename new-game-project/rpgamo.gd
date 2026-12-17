extends Area2D

@onready var explosion: Area2D = $Explosion
@onready var explosion_collision: CollisionShape2D = $Explosion/CollisionShape2D
@onready var trail: Line2D = $Trail
@onready var explosion_circle: Line2D = $ExplosionCircle
@export var speed: float = 850.0
@export var damage: float = 80.0
@export var explosion_radius: float = 160.0
@export var max_distance: float = 1000.0
@export var trail_length: int = 15
@export var knockback_force: float = 1200.0
@export var explosion_duration: float = 0.35

var weapon_id: String = ""
var direction := Vector2.UP
var distance_travelled := 0.0
var exploded := false
var trail_points: Array[Vector2] = []

func _ready():
	show()
	var curve = Curve.new()
	curve.add_point(Vector2(0.0, 1.0))
	curve.add_point(Vector2(1.0, 0.0))
	trail.width_curve = curve
	body_entered.connect(_on_body_entered)

	trail.top_level = true

	explosion.monitoring = false
	explosion_collision.disabled = true
	explosion_collision.shape = explosion_collision.shape.duplicate()
	explosion_collision.shape.radius = explosion_radius

	explosion_circle.hide()
	draw_explosion_circle()

func setup(new_direction: Vector2):
	direction = new_direction.normalized()
	rotation = direction.angle() + PI / 2

func _physics_process(delta):
	if exploded:
		return

	var movement = direction * speed * delta
	global_position += movement
	distance_travelled += movement.length()

	update_trail()

	if distance_travelled >= max_distance:
		explode()

func update_trail():
	if not is_instance_valid(trail):
		return

	trail_points.push_front(trail.to_local(global_position))

	while trail_points.size() > trail_length:
		trail_points.pop_back()

	trail.clear_points()

	for point in trail_points:
		trail.add_point(point)

func draw_explosion_circle():
	explosion_circle.clear_points()

	for i in range(65):
		var angle = TAU * i / 64.0
		explosion_circle.add_point(Vector2(cos(angle), sin(angle)) * explosion_radius)

	explosion_circle.closed = true
	explosion_circle.width = 8.0
	explosion_circle.default_color = Color("#E64A19")
	explosion_circle.begin_cap_mode = Line2D.LINE_CAP_ROUND
	explosion_circle.end_cap_mode = Line2D.LINE_CAP_ROUND

func _on_body_entered(_body):
	if exploded:
		return

	explode()

func explode():
	if exploded:
		return
	var player = get_tree().get_first_node_in_group("player")

	if player and player.has_method("screen_shake"):
		player.screen_shake(20)
		exploded = true
	set_physics_process(false)
	monitoring = false
	$CollisionShape2D.set_deferred("disabled", true)

	$Sprite2D.hide()
	trail.hide()

	explosion.global_position = global_position
	explosion_collision.global_position = global_position

	var query = PhysicsShapeQueryParameters2D.new()
	query.shape = explosion_collision.shape
	query.transform = explosion_collision.global_transform
	query.collision_mask = 0xFFFFFFFF
	query.collide_with_bodies = true
	query.collide_with_areas = true
	query.exclude = [get_rid()]

	var results = get_world_2d().direct_space_state.intersect_shape(query, 128)
	var hit_targets: Array = []

	for result in results:
		var target = result["collider"]

		while target != null and not target.is_in_group("enemies") and not target.is_in_group("player"):
			target = target.get_parent()

		if target == null or target in hit_targets:
			continue

		hit_targets.append(target)

		var knockback_direction = (target.global_position - global_position).normalized()

		if knockback_direction == Vector2.ZERO:
			knockback_direction = Vector2.RIGHT

		if target.has_method("take_damage"):
			target.take_damage(damage)

		if target.has_method("apply_knockback"):
			target.apply_knockback(knockback_direction, knockback_force)

	explosion_circle.global_position = global_position
	explosion_circle.scale = Vector2.ONE
	explosion_circle.modulate = Color.WHITE
	explosion_circle.show()

	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(explosion_circle, "scale", Vector2(1.35, 1.35), explosion_duration)
	tween.tween_property(explosion_circle, "modulate:a", 0.0, explosion_duration)

	await tween.finished
	queue_free()
