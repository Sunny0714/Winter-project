extends Node2D

@export var map_left: float = -5000.0
@export var map_right: float = 5000.0
@export var map_top: float = -5000.0
@export var map_bottom: float = 5000.0

func _physics_process(_delta):
	check_map_wrap()

func check_map_wrap():
	var entities = (
		get_tree().get_nodes_in_group("player")
		+ get_tree().get_nodes_in_group("enemies"))

	for entity in entities:
		if not is_instance_valid(entity):
			continue
		if entity.is_in_group("enemy_clones"):
			continue

		if entity.global_position.x > map_right:
			entity.global_position.x = map_left
		elif entity.global_position.x < map_left:
			entity.global_position.x = map_right

		if entity.global_position.y > map_bottom:
			entity.global_position.y = map_top
		elif entity.global_position.y < map_top:
			entity.global_position.y = map_bottom
