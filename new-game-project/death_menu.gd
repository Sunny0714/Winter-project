extends CanvasLayer

@onready var menu = $Control

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	menu.visible = false

func show_death_menu():
	_set_game_ui_visible(false)
	menu.visible = true
	get_tree().paused = true

func _on_respawn_pressed():
	get_tree().paused = false
	menu.visible = false
	Manager.reset_inventory()
	get_tree().change_scene_to_file("res://level_1.tscn")


func _on_quit_pressed():
	get_tree().quit()


func _set_game_ui_visible(enabled: bool):
	var player = get_tree().root.find_child("Player", true, false)
	var hotbar = get_tree().root.find_child("HotbarUI", true, false)

	if player:
		var health_bar = player.find_child("HealthBar", true, false)
		var damage_bar = player.find_child("DamageBar", true, false)
		var health_indicators = player.find_child("HealthIndicators", true, false)

		if health_bar:
			health_bar.visible = enabled
		if damage_bar:
			damage_bar.visible = enabled
		if health_indicators:
			health_indicators.visible = enabled

	if hotbar:
		hotbar.visible = enabled
