extends CharacterBody2D

signal airdrop_removed

@export_group("Lifetime")
@export var lifetime: float = 60.0

@export_group("Rewards")
@export var starting_cash_reward: int = 300
@export var weapon_drop_scenes: Array[PackedScene] = []
@export var healing_drop_scenes: Array[PackedScene] = []
@export var drop_spacing: float = 55.0

@export_group("Interaction")
@export var airdrop_ui_scene: PackedScene
@export var interaction_font_size: int = 28
@export var interaction_text_offset: Vector2 = Vector2(0, -60)
@export var interaction_text_size: Vector2 = Vector2(350, 55)

@export_group("Indicator")
@export var indicator_scene: PackedScene

@onready var interaction_area: Area2D = $InteractionArea
@onready var interaction_text: RichTextLabel = $InteractionText
@onready var lifetime_timer: Timer = $LifetimeTimer

var player_nearby: Node2D = null
var active_player: Node2D = null
var ui_instance: Node = null
var indicator_instance: Node = null

var remaining_cash_reward: int = 0
var opening := false
var claimed := false

func _ready():
	add_to_group("airdrops")
	add_to_group("wall")

	remaining_cash_reward = starting_cash_reward

	interaction_text.hide()
	interaction_text.bbcode_enabled = true
	interaction_text.fit_content = false
	interaction_text.scroll_active = false
	interaction_text.autowrap_mode = TextServer.AUTOWRAP_OFF
	interaction_text.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	interaction_text.size = interaction_text_size
	interaction_text.position = interaction_text_offset - interaction_text_size / 2.0
	interaction_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	interaction_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	interaction_text.add_theme_font_size_override("normal_font_size", interaction_font_size)
	interaction_text.add_theme_color_override("default_color", Color.WHITE)
	interaction_text.add_theme_color_override("font_shadow_color", Color.BLACK)
	interaction_text.add_theme_constant_override("shadow_offset_x", 2)
	interaction_text.add_theme_constant_override("shadow_offset_y", 2)

	if indicator_scene != null:
		indicator_instance = indicator_scene.instantiate()
		get_tree().current_scene.add_child(indicator_instance)
		indicator_instance.get_node("Arrow").set_target(self)

	lifetime_timer.one_shot = true
	lifetime_timer.timeout.connect(_on_lifetime_expired)
	lifetime_timer.start(lifetime)

	interaction_area.body_entered.connect(_on_body_entered)
	interaction_area.body_exited.connect(_on_body_exited)

func _process(_delta):
	if opening or claimed or player_nearby == null:
		interaction_text.hide()
	else:
		interaction_text.text = "[center][b][" + get_interact_key() + "] TO OPEN AIRDROP[/b][/center]"
		interaction_text.show()

func get_interact_key():
	for event in InputMap.action_get_events("interact"):
		if event is InputEventKey:
			return OS.get_keycode_string(
				event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
			)
	return "INTERACT"

func try_interact(player: Node2D):
	if claimed or opening or player_nearby != player:
		return

	if airdrop_ui_scene == null:
		push_warning("AirDrop UI scene has not been assigned.")
		return

	if not player.start_airdrop_interaction(self):
		return

	active_player = player
	opening = true
	interaction_text.hide()

	ui_instance = airdrop_ui_scene.instantiate()
	get_tree().current_scene.add_child(ui_instance)
	ui_instance.start_minigame(self)

func interrupt_opening():
	if not opening:
		return

	opening = false

	if is_instance_valid(ui_instance):
		ui_instance.queue_free()

	ui_instance = null

	if is_instance_valid(active_player):
		active_player.end_airdrop_interaction()

	active_player = null

func on_minigame_failed():
	if not opening or claimed:
		return

	remaining_cash_reward = floori(remaining_cash_reward / 2.0)
	_close_minigame()

func on_minigame_completed():
	if not opening or claimed:
		return

	claimed = true
	_close_minigame()
	_give_rewards()
	airdrop_removed.emit()
	queue_free()

func _close_minigame():
	opening = false

	if is_instance_valid(ui_instance):
		ui_instance.queue_free()

	ui_instance = null

	if is_instance_valid(active_player):
		active_player.end_airdrop_interaction()

	active_player = null

func _give_rewards():
	Manager.money += remaining_cash_reward
	Manager.money_changed.emit()

	_spawn_random_drops(weapon_drop_scenes, 2)
	_spawn_random_drops(healing_drop_scenes, 2)

func _spawn_random_drops(scenes: Array[PackedScene], amount: int):
	var available_scenes: Array[PackedScene] = []

	for scene in scenes:
		if scene != null:
			available_scenes.append(scene)

	if available_scenes.is_empty():
		return

	for i in range(amount):
		var drop = available_scenes.pick_random().instantiate()
		get_tree().current_scene.add_child(drop)

		var angle = TAU * float(i) / float(amount)
		var offset = Vector2.RIGHT.rotated(angle) * drop_spacing
		drop.global_position = global_position + offset

func _on_body_entered(body: Node2D):
	if body.is_in_group("player"):
		player_nearby = body

func _on_body_exited(body: Node2D):
	if body == player_nearby:
		player_nearby = null

	if body == active_player and opening:
		interrupt_opening()

func _on_lifetime_expired():
	interrupt_opening()
	airdrop_removed.emit()
	queue_free()

func _exit_tree():
	if is_instance_valid(indicator_instance):
		indicator_instance.queue_free()
