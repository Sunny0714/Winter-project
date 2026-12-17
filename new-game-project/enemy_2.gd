extends CharacterBody2D

@export var coin_scene: PackedScene
@export var min_health: float = 200.0
@export var max_health: float = 250.0
@export var move_speed: float = 850.0
@export var contact_damage: float = 12.0
@export var knockback_force: float = 3000.0
@export var hit_cooldown: float = 0.4
@export var damage_number_scene: PackedScene
@export var knockback_decay: float = 1800.0
@export var knockback_factor: float = 1.0
@export var zigzag_interval_min: float = 0.3
@export var zigzag_interval_max: float = 0.8
@export var zigzag_strength: float = 0.8

@export var splat_line_count: int = 13
@export var splat_min_length: float = 20.0
@export var splat_max_length: float = 75.0
@export var splat_min_width: float = 3.5
@export var splat_max_width: float = 5.5
@export var splat_duration: float = 0.3

@export var orbit_speed: float = 1.5
@export var minimum_orbit_radius: float = 300.0
@export var airdrop_arrival_distance: float = 350.0
@export var airdrop_max_radius: float = 1500.0
@export var orbit_correction_strength: float = 2.0
@export var airdrop_recheck_interval: float = 1.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var health_bar = find_child("HealthBar", true, false)

var health: float
var player: Node2D
var slow_multiplier: float = 1.0
var is_slowed := false
var aggroed := false
var dead := false
var can_hit := true
var frozen := false
var knockback_velocity := Vector2.ZERO
var zigzag_timer: float = 0.0
var zigzag_direction: float = 1.0
var airdrop_target: Node2D = null
var orbit_radius: float = 0.0
var orbit_direction: float = 1.0
var orbiting := false
var airdrop_recheck_timer: float = 0.0
var shotgun_pellet_counts := {}
var shotgun_damage_totals := {}
var shotgun_damage_generation := {}
var flash_id := 0

func _ready():
	add_to_group("enemy")
	add_to_group("enemies")
	collision_mask |= 4
	health = randf_range(min_health, max_health)
	if is_instance_valid(health_bar):
		health_bar.max_value = max_health
		health_bar.value = health
		health_bar.visible = false
	player = get_tree().root.find_child("Player", true, false)
	find_airdrop()

func _physics_process(delta):
	if dead:
		return
	if not is_instance_valid(player):
		player = get_tree().root.find_child("Player", true, false)
	if is_instance_valid(player) and is_instance_valid(sprite):
		var player_offset = player.global_position - global_position
		if player_offset.length_squared() > 0.0:
			sprite.rotation = player_offset.angle() - deg_to_rad(90.0)
	if frozen:
		velocity = Vector2.ZERO
		move_and_slide()
		return
	if not is_instance_valid(player):
		velocity = knockback_velocity
		move_and_slide()
		knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, knockback_decay * delta)
		return
	aggroed = true
	airdrop_target = null
	orbiting = false
	if aggroed:
		chase_player(delta)
		return
	airdrop_recheck_timer -= delta
	if airdrop_recheck_timer <= 0.0:
		airdrop_recheck_timer = airdrop_recheck_interval
		find_airdrop()
	if not is_instance_valid(airdrop_target):
		velocity = knockback_velocity
		move_and_slide()
		knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, knockback_decay * delta)
		return
	if not orbiting:
		move_toward_airdrop()
	else:
		orbit_airdrop(delta)
	velocity += knockback_velocity
	knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, knockback_decay * delta)
	move_and_slide()
	check_airdrop_collision()

func find_airdrop():
	var closest_distance = airdrop_max_radius
	var closest_airdrop: Node2D = null
	for airdrop in get_tree().get_nodes_in_group("airdrops"):
		if not is_instance_valid(airdrop):
			continue
		if not (airdrop is Node2D):
			continue
		var distance = global_position.distance_to(airdrop.global_position)
		if distance <= closest_distance:
			closest_distance = distance
			closest_airdrop = airdrop
	if closest_airdrop == airdrop_target:
		return
	airdrop_target = closest_airdrop
	orbiting = false
	if is_instance_valid(airdrop_target):
		orbit_radius = minimum_orbit_radius
		orbit_direction = 1.0 if randf() > 0.5 else -1.0

func move_toward_airdrop():
	if not is_instance_valid(airdrop_target):
		airdrop_target = null
		velocity = Vector2.ZERO
		return
	var offset = airdrop_target.global_position - global_position
	var distance = offset.length()
	if distance <= airdrop_arrival_distance:
		orbiting = true
		orbit_radius = maxf(distance, minimum_orbit_radius)
		velocity = Vector2.ZERO
		return
	var direction = offset.normalized()
	var distance_to_ring = distance - minimum_orbit_radius
	velocity = direction * minf(move_speed, distance_to_ring * 2.0) * slow_multiplier

func orbit_airdrop(delta):
	if not is_instance_valid(airdrop_target):
		airdrop_target = null
		orbiting = false
		velocity = Vector2.ZERO
		return
	var offset = airdrop_target.global_position - global_position
	var radial_distance = offset.length()
	if radial_distance < 0.01:
		velocity = Vector2.ZERO
		return
	var radial = -offset.normalized()
	var tangent = Vector2(-radial.y, radial.x) * orbit_direction
	var radial_error = orbit_radius - radial_distance
	var radial_correction = clampf(radial_error * orbit_correction_strength, -move_speed, move_speed)
	var desired_velocity = tangent * move_speed + radial * radial_correction
	velocity = desired_velocity.limit_length(move_speed) * slow_multiplier

