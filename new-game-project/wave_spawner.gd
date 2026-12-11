extends Node2D

@export var enemy_level_1: PackedScene
@export var enemy_level_2: PackedScene
@export var enemy_level_3: PackedScene
@export var player: Node2D

@export var starting_min_enemies: int = 3
@export var starting_max_enemies: int = 6
@export var enemy_count_growth: float = 1.25

@export var spawn_delay: float = 0.6
@export var wave_check_delay: float = 0.5

@export var spawn_area_size: float = 1000.0
@export var minimum_player_distance: float = 400.0

@export var level_2_chance_increase: float = 0.10
@export var level_3_chance_increase: float = 0.05
@export var max_level_2_chance: float = 0.50
@export var max_level_3_chance: float = 0.35

@onready var spawn_points: Node2D = $SpawnPoints

var current_wave := 0
var spawned_enemies: Array[Node2D] = []

func _ready():
	await get_tree().create_timer(5).timeout
	call_deferred("start_next_wave")

func start_next_wave():
	current_wave += 1
	randomize_spawn_points()

	var growth = pow(enemy_count_growth, current_wave - 1)
	var min_enemies = roundi(starting_min_enemies * growth)
	var max_enemies = roundi(starting_max_enemies * growth)

	var level_2_chance = minf((current_wave - 1) * level_2_chance_increase, max_level_2_chance)
	var level_3_chance = minf((current_wave - 1) * level_3_chance_increase, max_level_3_chance)

	var difficulty_bias = 1.0 + level_2_chance + level_3_chance * 2.0
	var amount_roll = pow(randf(), difficulty_bias)
	var enemy_count = max(1, roundi(lerpf(float(min_enemies), float(max_enemies), amount_roll)))

	spawned_enemies.clear()

	var actual_spawned = 0

	for i in range(enemy_count):
		if spawn_enemy():
			actual_spawned += 1

		if i < enemy_count - 1:
			await get_tree().create_timer(spawn_delay).timeout
	await wait_for_wave_completion()

func randomize_spawn_points():
	if not is_instance_valid(player):
		push_error("Player is not assigned in WaveSpawner Inspector.")
		return

	var half_size = spawn_area_size / 2.0

	for marker in spawn_points.get_children():
		var random_offset := Vector2.ZERO

		while true:
			random_offset = Vector2(
				randf_range(-half_size, half_size),
				randf_range(-half_size, half_size)
			)

			if random_offset.length() >= minimum_player_distance:
				break

		marker.global_position = player.global_position + random_offset

func spawn_enemy():
	var enemy_scene = get_enemy_scene()

	if enemy_scene == null:
		return

	var points = spawn_points.get_children()

	if points.is_empty():
		return

	var spawn_point = points.pick_random()
	var enemy = enemy_scene.instantiate() as Node2D

	if enemy == null:
		return

	var random_offset = Vector2(
		randf_range(-100.0, 100.0),
		randf_range(-100.0, 100.0)
	)

	enemy.global_position = spawn_point.global_position + random_offset

	get_tree().current_scene.add_child.call_deferred(enemy)
	spawned_enemies.append(enemy)

func get_enemy_scene() -> PackedScene:
	var level_2_chance = minf(
		(current_wave - 1) * level_2_chance_increase,
		max_level_2_chance
	)

	var level_3_chance = minf(
		(current_wave - 1) * level_3_chance_increase,
		max_level_3_chance
	)

	var roll = randf()

	if roll < level_3_chance:
		return enemy_level_3
	elif roll < level_3_chance + level_2_chance:
		return enemy_level_2

	return enemy_level_1

func wait_for_wave_completion():
	while true:
		spawned_enemies = spawned_enemies.filter(
			func(enemy): return is_instance_valid(enemy) and not enemy.is_queued_for_deletion()
		)

		if spawned_enemies.is_empty():
			break

		await get_tree().create_timer(wave_check_delay).timeout

	await get_tree().create_timer(3.0).timeout
	start_next_wave()
