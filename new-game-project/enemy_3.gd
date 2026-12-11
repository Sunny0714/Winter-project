extends CharacterBody2D

@export var coin_scene: PackedScene
@export var min_health: float = 350.0
@export var max_health: float = 400.0
@export var vision_range: float = 650.0
@export var move_speed: float = 75.0
@export var contact_damage: float = 30.0
@export var knockback_force: float = 600.0
@export var hit_cooldown: float = 0.4
@export var damage_number_scene: PackedScene
@export var knockback_decay: float = 1800.0
@export var knockback_factor: float = 1.0
@export var dash_speed: float = 3000.0
@export var dash_duration: float = 0.2
@export var dash_mini_interval: float = 3.0
@export var dash_max_interval: float = 7.0
@export var splat_line_count: int = 12
@export var splat_min_length: float = 12.0
@export var splat_max_length: float = 35.0
@export var splat_min_width: float = 3.5
@export var splat_max_width: float = 5.5
@export var splat_duration: float = 0.22
@export var dash_hit_radius: float = 45.0

@onready var sprite = $Sprite2D
@onready var health_bar = $HealthBar

var dash_hit_player := false
var dash_hit_shield := false
var is_dashing := false
var dash_direction := Vector2.ZERO
var normal_speed: float
var original_collision_layer: int
var original_collision_mask: int
var shotgun_pellet_counts := {}
var shotgun_damage_totals := {}
var shotgun_damage_timers := {}
var shotgun_damage_generation := {}

var flash_id := 0
var health: float
var player: Node2D
var slow_multiplier: float = 1.0
var is_slowed := false
var aggroed := false
var dead := false
var can_hit := true
var frozen := false
var knockback_velocity := Vector2.ZERO


func _ready():
	add_to_group("enemy")
	add_to_group("enemies")

	normal_speed = move_speed
	collision_mask |= 4
	original_collision_layer = collision_layer
	original_collision_mask = collision_mask

	player = get_tree().root.find_child("Player", true, false)

	health = randf_range(min_health, max_health)
	health_bar.max_value = max_health
	health_bar.value = health
	health_bar.visible = false

	start_dash_timer()


func _physics_process(delta):
	if dead:
		return

	if frozen:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	if not is_instance_valid(player):
		player = get_tree().root.find_child("Player", true, false)
		if not is_instance_valid(player):
			return

	var look_dir = (player.global_position - global_position).normalized()
	sprite.rotation = look_dir.angle() - deg_to_rad(90)

	if is_dashing:
		var dash_start = global_position

		velocity = dash_direction * dash_speed
		move_and_slide()

		for i in range(get_slide_collision_count()):
			var collider = get_slide_collision(i).get_collider()

			if collider is Node and collider.is_in_group("shield_barrier"):
				dash_hit_shield = true
				velocity = Vector2.ZERO
				break

		if not dash_hit_player and not dash_hit_shield and is_instance_valid(player):
			var dash_end = global_position
			var segment = dash_end - dash_start

			if segment.length_squared() > 0:
				var t = clampf((player.global_position - dash_start).dot(segment) / segment.length_squared(), 0.0, 1.0)
				var closest_point = dash_start + segment * t

				if closest_point.distance_to(player.global_position) <= dash_hit_radius:
					dash_hit_player = true
					_do_hit(player)

		return

	var dist = global_position.distance_to(player.global_position)

	if not aggroed and dist > vision_range:
		velocity = knockback_velocity
		move_and_slide()
		knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, knockback_decay * delta)
		return

	if dist > 0:
		var direction = (player.global_position - global_position).normalized()
		velocity = direction * move_speed * slow_multiplier
	else:
		velocity = Vector2.ZERO

	velocity += knockback_velocity
	knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, knockback_decay * delta)

	move_and_slide()

	if can_hit:
		for i in range(get_slide_collision_count()):
			if get_slide_collision(i).get_collider() == player:
				_do_hit(player)
				break


func take_damage(amount: float, shot_id: int = 0):
	if dead or amount <= 0:
		return

	aggroed = true
	flash_red()
	health_bar.visible = true

	if shot_id == 0:
		health = clampf(health - amount, 0.0, max_health)
		show_damage_number(amount, Color.WHITE, "")
		health_bar.value = health

		if health <= 0:
			die()
		return

	if shot_id == 2:
		health = clampf(health - amount, 0.0, max_health)
		var intensity = clampf((amount / 144.5 - 0.3) / 1.4, 0.0, 1.0)
		var damage_color = Color.WHITE.lerp(Color(1.0, 0.55, 0.05), intensity * 1.5)
		var suffix = "!" if amount >= 120.0 else ""
		show_damage_number(amount, damage_color, suffix)
		health_bar.value = health

		if health <= 0:
			die()
		return

	if not shotgun_damage_totals.has(shot_id):
		shotgun_damage_totals[shot_id] = 0.0
		shotgun_pellet_counts[shot_id] = 0
		shotgun_damage_generation[shot_id] = 0

	shotgun_damage_totals[shot_id] += amount
	shotgun_pellet_counts[shot_id] += 1
	shotgun_damage_generation[shot_id] += 1

	var current_generation = shotgun_damage_generation[shot_id]

	shotgun_damage_timers.erase(shot_id)

	var timer = get_tree().create_timer(0.08)
	shotgun_damage_timers[shot_id] = timer

	timer.timeout.connect(func():
		if not is_instance_valid(self) or dead:
			return

		if not shotgun_damage_totals.has(shot_id):
			return

		if shotgun_damage_generation[shot_id] != current_generation:
			return

		var total = shotgun_damage_totals[shot_id]
		var hits = shotgun_pellet_counts[shot_id]

		shotgun_damage_totals.erase(shot_id)
		shotgun_pellet_counts.erase(shot_id)
		shotgun_damage_timers.erase(shot_id)
		shotgun_damage_generation.erase(shot_id)

		health = clampf(health - total, 0.0, max_health)

		var intensity = clampf(float(hits - 3) / 13.0, 0.0, 1.0)
		var damage_color = Color.WHITE.lerp(Color(1.0, 0.55, 0.05), intensity)
		var suffix = "!" if hits >= 16 else ""

		show_damage_number(total, damage_color, suffix)
		health_bar.value = health

		if health <= 0:
			die()
	)


