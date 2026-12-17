extends CharacterBody2D

@export var coin_scene: PackedScene
@export var min_health: float = 350.0
@export var max_health: float = 400.0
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
@export var map_size: float = 10000.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var dash_sprite: Sprite2D = $Sprite2D2
@onready var health_bar = $HealthBar

var health: float
var player: Node2D
var knockback_velocity := Vector2.ZERO
var dead := false
var frozen := false
var can_hit := true
var is_dashing := false
var dash_hit_player := false
var dash_hit_shield := false
var dash_direction := Vector2.ZERO
var original_collision_layer: int
var original_collision_mask: int
var flash_id := 0
var shotgun_pellet_counts := {}
var shotgun_damage_totals := {}
var shotgun_damage_generation := {}

func _ready():
	add_to_group("enemy")
	add_to_group("enemies")
	collision_mask |= 4
	original_collision_layer = collision_layer
	original_collision_mask = collision_mask
	sprite.visible = true
	dash_sprite.visible = false
	player = get_tree().root.find_child("Player", true, false)
	health = randf_range(min_health, max_health)
	health_bar.max_value = max_health
	health_bar.value = health
	health_bar.visible = false
	start_dash_timer()

func set_dash_visual(state: bool):
	is_dashing = state
	sprite.visible = not state
	dash_sprite.visible = state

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
			velocity = Vector2.ZERO
			return
	var player_offset = get_wrapped_offset(player.global_position)
	if player_offset.length_squared() > 0.0:
		sprite.rotation = player_offset.angle() - deg_to_rad(90.0)
		dash_sprite.rotation = sprite.rotation
	if is_dashing:
		var player_offset_at_start = player_offset
		var dash_distance = dash_speed * delta
		velocity = dash_direction * dash_speed
		move_and_slide()
		for i in range(get_slide_collision_count()):
			var collider = get_slide_collision(i).get_collider()
			if collider is Node and collider.is_in_group("shield_barrier"):
				dash_hit_shield = true
				velocity = Vector2.ZERO
				break
		if not dash_hit_player and not dash_hit_shield:
			var segment = dash_direction * dash_distance
			if segment.length_squared() > 0.0:
				var t = clampf(player_offset_at_start.dot(segment) / segment.length_squared(), 0.0, 1.0)
				var closest_point = segment * t
				var remaining_offset = player_offset_at_start - closest_point
				if remaining_offset.length() <= dash_hit_radius:
					dash_hit_player = true
					_do_hit(player)
		return
	var direction = player_offset.normalized()
	if direction.length_squared() > 0.0:
		velocity = direction * move_speed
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

func get_wrapped_offset(target_position: Vector2) -> Vector2:
	var closest_offset = target_position - global_position
	var shortest_distance = closest_offset.length()
	for x in [-map_size, 0.0, map_size]:
		for y in [-map_size, 0.0, map_size]:
			var offset = target_position + Vector2(x, y) - global_position
			var distance = offset.length()
			if distance < shortest_distance:
				shortest_distance = distance
				closest_offset = offset
	return closest_offset

func take_damage(amount: float, shot_id_or_position: Variant = 0, hit_position: Vector2 = Vector2.ZERO):
	if dead or amount <= 0.0:
		return
	var shot_id := 0
	if shot_id_or_position is Vector2:
		hit_position = shot_id_or_position
	else:
		shot_id = int(shot_id_or_position)
	flash_red()
	health_bar.visible = true
	if shot_id == 0:
		health = clampf(health - amount, 0.0, max_health)
		show_damage_number(amount)
		health_bar.value = health
		if health <= 0.0:
			die()
		return
	if shot_id == 2:
		health = clampf(health - amount, 0.0, max_health)
		var intensity = clampf((amount / 144.5 - 0.3) / 1.4, 0.0, 1.0)
		var damage_color = Color.WHITE.lerp(Color(1.0, 0.55, 0.05), intensity * 1.5)
		var suffix = "!" if amount >= 120.0 else ""
		show_damage_number(amount, damage_color, suffix)
		health_bar.value = health
		if health <= 0.0:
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
		health_bar.value = health
		if health <= 0.0:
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
	spawn_splat(Vector2.RIGHT.rotated(sprite.rotation + deg_to_rad(90.0)))
	drop_coin()
	queue_free()

func flash_red():
	flash_id += 1
	var current_id = flash_id
	sprite.modulate = Color(1.0, 0.3, 0.3)
	dash_sprite.modulate = Color(1.0, 0.3, 0.3)
	await get_tree().create_timer(0.1).timeout
	if is_instance_valid(sprite) and is_instance_valid(dash_sprite) and current_id == flash_id:
		sprite.modulate = Color.WHITE
		dash_sprite.modulate = Color.WHITE

func set_frozen(state: bool):
	frozen = state
	velocity = Vector2.ZERO
	if frozen and is_dashing:
		end_dash()

func _do_hit(body):
	if frozen or dead or not can_hit:
		return
	can_hit = false
	if body.has_method("take_damage"):
		body.take_damage(contact_damage)
	if body.has_method("apply_knockback"):
		var direction = get_wrapped_offset(body.global_position).normalized()
		body.apply_knockback(direction, knockback_force)
	await get_tree().create_timer(hit_cooldown).timeout
	if is_instance_valid(self):
		can_hit = true

func apply_knockback(direction: Vector2, force: float):
	if dead:
		return
	knockback_velocity = direction.normalized() * force * knockback_factor

func spawn_splat(direction: Vector2):
	_create_splat(global_position, direction)

func spawn_splat_at(hit_position: Vector2, direction: Vector2):
	_create_splat(hit_position, direction)

func _create_splat(splat_position: Vector2, direction: Vector2):
	var splat = Node2D.new()
	get_tree().current_scene.add_child(splat)
	splat.global_position = splat_position
	var center_angle = direction.angle()
	for i in range(splat_line_count):
		var angle = center_angle + deg_to_rad(randf_range(-65.0, 65.0))
		var final_point = Vector2.RIGHT.rotated(angle) * randf_range(splat_min_length, splat_max_length)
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
				var tail = 0.0
				var head = 0.0
				if progress <= 1.0:
					head = progress * final_point.length()
				else:
					tail = (progress - 1.0) * final_point.length()
					head = final_point.length()
				var direction_normalized = final_point.normalized()
				line.set_point_position(0, direction_normalized * tail)
				line.set_point_position(1, direction_normalized * head)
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
	set_dash_visual(true)
	dash_hit_player = false
	dash_hit_shield = false
	dash_direction = get_wrapped_offset(player.global_position).normalized()
	velocity = dash_direction * dash_speed
	collision_mask = 4
	collision_layer = 0
	await get_tree().create_timer(dash_duration).timeout
	if not is_inside_tree() or dead:
		return
	end_dash()

func end_dash():
	set_dash_visual(false)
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
