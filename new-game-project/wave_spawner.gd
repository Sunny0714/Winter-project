extends Node2D

@export var enemy_level_1: PackedScene
@export var enemy_level_2: PackedScene
@export var enemy_level_3: PackedScene

@export var starting_min_enemies: int = 3
@export var starting_max_enemies: int = 6
@export var enemy_count_growth: float = 1.25

@export var spawn_delay: float = 0.6
@export var wave_check_delay: float = 0.5

@export var spawn_area_size: float = 1500.0
@export var minimum_player_distance: float = 600.0

@export var level_2_chance_increase: float = 0.10
@export var level_3_chance_increase: float = 0.05
@export var max_level_2_chance: float = 0.50
@export var max_level_3_chance: float = 0.35

@onready var player: Node2D = get_parent()
@onready var wave_ui: Node = get_parent().get_node_or_null("Wave")
@onready var spawn_points: Node2D = $SpawnPoints

var current_wave := 0
var spawned_enemies: Array[Node2D] = []

func _ready():
	if wave_ui == null or not wave_ui.has_method("start_new_wave"):
		push_error("No 'Wave' node with the UI script found under the player.")
	await get_tree().create_timer(5.0).timeout
	start_next_wave()

func start_next_wave():
	current_wave += 1
	if wave_ui != null and wave_ui.has_method("start_new_wave"):
		wave_ui.start_new_wave(current_wave)
	var growth = pow(enemy_count_growth, current_wave - 1)
	var min_enemies = roundi(starting_min_enemies * growth)
	var max_enemies = roundi(starting_max_enemies * growth)
	var difficulty_bias = 1.0 + get_level_2_chance() + get_level_3_chance() * 2.0
	var amount_roll = pow(randf(), 1.0 / difficulty_bias)
	var enemy_count = max(1, roundi(lerpf(float(min_enemies), float(max_enemies), amount_roll)))
	spawned_enemies.clear()
	for i in range(enemy_count):
		spawn_enemy()
		if i < enemy_count - 1:
			await get_tree().create_timer(spawn_delay).timeout
	wait_for_wave_completion()

func get_level_2_chance() -> float:
	return minf((current_wave - 1) * level_2_chance_increase, max_level_2_chance)

func get_level_3_chance() -> float:
	return minf((current_wave - 1) * level_3_chance_increase, max_level_3_chance)

func randomize_spawn_points():
	var half_size = spawn_area_size / 2.0
	var min_distance = minf(minimum_player_distance, half_size)
	for marker in spawn_points.get_children():
		var offset := Vector2.ZERO
		while offset.length() < min_distance:
			offset = Vector2(randf_range(-half_size, half_size), randf_range(-half_size, half_size))
		marker.global_position = player.global_position + offset

func spawn_enemy():
	var enemy_scene = get_enemy_scene()
	if enemy_scene == null:
		push_error("An enemy scene is not assigned in the WaveSpawner Inspector.")
		return
	randomize_spawn_points()
	var points = spawn_points.get_children()
	if points.is_empty():
		push_error("SpawnPoints has no children.")
		return
	var enemy = enemy_scene.instantiate() as Node2D
	if enemy == null:
		push_error("Enemy scene root is not a Node2D.")
		return
	enemy.global_position = points.pick_random().global_position
	get_tree().current_scene.add_child.call_deferred(enemy)
	spawned_enemies.append(enemy)

func get_enemy_scene() -> PackedScene:
	var level_2_chance = get_level_2_chance()
	var level_3_chance = get_level_3_chance()
	var roll = randf()
	if roll < level_3_chance:
		return enemy_level_3
	elif roll < level_3_chance + level_2_chance:
		return enemy_level_2
	return enemy_level_1

func wait_for_wave_completion():
	while true:
		spawned_enemies = spawned_enemies.filter(
			func(enemy):
				return is_instance_valid(enemy) and not enemy.is_queued_for_deletion())
		if spawned_enemies.is_empty():
			break
		await get_tree().create_timer(wave_check_delay).timeout
	await get_tree().create_timer(3.0).timeout
	start_next_wave()
