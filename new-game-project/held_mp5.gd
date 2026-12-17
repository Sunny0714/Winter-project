extends Node2D

@export var bullet_scene: PackedScene
@export var reload_indicator_scene: PackedScene
@export var fire_rate: float = 0.18
@export var burst_interval: float = 0.06
@export var magazine_size: int = 30
@export var reserve_ammo: int = 240
@export var reload_time: float = 1.5

#const FIRE_SOUND = preload("")
#const RELOAD_SOUND = preload("")

@onready var muzzle = $Muzzle

var audio_player: AudioStreamPlayer
var weapon_id := "mp5"
var instance_id: int = -1

var was_visible := false
var wait_for_mouse_release := false
var reload_indicator
var ammo := 30
var fire_cooldown := 0.0
var is_reloading := false
var is_firing := false
var player
var mouse_press_blocked := false

var burst_shots_left := 0
var burst_direction := Vector2.ZERO
var burst_timer := 0.0

func _ready():
	process_mode = Node.PROCESS_MODE_PAUSABLE
	player = get_parent()

	audio_player = AudioStreamPlayer.new()
	audio_player.name = "AudioPlayer"
	add_child(audio_player)

	if not Manager.ammo_changed.is_connected(_on_manager_ammo_changed):
		Manager.ammo_changed.connect(_on_manager_ammo_changed)

	if reload_indicator_scene:
		reload_indicator = reload_indicator_scene.instantiate()
		player.get_node("CanvasLayer").add_child(reload_indicator)

	load_weapon_instance()
	update_ammo_label()

func play_sound(sound: AudioStream):
	if sound == null:
		return

	audio_player.stream = sound
	audio_player.play()

func load_weapon_instance():
	if instance_id == -1:
		return

	for weapon in Manager.hotbar:
		if weapon.get("instance_id", -1) == instance_id:
			load_ammo(weapon)
			return

func is_mouse_over_ui() -> bool:
	var mouse_pos = get_viewport().get_mouse_position()
	var hovered = get_viewport().gui_get_hovered_control()

	if hovered != null:
		return true

	for control in get_tree().get_nodes_in_group("inventory_ui"):
		if control is Control and control.visible and control.get_global_rect().has_point(mouse_pos):
			return true

	var hotbar = get_tree().root.find_child("HotbarUI", true, false)

	if is_instance_valid(hotbar) and hotbar.visible:
		var slots = hotbar.get_node_or_null("Slots")

		if slots:
			for slot in slots.get_children():
				if slot is Control and slot.visible and slot.get_global_rect().has_point(mouse_pos):
					return true

	return false

func _process(delta):
	if wait_for_mouse_release:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			is_firing = false
			return

		wait_for_mouse_release = false

	if get_tree().paused:
		is_firing = false
		mouse_press_blocked = false
		burst_shots_left = 0
		return

	if visible and not was_visible:
		fire_cooldown = 0.01
		was_visible = true
	elif not visible:
		was_visible = false
		burst_shots_left = 0

	if not is_instance_valid(player) or not visible:
		return

	look_at(get_global_mouse_position())
	rotation += PI / 2

	fire_cooldown = maxf(fire_cooldown - delta, 0.0)

	if Input.is_action_just_pressed("reload"):
		reload_weapon()

	var hotbar = get_tree().root.find_child("HotbarUI", true, false)
	var inventory_dragging = is_instance_valid(hotbar) and hotbar.inventory_dragging

	is_firing = (
		Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		and not inventory_dragging
		and not mouse_press_blocked
		and not is_mouse_over_ui()
		and not Input.is_action_pressed("ui_cancel")
	)

	if inventory_dragging:
		is_firing = false
		burst_shots_left = 0
		player.speed = 500.0
		return

	player.speed = 490.0 if is_firing else 500.0

	if burst_shots_left > 0:
		if not is_firing:
			burst_shots_left = 0
			return

		burst_timer -= delta

		if burst_timer <= 0.0:
			fire_burst_bullet()

		return

	if is_firing and fire_cooldown <= 0.0 and not is_reloading:
		if ammo > 0:
			shoot()
		else:
			reload_weapon()

