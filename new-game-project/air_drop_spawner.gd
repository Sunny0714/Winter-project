extends Node2D

@export_group("Scenes")
@export var warning_scene: PackedScene
@export var airdrop_scene: PackedScene

@export_group("Spawn Settings")
@export var spawn_interval: float = 180.0
@export var warning_duration: float = 10.0
@export var min_spawn_x: float = -5000.0
@export var max_spawn_x: float = 5000.0
@export var min_spawn_y: float = -5000.0
@export var max_spawn_y: float = 5000.0

@onready var drop_timer: Timer = $DropTimer

var current_warning: Node2D = null

func _ready():
	randomize()
	drop_timer.one_shot = true
	drop_timer.timeout.connect(_on_drop_timer_timeout)
	drop_timer.start(spawn_interval)

func _on_drop_timer_timeout():
	if warning_scene == null or airdrop_scene == null:
		push_warning("Assign both scenes in the Inspector.")
		drop_timer.start(spawn_interval)
		return

	var landing_position = Vector2(
		randf_range(min_spawn_x, max_spawn_x),
		randf_range(min_spawn_y, max_spawn_y)
	)

	current_warning = warning_scene.instantiate()
	get_tree().current_scene.add_child(current_warning)

	current_warning.warning_finished.connect(_on_warning_finished)
	current_warning.start_warning(landing_position, warning_duration)

func _on_warning_finished(landing_position: Vector2):
	if airdrop_scene == null:
		return

	var airdrop = airdrop_scene.instantiate()
	get_tree().current_scene.add_child(airdrop)
	airdrop.global_position = landing_position

	current_warning = null
	drop_timer.start(spawn_interval)
