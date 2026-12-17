
extends Node2D

@export var bullet_scene: PackedScene
@export var reload_indicator_scene: PackedScene
@export var fire_rate: float = 0.12
@export var magazine_size: int = 1
@export var reserve_ammo: int = 15
@export var reload_time: float = 2.0

const FIRE_SOUND = preload("res://audio/a.wav")
const RELOAD_SOUND = preload("res://audio/sniperreload.wav")

@onready var muzzle = $Muzzle
@onready var player = get_parent() as Player

var fire_audio: AudioStreamPlayer
var reload_audio: AudioStreamPlayer

var weapon_id := "sniper"
var instance_id: int = -1
var was_visible := false
var wait_for_mouse_release := false
var reload_indicator
var ammo := 1
var is_reloading := false
var is_firing := false
var mouse_press_blocked := false
var mouse_was_pressed := false
var reload_cancelled := false

const NORMAL_SPEED := 520.0
const RELOAD_SPEED := 300.0
const CAMERA_ZOOM_S := Vector2(0.4, 0.4)
const CAMERA_ZOOM_F := Vector2(0.5, 0.5)

func _ready():
	player = get_parent() as Player
	process_mode = Node.PROCESS_MODE_PAUSABLE

	fire_audio = AudioStreamPlayer.new()
	fire_audio.name = "FireAudio"
	fire_audio.stream = FIRE_SOUND
	add_child(fire_audio)

	reload_audio = AudioStreamPlayer.new()
	reload_audio.name = "ReloadAudio"
	reload_audio.stream = RELOAD_SOUND
	add_child(reload_audio)

	if not Manager.ammo_changed.is_connected(_on_manager_ammo_changed):
		Manager.ammo_changed.connect(_on_manager_ammo_changed)

	if is_instance_valid(player):
		var camera = player.get_node_or_null("Camera2D")
		if camera != null:
			camera.zoom = CAMERA_ZOOM_S

	load_weapon_instance()
	update_ammo_label()

func play_fire_sound():
	fire_audio.play()

func play_reload_sound():
	reload_audio.play()

func stop_reload_sound():
	reload_audio.stop()

func load_weapon_instance():
	for i in range(1, Manager.hotbar.size()):
		var weapon = Manager.hotbar[i]
		if weapon.get("instance_id", -1) == instance_id:
			load_ammo(weapon)
			return

func _on_manager_ammo_changed(changed_weapon_id: String, new_reserve: int):
	if changed_weapon_id != weapon_id:
		return
	update_reserve_ammo(new_reserve)

func update_reserve_ammo(new_reserve: int):
	reserve_ammo = new_reserve
	for i in range(1, Manager.hotbar.size()):
		var weapon = Manager.hotbar[i]
		if weapon.get("instance_id", -1) == instance_id:
			weapon["reserve"] = reserve_ammo
			break
	update_ammo_label()

func is_mouse_over_ui() -> bool:
	var mouse_pos = get_viewport().get_mouse_position()
	var hovered = get_viewport().gui_get_hovered_control()

	if hovered != null:
		return true

	var controls = get_tree().get_nodes_in_group("inventory_ui")
	for control in controls:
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

func _process(_delta):
	var mouse_pressed = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var just_clicked = mouse_pressed and not mouse_was_pressed
	mouse_was_pressed = mouse_pressed

	if wait_for_mouse_release:
		if mouse_pressed:
			is_firing = false
			return
		wait_for_mouse_release = false

	if get_tree().paused:
		is_firing = false
		mouse_press_blocked = false
		return

	if not is_instance_valid(player):
		return

	if visible and not was_visible:
		was_visible = true
		wait_for_mouse_release = mouse_pressed
		var camera = player.get_node_or_null("Camera2D") as Camera2D
		if camera:
			camera.zoom = CAMERA_ZOOM_S

	elif not visible and was_visible:
		was_visible = false
		stop_reload_sound()
		reload_cancelled = true

		var camera = player.get_node_or_null("Camera2D") as Camera2D
		if camera:
			camera.zoom = CAMERA_ZOOM_F

		player.speed = NORMAL_SPEED

	if not visible:
		return

	look_at(get_global_mouse_position())
	rotation += PI / 2

	if Input.is_action_just_pressed("reload"):
		reload_weapon()

	var hotbar = get_tree().root.find_child("HotbarUI", true, false)
	var inventory_dragging = is_instance_valid(hotbar) and hotbar.inventory_dragging

	is_firing = (
		just_clicked
		and not inventory_dragging
		and not mouse_press_blocked
		and not is_mouse_over_ui()
		and not Input.is_action_pressed("ui_cancel")
	)

	player.speed = RELOAD_SPEED if is_reloading else NORMAL_SPEED

	if inventory_dragging:
		is_firing = false
		return

	if is_firing and not is_reloading:
		if ammo > 0:
			shoot()
		else:
			reload_weapon()

func shoot():
	if bullet_scene == null or not is_instance_valid(muzzle):
		return

	ammo -= 1
	play_fire_sound()

	var direction = (get_global_mouse_position() - player.global_position).normalized()
	var bullet = bullet_scene.instantiate()

	if bullet.get("weapon_id") != null:
		bullet.weapon_id = weapon_id
	else:
		push_warning("Bullet scene root does not define weapon_id.")

	get_tree().current_scene.add_child(bullet)
	bullet.global_transform = Transform2D(direction.angle() + PI / 2, muzzle.global_position)
	bullet.setup(direction)

	update_inventory_ammo()
	player.screen_shake(1.0)
	update_ammo_label()

	if ammo <= 0:
		var sound_length = FIRE_SOUND.get_length()

		if sound_length > 0:
			await get_tree().create_timer(sound_length).timeout

		if is_inside_tree() and visible and not is_reloading:
			reload_weapon()

func reload_weapon():
	if is_reloading or ammo >= magazine_size or reserve_ammo <= 0 or not visible:
		return

	is_reloading = true
	reload_cancelled = false
	play_reload_sound()
	player.speed = RELOAD_SPEED
	update_ammo_label()

	if not is_instance_valid(reload_indicator):
		if reload_indicator_scene != null and is_instance_valid(player):
			reload_indicator = reload_indicator_scene.instantiate()
			player.get_node("CanvasLayer").add_child(reload_indicator)

	if is_instance_valid(reload_indicator):
		reload_indicator.visible = true
		reload_indicator.start_reload(reload_time)

	var elapsed := 0.0

	while elapsed < reload_time:
		await get_tree().process_frame

		if not is_inside_tree():
			is_reloading = false
			return

		if not visible or reload_cancelled:
			is_reloading = false
			stop_reload_sound()
			player.speed = NORMAL_SPEED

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
	player.speed = NORMAL_SPEED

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
	reserve_ammo = int(data.get("reserve", 15))
	instance_id = int(data.get("instance_id", instance_id))
	update_ammo_label()

func _exit_tree():
	stop_reload_sound()

	if is_instance_valid(player):
		player.speed = NORMAL_SPEED

	if is_instance_valid(reload_indicator):
		reload_indicator.queue_free()

func update_inventory_ammo():
	for i in range(1, Manager.hotbar.size()):
		var weapon = Manager.hotbar[i]

		if weapon.get("instance_id", -1) == instance_id:
			weapon["amount"] = ammo
			weapon["reserve"] = reserve_ammo

			var hotbar = get_tree().root.find_child("HotbarUI", true, false)
			if is_instance_valid(hotbar):
				hotbar.update_hotbar()

			return