func chase_player(delta):
	if not is_instance_valid(player):
		velocity = Vector2.ZERO
		return
	var offset = player.global_position - global_position
	var direction = offset.normalized()
	zigzag_timer -= delta
	if zigzag_timer <= 0.0:
		zigzag_timer = randf_range(zigzag_interval_min, zigzag_interval_max)
		zigzag_direction = [-1.0, 1.0].pick_random()
	var side = Vector2(-direction.y, direction.x)
	var chase_velocity = direction * move_speed * zigzag_strength + side * move_speed * zigzag_strength * zigzag_direction
	velocity = chase_velocity * slow_multiplier
	velocity += knockback_velocity
	knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, knockback_decay * delta)
	move_and_slide()
	if can_hit:
		for i in range(get_slide_collision_count()):
			var collider = get_slide_collision(i).get_collider()
			if collider == player:
				_do_hit(player)
				break

func has_direct_sight_of_player() -> bool:
	if not is_instance_valid(player):
		return false
	var space_state = get_world_2d().direct_space_state
	var query = PhysicsRayQueryParameters2D.create(global_position, player.global_position)
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	var result = space_state.intersect_ray(query)
	return not result.is_empty() and result.get("collider") == player

func check_airdrop_collision():
	for i in range(get_slide_collision_count()):
		var collider = get_slide_collision(i).get_collider()
		if not is_instance_valid(collider):
			continue
		if collider.is_in_group("airdrops"):
			var distance = global_position.distance_to(collider.global_position)
			if distance > 0.01:
				orbit_radius = maxf(distance + 40.0, minimum_orbit_radius)
			orbit_direction = 1.0 if randf() > 0.5 else -1.0
			orbiting = true
			return

func take_damage(amount: float, shot_id: int = 0):
	if dead or amount <= 0:
		return
	aggroed = true
	airdrop_target = null
	orbiting = false
	flash_red()
	if is_instance_valid(health_bar):
		health_bar.visible = true
	if shot_id == 0 or shot_id == 2:
		health = clampf(health - amount, 0.0, max_health)
		if shot_id == 0:
			show_damage_number(amount, Color.WHITE, "")
		else:
			var intensity = clampf((amount / 144.5 - 0.3) / 1.4, 0.0, 1.0)
			var damage_color = Color.WHITE.lerp(Color(1.0, 0.55, 0.05), intensity * 1.5)
			var suffix = "!" if amount >= 120.0 else ""
			show_damage_number(amount, damage_color, suffix)
		if is_instance_valid(health_bar):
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
	get_tree().create_timer(0.08).timeout.connect(func():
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
		shotgun_damage_generation.erase(shot_id)
		health = clampf(health - total, 0.0, max_health)
		var intensity = clampf(float(hits - 3) / 13.0, 0.0, 1.0)
		var damage_color = Color.WHITE.lerp(Color(1.0, 0.55, 0.05), intensity)
		var suffix = "!" if hits >= 16 else ""
		show_damage_number(total, damage_color, suffix)
		if is_instance_valid(health_bar):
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
	dead = true
	var death_rotation = 0.0
	if is_instance_valid(sprite):
		death_rotation = sprite.rotation
	spawn_splat(Vector2.RIGHT.rotated(death_rotation + deg_to_rad(90.0)))
	drop_coin()
	queue_free()

func flash_red():
	if not is_instance_valid(sprite):
		return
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

func _do_hit(body):
	if frozen or dead or not can_hit:
		return
	can_hit = false
	aggroed = true
	airdrop_target = null
	orbiting = false
	if body.has_method("take_damage"):
		body.take_damage(contact_damage)
	if body.has_method("apply_knockback"):
		var push_dir = (body.global_position - global_position).normalized()
		body.apply_knockback(push_dir, knockback_force)
	await get_tree().create_timer(hit_cooldown).timeout
	if is_instance_valid(self) and not dead:
		can_hit = true

func apply_knockback(direction: Vector2, force: float):
	if dead:
		return
	knockback_velocity = direction.normalized() * force * knockback_factor
	aggroed = true
	airdrop_target = null
	orbiting = false

func apply_slow(amount: float, element: String = "water"):
	slow_multiplier = amount
	is_slowed = true

func remove_slow():
	slow_multiplier = 1.0
	is_slowed = false
	if is_instance_valid(sprite):
		sprite.modulate = Color.WHITE

func spawn_splat(projectile_direction: Vector2):
	var splat = Node2D.new()
	get_tree().current_scene.add_child(splat)
	splat.global_position = global_position
	splat.z_index = 10
	var center_angle = projectile_direction.normalized().angle()
	var spread = deg_to_rad(50.0)
	for i in range(splat_line_count):
		var angle = center_angle + randf_range(-spread, spread)
		var dir = Vector2.RIGHT.rotated(angle)
		var distance = randf_range(splat_min_length, splat_max_length)
		var line = Line2D.new()
		line.width = randf_range(splat_min_width, splat_max_width)
		line.default_color = Color(0.7, 0.015, 0.025, 1.0)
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
				var head_position = minf(progress, 1.0) * distance
				var tail_position = maxf(progress - 0.35, 0.0) * distance
				line.set_point_position(0, dir * tail_position)
				line.set_point_position(1, dir * head_position)
				line.modulate.a = clampf((1.35 - progress) / 0.35, 0.0, 1.0),
			0.0,
			1.35,
			splat_duration * 1.35
		)
	var cleanup = splat.create_tween()
	cleanup.tween_interval(splat_duration * 1.35)
	cleanup.tween_callback(splat.queue_free)

func drop_coin():
	if coin_scene == null:
		return
	var coin = coin_scene.instantiate()
	coin.value = randi_range(60, 100)
	get_tree().current_scene.add_child(coin)
	coin.global_position = global_position