func shoot():
	if bullet_scene == null or not is_instance_valid(muzzle):
		return

	fire_cooldown = fire_rate
	burst_direction = (get_global_mouse_position() - player.global_position).normalized()
	burst_shots_left = mini(7, ammo)

	#play_sound(FIRE_SOUND)
	fire_burst_bullet()

func fire_burst_bullet():
	if bullet_scene == null or not is_instance_valid(muzzle) or not is_firing:
		burst_shots_left = 0
		return

	var bullet = bullet_scene.instantiate()
	bullet.weapon_id = weapon_id

	get_tree().current_scene.add_child(bullet)
	bullet.global_transform = Transform2D(burst_direction.angle() + PI / 2, muzzle.global_position)
	bullet.setup(burst_direction)

	ammo -= 1
	burst_shots_left -= 1
	burst_timer = burst_interval

	update_inventory_ammo()
	update_ammo_label()

	if burst_shots_left <= 0:
		player.screen_shake(2.0)

		if ammo <= 0:
			reload_weapon()

func reload_weapon():
	if is_reloading or ammo >= magazine_size or reserve_ammo <= 0:
		return

	burst_shots_left = 0
	is_reloading = true
	#play_sound(RELOAD_SOUND)
	update_ammo_label()

	if not is_instance_valid(reload_indicator):
		if reload_indicator_scene != null:
			reload_indicator = reload_indicator_scene.instantiate()
			get_parent().get_node("CanvasLayer").add_child(reload_indicator)

	if is_instance_valid(reload_indicator):
		reload_indicator.visible = true
		reload_indicator.start_reload(reload_time)

	var elapsed := 0.0

	while elapsed < reload_time:
		await get_tree().process_frame

		if not is_inside_tree():
			is_reloading = false
			return

		if not visible:
			is_reloading = false

			if is_instance_valid(reload_indicator):
				reload_indicator.queue_free()
				reload_indicator = null

			update_ammo_label()
			return

		elapsed = minf(elapsed + get_process_delta_time(), reload_time)

		if is_instance_valid(reload_indicator):
			reload_indicator.update_progress(reload_time - elapsed)

	var needed = magazine_size - ammo
	var loaded = mini(needed, reserve_ammo)

	ammo += loaded
	reserve_ammo -= loaded
	is_reloading = false

	if is_instance_valid(reload_indicator):
		reload_indicator.update_progress(0.0)
		reload_indicator.finish_reload()

	update_inventory_ammo()
	update_ammo_label()

func update_ammo_label():
	if not is_instance_valid(player):
		return

	var label = player.get_node_or_null("CanvasLayer/AmmoLabel")

	if label:
		label.text = "RELOADING" if is_reloading else str(ammo) + "/" + str(reserve_ammo)

func save_ammo():
	return {
		"amount": ammo,
		"reserve": reserve_ammo,
		"instance_id": instance_id
	}

func load_ammo(data: Dictionary):
	ammo = int(data.get("amount", magazine_size))
	reserve_ammo = int(data.get("reserve", reserve_ammo))
	instance_id = int(data.get("instance_id", instance_id))
	update_ammo_label()

func _on_manager_ammo_changed(changed_weapon_id: String, new_reserve: int):
	if changed_weapon_id != weapon_id:
		return

	update_reserve_ammo(new_reserve)

func update_reserve_ammo(new_reserve: int):
	if instance_id == -1:
		return

	for weapon in Manager.hotbar:
		if weapon.get("instance_id", -1) == instance_id:
			reserve_ammo = new_reserve
			weapon["reserve"] = new_reserve
			update_ammo_label()
			return

func update_inventory_ammo():
	if instance_id == -1:
		return

	for weapon in Manager.hotbar:
		if weapon.get("instance_id", -1) == instance_id:
			weapon["amount"] = ammo
			weapon["reserve"] = reserve_ammo

			var hotbar = get_tree().root.find_child("HotbarUI", true, false)

			if is_instance_valid(hotbar):
				hotbar.update_hotbar()

			return

func _exit_tree():
	if is_instance_valid(player):
		player.speed = 520.0

	if is_instance_valid(reload_indicator):
		reload_indicator.queue_free()