func show_damage_number(amount: float, number_color: Color = Color.WHITE, suffix: String = ""):
	if damage_number_scene == null:
		return

	var number = damage_number_scene.instantiate()
	get_tree().current_scene.add_child(number)
	number.global_position = global_position + Vector2(0, -40)

	if number.has_method("setup"):
		number.setup(amount, false)

	number.scale = Vector2.ONE * clampf(amount / 5.0, 1.0, 2.0)

	if number is Label:
		number.text = str(roundi(amount)) + suffix
		number.add_theme_color_override("font_color", number_color)
	elif number is RichTextLabel:
		number.text = "[color=#%s]%d%s[/color]" % [number_color.to_html(false), roundi(amount), suffix]


func die():
	if dead:
		return

	spawn_splat(Vector2.RIGHT.rotated(sprite.rotation + deg_to_rad(90)))
	dead = true
	drop_coin()
	queue_free()


func flash_red():
	flash_id += 1
	var current_id = flash_id
	sprite.modulate = Color(1, 0.3, 0.3)

	await get_tree().create_timer(0.1).timeout

	if not is_instance_valid(sprite):
		return

	if current_id == flash_id:
		sprite.modulate = Color.WHITE


func set_frozen(state: bool):
	frozen = state
	velocity = Vector2.ZERO

	if frozen and is_dashing:
		end_dash()


func _do_hit(body):
	if frozen or dead or not can_hit:
		return

	can_hit = false
	aggroed = true

	if body.has_method("take_damage"):
		body.take_damage(contact_damage)

	if body.has_method("apply_knockback"):
		var push_dir = (body.global_position - global_position).normalized()
		body.apply_knockback(push_dir, knockback_force)

	await get_tree().create_timer(hit_cooldown).timeout

	if is_instance_valid(self):
		can_hit = true


func apply_knockback(direction: Vector2, force: float):
	if dead:
		return

	knockback_velocity = direction.normalized() * force * knockback_factor
	aggroed = true


func apply_slow(amount: float, element: String = "water"):
	slow_multiplier = amount
	is_slowed = true


func remove_slow():
	slow_multiplier = 1.0
	is_slowed = false
	sprite.modulate = Color.WHITE


func spawn_splat(direction: Vector2):
	var splat = Node2D.new()
	splat.global_position = global_position
	get_tree().current_scene.add_child(splat)

	var center_angle = direction.angle()

	for i in range(splat_line_count):
		var angle = center_angle + deg_to_rad(randf_range(-65.0, 65.0))
		var distance = randf_range(splat_min_length, splat_max_length)
		var final_point = Vector2.RIGHT.rotated(angle) * distance

		var line = Line2D.new()
		line.width = randf_range(splat_min_width, splat_max_width)
		line.default_color = Color(0.65, 0.015, 0.025, 0.95)
		line.begin_cap_mode = Line2D.LINE_CAP_ROUND
		line.end_cap_mode = Line2D.LINE_CAP_ROUND
		line.add_point(Vector2.ZERO)
		line.add_point(Vector2.ZERO)
		splat.add_child(line)

		var tween = splat.create_tween()
		tween.tween_method(
			func(progress: float):
				if not is_instance_valid(line):
					return

				var tail: float
				var head: float

				if progress <= 1.0:
					tail = 0.0
					head = progress * distance
				else:
					tail = (progress - 1.0) * distance
					head = distance

				line.set_point_position(0, final_point.normalized() * tail)
				line.set_point_position(1, final_point.normalized() * head)
				line.modulate.a = 1.0 if progress <= 1.0 else 2.0 - progress,
			0.0,
			2.0,
			splat_duration * 2.0
		)

	var cleanup = splat.create_tween()
	cleanup.tween_interval(splat_duration * 2.0)
	cleanup.tween_callback(splat.queue_free)


func start_dash_timer():
	while is_inside_tree() and not dead:
		await get_tree().create_timer(randf_range(dash_mini_interval, dash_max_interval)).timeout

		if not is_inside_tree() or dead:
			return

		if frozen or not is_instance_valid(player):
			continue

		start_dash()


func start_dash():
	if is_dashing or dead or frozen or not is_instance_valid(player):
		return

	is_dashing = true
	dash_hit_player = false
	dash_hit_shield = false
	dash_direction = (player.global_position - global_position).normalized()

	collision_mask = 4
	collision_layer = 0
	velocity = dash_direction * dash_speed

	await get_tree().create_timer(dash_duration).timeout

	if not is_inside_tree() or dead:
		return

	end_dash()


func end_dash():
	is_dashing = false
	collision_mask = original_collision_mask
	collision_layer = original_collision_layer
	velocity = Vector2.ZERO


func drop_coin():
	if coin_scene == null:
		return

	var coin = coin_scene.instantiate()
	coin.value = randi_range(30, 50)

	get_tree().current_scene.add_child(coin)
	coin.global_position = global_position
