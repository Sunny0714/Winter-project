extends CharacterBody2D

class_name Player

@onready var health_indicators = $HealthIndicators
@onready var camera = $Camera2D
@onready var sprite = $Sprite2D
@onready var health_bar = $CanvasLayer/HealthBar
@onready var damage_bar = $CanvasLayer/DamageBar
@onready var damage_number_marker = $DamageNumber
@onready var held_grenade = null
@onready var held_shield = null
@onready var death_menu = get_tree().root.find_child("DeathMenu", true, false)
@onready var money_label: Label = $CanvasLayer/MoneyLabel
@onready var ammo_shop = $AmmoShop
@onready var texture_coin = $CanvasLayer/TextureCoin
@onready var dash_bar = $CanvasLayer/DashBar
@onready var wave = $Wave

@export var potion_use_time: float = 2.0
@export var speed: float = 520
@export var dash_speed: float = 3500.0
@export var dash_duration: float = 0.1
@export var dash_cooldown: float = 3.5
@export var max_health: float = 100.0
@export var melee_cooldown: float = 0.4
@export var grenade_throw_cooldown: float = 0.5
@export var medkit_use_time: float = 5.0
@export var max_shield_health: float = 100.0
@export var max_purple_health: float = 100.0
@export var railgun_held_scene: PackedScene

var shield_visual_scene: PackedScene = preload("res://shieldnade_vis.tscn")
var grenade_visual_scene: PackedScene = preload("res://nade_vis.tscn")
var damage_numbers_scene: PackedScene = preload("res://damage_number.tscn")
var mp5_held_scene: PackedScene = preload("res://held_mp5.tscn")
var potion_held_scene: PackedScene = preload("res://PotionHeld.tscn")
var blue_potion_held_scene: PackedScene = preload("res://BlueShieldHeld.tscn")
var purple_potion_held_scene: PackedScene = preload("res://PurpleShieldHeld.tscn")
var grenade_scene: PackedScene = preload("res://nade.tscn")
var shield_scene: PackedScene = preload("res://Shield.tscn")
var medkit_held_scene: PackedScene = preload("res://MedkitHeld.tscn")
var ak47_held_scene: PackedScene = preload("res://held_ak_47.tscn")
var m4_held_scene: PackedScene = preload("res://held_m4.tscn")
var pistol_held_scene: PackedScene = preload("res://held_pistol.tscn")
var sniper_held_scene: PackedScene = preload("res://held_sniper.tscn")
var rpg_held_scene: PackedScene = preload("res://held_rpg.tscn")
var shotgun_held_scene: PackedScene = preload("res://held_shotgun.tscn")
var melee_scene: PackedScene = preload("res://melee.tscn")
var interacting_with_airdrop := false
var active_airdrop: Node2D = null
var held_railgun = null
var held_blue_potion = null
var held_pot = null
var held_purple_potion = null
var damage_bar_suppressed := false
var held_potion_id := ""
var held_potion = null
var using_potion := false
var potion_timer := 0.0
var dash_cooldown_remaining := 0.0
var potion_slot := -1
var potion_id := ""
var displayed_money: int = 0
var money_tween: Tween
var money_scale_tween: Tween
var money_label_original_scale: Vector2
var coin_original_scale: Vector2
var shield_throw_cooldown: float = 0.5
var held_medkit = null
var using_medkit := false
var medkit_timer := 0.0
var medkit_slot := -1
var grenade_ready := true
var shield_ready := true
var melee_ready := true
var held_ak = null
var held_mp5 = null
var held_m4 = null
var held_pistol = null
var held_rpg = null
var held_sniper = null
var held_shotgun = null
var dead := false
var is_stunned := false
var dash_ready := true
var is_dashing := false
var shake_strength := 0.0
var dash_velocity := Vector2.ZERO
var health: float
var shield_health: float = 0.0
var purple_health: float = 0.0
var knockback_velocity := Vector2.ZERO
var knockback_timer := 0.0
var pending_heal := 0.0
var input_locked := false

func _ready():
	shield_visual_scene = preload("res://shieldnade_vis.tscn")
	grenade_visual_scene = preload("res://nade_vis.tscn")
	damage_numbers_scene = preload("res://damage_number.tscn")
	mp5_held_scene = preload("res://held_mp5.tscn")
	potion_held_scene = preload("res://PotionHeld.tscn")
	blue_potion_held_scene = preload("res://BlueShieldHeld.tscn")
	purple_potion_held_scene = preload("res://PurpleShieldHeld.tscn")
	grenade_scene = preload("res://grenade.tscn")
	shield_scene = preload("res://Shield.tscn")
	medkit_held_scene = preload("res://MedkitHeld.tscn")
	ak47_held_scene = preload("res://held_ak_47.tscn")
	m4_held_scene = preload("res://held_m4.tscn")
	pistol_held_scene = preload("res://held_pistol.tscn")
	sniper_held_scene = preload("res://held_sniper.tscn")
	rpg_held_scene = preload("res://held_rpg.tscn")
	shotgun_held_scene = preload("res://held_shotgun.tscn")
	melee_scene = preload("res://melee.tscn")
	add_to_group("player")
	health = max_health
	shield_health = 0
	purple_health = 0
	dash_bar.hide()
	health_bar.max_value = max_health
	damage_bar.max_value = max_health
	dash_bar.max_value = dash_cooldown
	dash_bar.value = 0
	update_health_display()
	displayed_money = Manager.money
	money_label.text = str(displayed_money)
	texture_coin.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	money_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	texture_coin.position = Vector2(-585, -585)
	texture_coin.scale = Vector2(0.03, 0.03)
	money_label.position = Vector2(70,30)
	money_label.scale = Vector2(1.3,1.3)
	await get_tree().process_frame
	texture_coin.pivot_offset = texture_coin.size / 2.0
	money_label.pivot_offset = money_label.size / 2.0
	coin_original_scale = texture_coin.scale
	money_label_original_scale = money_label.scale
	if not Manager.money_changed.is_connected(update_money_display):
		Manager.money_changed.connect(update_money_display)

func _physics_process(delta):
	if is_stunned or dead:
		velocity = Vector2.ZERO
		move_and_slide()
		return
	if interacting_with_airdrop:
		await get_tree().process_frame
		velocity = Vector2.ZERO
		move_and_slide()
		return
	if Input.is_action_just_pressed("interact"):
		interact()
	if pending_heal > 0:
		heal(pending_heal)
		pending_heal = 0
	var dir = Vector2(Input.get_action_strength("right") - Input.get_action_strength("left"), Input.get_action_strength("down") - Input.get_action_strength("up")).normalized()
	if dir != Vector2.ZERO:
		if using_medkit:
			cancel_medkit_use()
		if using_potion:
			cancel_potion_use()
	if is_dashing:
		velocity = dash_velocity
	elif knockback_timer > 0:
		velocity = knockback_velocity
		knockback_timer -= delta
	else:
		velocity = dir * speed
	move_and_slide()
	look_at(get_global_mouse_position())
	rotation += deg_to_rad(90)

func _process(delta):
	if dash_cooldown_remaining > 0:
		dash_bar.show()
		dash_cooldown_remaining = maxf(0.0, dash_cooldown_remaining - delta)
		dash_bar.value = dash_cooldown_remaining
		if dash_cooldown_remaining == 0:
			dash_ready = true
			dash_bar.hide()
	if not input_locked and not interacting_with_airdrop and Input.is_action_just_pressed("dash") and dash_ready:
		if using_medkit:
			cancel_medkit_use()
		if using_potion:
			cancel_potion_use()
		if not is_weapon_reloading():
			dash()
	if input_locked:
		return
	if is_stunned or dead or interacting_with_airdrop:
		return
	var hotbar = get_tree().root.find_child("HotbarUI", true, false)
	if using_medkit:
		medkit_timer -= delta
		if medkit_timer <= 0:
			finish_medkit_use()
	if using_potion:
		potion_timer -= delta
		if not is_instance_valid(hotbar) or hotbar.selected_slot != potion_slot:
			cancel_potion_use()
		elif potion_timer <= 0:
			finish_potion_use()
	var mouse_pressed = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var mouse_just_pressed = mouse_pressed
	if mouse_just_pressed and is_instance_valid(hotbar) and get_viewport().gui_get_hovered_control() == null:
		if not hotbar.inventory_dragging and not Input.is_action_pressed("ui_cancel"):
			var selected_slot = hotbar.selected_slot
			if selected_slot >= 1 and selected_slot <= 5:
				var item_id = Manager.hotbar[selected_slot]["id"]
				if item_id == "medkit":
					use_medkit()
				elif item_id == "grenade":
					throw_grenade()
				elif item_id == "shield":
					throw_shield()
				elif item_id == "blue_potion":
					use_shield_potion("blue_potion")
				elif item_id == "potion":
					use_shield_potion("potion")
				elif item_id == "purple_potion":
					use_shield_potion("purple_potion")
	if Input.is_action_just_pressed("melee") and melee_ready and is_instance_valid(hotbar):
		var mouse_over_slot = false
		for slot in hotbar.slots.get_children():
			if slot.get_global_rect().has_point(get_global_mouse_position()):
				mouse_over_slot = true
				break
		if not mouse_over_slot and not hotbar.inventory_dragging:
			var item_id = Manager.hotbar[hotbar.selected_slot]["id"]
			if item_id == "" or item_id == "melee":
				melee_attack()
	if shake_strength > 0:
		camera.offset = Vector2(randf_range(-shake_strength, shake_strength), randf_range(-shake_strength, shake_strength))
		shake_strength = lerp(shake_strength, 0.0, 0.15)
		if shake_strength < 0.1:
			shake_strength = 0

func is_weapon_reloading() -> bool:
	if is_instance_valid(held_ak) and held_ak.is_reloading:
		return true
	if is_instance_valid(held_m4) and held_m4.is_reloading:
		return true
	if is_instance_valid(held_pistol) and held_pistol.is_reloading:
		return true
	if is_instance_valid(held_sniper) and held_sniper.is_reloading:
		return true
	if is_instance_valid(held_shotgun) and held_shotgun.is_reloading:
		return true
	if is_instance_valid(held_rpg) and held_rpg.is_reloading:
		return true
	if is_instance_valid(held_mp5) and held_mp5.is_reloading:
		return true
	return false
func take_damage(amount: float):
	if dead or amount <= 0:
		return
	interrupt_airdrop_interaction()
	var previous_purple = purple_health
	var previous_blue = shield_health
	var remaining_damage = amount
	var purple_damage = min(remaining_damage, purple_health)
	purple_health -= purple_damage
	remaining_damage -= purple_damage
	var blue_damage = min(remaining_damage, shield_health)
	shield_health -= blue_damage
	remaining_damage -= blue_damage
	var green_damage = min(remaining_damage, health)
	health -= green_damage
	var actual_damage = purple_damage + blue_damage + green_damage
	if actual_damage > 0:
		spawn_damage_number(actual_damage, false)
	if previous_purple > 0 and purple_health <= 0:
		damage_bar.value = get_display_health()
	elif previous_blue > 0 and shield_health <= 0:
		damage_bar.value = get_display_health()
	update_health_display()
	screen_shake(4.0)
	flash_red()
	if health <= 0:
		dead = true
		var pause_menu = get_tree().root.find_child("PauseMenu", true, false)
		if is_instance_valid(pause_menu):
			var pause_script = pause_menu.get_script()
			if pause_script != null:
				pause_menu._set_game_ui_visible(false)
		cancel_medkit_use()
		cancel_potion_use()
		hide_player_ui()
		if is_instance_valid(death_menu):
			death_menu.show_death_menu()

func heal(amount: float):
	if dead:
		return
	var actual_heal = min(amount, max_health - health)
	health = clamp(health + amount, 0, max_health)
	if actual_heal > 0:
		spawn_damage_number(actual_heal, true)
	update_health_display()

func spawn_damage_number(amount: float, is_healing: bool = false):
	if damage_numbers_scene == null or amount <= 0:
		return
	var number = damage_numbers_scene.instantiate()
	get_tree().current_scene.add_child(number)
	number.global_position = damage_number_marker.global_position + Vector2(0, -110)
	number.setup(amount, is_healing)

func flash_red():
	sprite.modulate = Color(1, 0.3, 0.3)
	await get_tree().create_timer(0.1).timeout
	if is_instance_valid(sprite):
		sprite.modulate = Color.WHITE

func screen_shake(amount: float = 18.0):
	shake_strength = amount

func apply_knockback(direction: Vector2, force: float, duration: float = 0.25):
	if dead or is_stunned:
		return
	knockback_velocity = direction * force
	knockback_timer = duration

func update_damage_bar():
	var display_health = get_display_health()
	if damage_bar_suppressed:
		damage_bar.value = get_display_health()
		return
	if display_health < damage_bar.value:
		var tween = create_tween()
		tween.tween_interval(0.6)
		tween.tween_property(damage_bar, "value", display_health, 0.8)

func dash():
	if dead or is_stunned or not dash_ready or is_weapon_reloading():
		return
	dash_ready = false
	is_dashing = true
	dash_cooldown_remaining = dash_cooldown
	dash_bar.value = dash_cooldown_remaining
	var dash_dir = Vector2.ZERO
	if Input.is_action_pressed("right"):
		dash_dir.x += 1
	if Input.is_action_pressed("left"):
		dash_dir.x -= 1
	if Input.is_action_pressed("down"):
		dash_dir.y += 1
	if Input.is_action_pressed("up"):
		dash_dir.y -= 1
	if dash_dir == Vector2.ZERO:
		dash_dir = (get_global_mouse_position() - global_position).normalized()
	dash_velocity = dash_dir.normalized() * dash_speed
	await get_tree().create_timer(dash_duration).timeout
	is_dashing = false
	dash_velocity = Vector2.ZERO

func stun(duration: float = 1.5):
	if is_stunned or dead:
		return
	if using_medkit:
		cancel_medkit_use()
	if using_potion:
		cancel_potion_use()
	is_stunned = true
	velocity = Vector2.ZERO
	var tween = create_tween()
	tween.set_loops(int(duration / 0.2))
	tween.tween_property(sprite, "modulate", Color(0.4, 0.4, 0.4), 0.1)
	tween.tween_property(sprite, "modulate", Color.WHITE, 0.1)
	await get_tree().create_timer(duration).timeout
	is_stunned = false
	sprite.modulate = Color.WHITE

func interact():
	if dead or is_stunned or interacting_with_airdrop:
		return
	for airdrop in get_tree().get_nodes_in_group("airdrops"):
		if is_instance_valid(airdrop) and airdrop.has_method("try_interact"):
			airdrop.try_interact(self)

func equip_hotbar_item(item_id: String, instance_id: int = -1):
	update_grenade_visual(item_id)
	update_shield_visual(item_id)
	var held_items = [
		held_ak, held_mp5, held_m4, held_pistol,
		held_rpg, held_sniper, held_shotgun,
		held_railgun, held_medkit, held_blue_potion,
		held_purple_potion, held_pot
	]
	for item in held_items:
		if is_instance_valid(item):
			item.hide()
	speed = 520.0
	match item_id:
		"ak47":
			if not is_instance_valid(held_ak):
				if ak47_held_scene == null:
					return
				held_ak = ak47_held_scene.instantiate()
				held_ak.instance_id = instance_id
				add_child(held_ak)
			else:
				held_ak.instance_id = instance_id
				held_ak.load_weapon_instance()
			held_ak.show()
		"mp5":
			if not is_instance_valid(held_mp5):
				if mp5_held_scene == null:
					return
				held_mp5 = mp5_held_scene.instantiate()
				held_mp5.instance_id = instance_id
				add_child(held_mp5)
			else:
				held_mp5.instance_id = instance_id
				held_mp5.load_weapon_instance()
			held_mp5.show()
		"m4":
			if not is_instance_valid(held_m4):
				if m4_held_scene == null:
					return
				held_m4 = m4_held_scene.instantiate()
				held_m4.instance_id = instance_id
				add_child(held_m4)
			else:
				held_m4.instance_id = instance_id
				held_m4.load_weapon_instance()
			held_m4.show()
		"pistol":
			if not is_instance_valid(held_pistol):
				if pistol_held_scene == null:
					return
				held_pistol = pistol_held_scene.instantiate()
				held_pistol.instance_id = instance_id
				add_child(held_pistol)
			else:
				held_pistol.instance_id = instance_id
				held_pistol.load_weapon_instance()
			held_pistol.show()
		"rpg":
			if not is_instance_valid(held_rpg):
				if rpg_held_scene == null:
					return
				held_rpg = rpg_held_scene.instantiate()
				held_rpg.instance_id = instance_id
				add_child(held_rpg)
			else:
				held_rpg.instance_id = instance_id
				held_rpg.load_weapon_instance()
			held_rpg.show()
		"shotgun":
			if not is_instance_valid(held_shotgun):
				if shotgun_held_scene == null:
					return
				held_shotgun = shotgun_held_scene.instantiate()
				held_shotgun.instance_id = instance_id
				add_child(held_shotgun)
			else:
				held_shotgun.instance_id = instance_id
				held_shotgun.load_weapon_instance()
			held_shotgun.show()
		"sniper":
			if not is_instance_valid(held_sniper):
				if sniper_held_scene == null:
					return
				held_sniper = sniper_held_scene.instantiate()
				held_sniper.instance_id = instance_id
				add_child(held_sniper)
			else:
				held_sniper.instance_id = instance_id
				held_sniper.load_weapon_instance()
			held_sniper.show()
		"railgun":
			if not is_instance_valid(held_railgun):
				if railgun_held_scene == null:
					return
				held_railgun = railgun_held_scene.instantiate()
				held_railgun.instance_id = instance_id
				add_child(held_railgun)
			else:
				held_railgun.instance_id = instance_id
				held_railgun.load_weapon_instance()
			held_railgun.show()
		"medkit":
			if not is_instance_valid(held_medkit):
				if medkit_held_scene == null:
					return
				held_medkit = medkit_held_scene.instantiate()
				add_child(held_medkit)
			held_medkit.show()
		"blue_potion":
			if not is_instance_valid(held_blue_potion):
				if blue_potion_held_scene == null:
					return
				held_blue_potion = blue_potion_held_scene.instantiate()
				add_child(held_blue_potion)
			held_blue_potion.show()
		"potion":
			if not is_instance_valid(held_pot):
				if potion_held_scene == null:
					return
				held_pot = potion_held_scene.instantiate()
				add_child(held_pot)
			held_pot.show()
		"purple_potion":
			if not is_instance_valid(held_purple_potion):
				if purple_potion_held_scene == null:
					return
				held_purple_potion = purple_potion_held_scene.instantiate()
				add_child(held_purple_potion)
			held_purple_potion.show()

func melee_attack():
	if melee_scene == null or not melee_ready:
		return
	melee_ready = false
	var swipe = melee_scene.instantiate()
	add_child(swipe)
	swipe.position = Vector2(0, -45)
	swipe.activate()
	await get_tree().create_timer(melee_cooldown).timeout
	melee_ready = true

func throw_grenade():
	if grenade_scene == null or not grenade_ready:
		return
	var hotbar = get_tree().root.find_child("HotbarUI", true, false)
	if not is_instance_valid(hotbar):
		return
	var selected_slot = hotbar.selected_slot
	if selected_slot < 1 or selected_slot > 5:
		return
	var slot = Manager.hotbar[selected_slot]
	if slot["id"] != "grenade" or slot["amount"] <= 0:
		return
	var direction = (get_global_mouse_position() - global_position).normalized()
	var grenade = grenade_scene.instantiate()
	get_tree().current_scene.add_child(grenade)
	grenade.global_position = global_position + direction * 60.0
	grenade.launch(direction, get_global_mouse_position())
	grenade_ready = false
	slot["amount"] -= 1
	if slot["amount"] <= 0:
		Manager.hotbar[selected_slot] = {"id": "", "amount": 0, "max_stack": 0}
	Manager.hotbar_changed.emit()
	await get_tree().create_timer(grenade_throw_cooldown).timeout
	grenade_ready = true

func update_grenade_visual(item_id: String):
	if item_id != "grenade":
		if is_instance_valid(held_grenade):
			held_grenade.hide()
		return
	if grenade_visual_scene == null:
		return
	if not is_instance_valid(held_grenade):
		held_grenade = grenade_visual_scene.instantiate()
		add_child(held_grenade)
	held_grenade.position = Vector2(52, -48)
	held_grenade.rotation_degrees = 135
	held_grenade.show()

func update_shield_visual(item_id: String):
	if item_id != "shield":
		if is_instance_valid(held_shield):
			held_shield.hide()
		return
	if shield_visual_scene == null:
		return
	if not is_instance_valid(held_shield):
		held_shield = shield_visual_scene.instantiate()
		add_child(held_shield)
	held_shield.position = Vector2(52, -48)
	held_shield.rotation_degrees = 135
	held_shield.show()

func start_airdrop_interaction(airdrop: Node2D) -> bool:
	if dead or is_stunned or interacting_with_airdrop:
		return false
	interacting_with_airdrop = true
	active_airdrop = airdrop
	velocity = Vector2.ZERO
	if using_medkit:
		cancel_medkit_use()
	if using_potion:
		cancel_potion_use()
	_set_weapon_processing(false)
	return true


func end_airdrop_interaction():
	interacting_with_airdrop = false
	active_airdrop = null
	velocity = Vector2.ZERO
	_set_weapon_processing(true)


func _set_weapon_processing(enabled: bool):
	var weapons = [
		held_ak,
		held_mp5,
		held_m4,
		held_pistol,
		held_rpg,
		held_sniper,
		held_shotgun,
		held_railgun
	]

	for weapon in weapons:
		if is_instance_valid(weapon):
			weapon.process_mode = Node.PROCESS_MODE_INHERIT if enabled else Node.PROCESS_MODE_DISABLED


func use_medkit():
	if using_medkit or dead or is_stunned or health >= max_health:
		return

	var hotbar = get_tree().root.find_child("HotbarUI", true, false)

	if not is_instance_valid(hotbar):
		return

	var selected_slot = hotbar.selected_slot

	if selected_slot < 0 or selected_slot >= Manager.hotbar.size():
		return

	var slot = Manager.hotbar[selected_slot]

	if slot["id"] != "medkit" or slot["amount"] <= 0:
		return

	if not is_instance_valid(held_medkit):
		if medkit_held_scene == null:
			return

		held_medkit = medkit_held_scene.instantiate()
		add_child(held_medkit)

	held_medkit.visible = true
	held_medkit.set_process(true)
	held_medkit.using_medkit = true

	using_medkit = true
	medkit_timer = medkit_use_time
	medkit_slot = selected_slot

func finish_medkit_use():
	if not using_medkit:
		return

	if medkit_slot < 0 or medkit_slot >= Manager.hotbar.size():
		cancel_medkit_use()
		return

	var slot = Manager.hotbar[medkit_slot]

	if slot["id"] != "medkit" or slot["amount"] <= 0:
		cancel_medkit_use()
		return

	var completed_slot = medkit_slot

	using_medkit = false
	medkit_timer = 0.0
	medkit_slot = -1

	if is_instance_valid(held_medkit):
		held_medkit.stop_indicator(true)
		held_medkit.using_medkit = false
	slot["amount"] -= 1

	if slot["amount"] <= 0:
		Manager.hotbar[completed_slot] = {
			"id": "",
			"amount": 0,
			"max_stack": 0
		}

	heal(max_health)
	Manager.hotbar_changed.emit()

func cancel_medkit_use():
	if not using_medkit:
		return
	using_medkit = false
	medkit_timer = 0.0
	medkit_slot = -1

	if is_instance_valid(held_medkit):
		held_medkit.stop_indicator()
		held_medkit.using_medkit = false

func throw_shield():
	if shield_scene == null or not shield_ready:
		return

	var hotbar = get_tree().root.find_child("HotbarUI", true, false)
	if not is_instance_valid(hotbar):
		return

	var selected_slot = hotbar.selected_slot
	if selected_slot < 1 or selected_slot > 5:
		return

	var slot = Manager.hotbar[selected_slot]
	if slot["id"] != "shield" or slot["amount"] <= 0:
		return

	var direction = (get_global_mouse_position() - global_position).normalized()
	var shield = shield_scene.instantiate()
	get_tree().current_scene.add_child(shield)
	shield.global_position = global_position + direction * 60.0
	shield.launch(direction, get_global_mouse_position())

	shield_ready = false
	slot["amount"] -= 1

	if slot["amount"] <= 0:
		Manager.hotbar[selected_slot] = {
			"id": "",
			"amount": 0,
			"max_stack": 0
		}

	Manager.hotbar_changed.emit()

	await get_tree().create_timer(shield_throw_cooldown).timeout
	shield_ready = true



func use_shield_potion(potion_id: String):
	if dead or is_stunned or using_medkit or using_potion:
		return

	if potion_id != "potion" and health < max_health:
		return

	var hotbar = get_tree().root.find_child("HotbarUI", true, false)
	if not is_instance_valid(hotbar):
		return

	var selected_slot = hotbar.selected_slot
	if selected_slot < 1 or selected_slot > 5:
		return

	var slot = Manager.hotbar[selected_slot]
	if slot["id"] != potion_id or slot["amount"] <= 0:
		return

	var potion_scene: PackedScene

	if potion_id == "blue_potion":
		if shield_health >= max_shield_health:
			return
		potion_scene = blue_potion_held_scene
	elif potion_id == "potion":
		if health >= max_health and shield_health >= max_shield_health and purple_health >= max_purple_health:
			return
		potion_scene = potion_held_scene
	elif potion_id == "purple_potion":
		if shield_health >= max_shield_health and purple_health >= max_purple_health:
			return
		potion_scene = purple_potion_held_scene
	else:
		return

	if potion_scene == null:
		return

	if potion_id == "blue_potion":
		if not is_instance_valid(held_blue_potion):
			held_blue_potion = potion_scene.instantiate()
			add_child(held_blue_potion)
		held_potion = held_blue_potion
	elif potion_id == "potion":
		if not is_instance_valid(held_pot):
			held_pot = potion_scene.instantiate()
			add_child(held_pot)
		held_potion = held_pot
	elif potion_id == "purple_potion":
		if not is_instance_valid(held_purple_potion):
			held_purple_potion = potion_scene.instantiate()
			add_child(held_purple_potion)
		held_potion = held_purple_potion

	for item in [held_blue_potion, held_pot, held_purple_potion]:
		if is_instance_valid(item) and item != held_potion:
			item.hide()

	held_potion_id = potion_id
	held_potion.show()
	held_potion.set_process(true)
	held_potion.start_use()

	using_potion = true
	potion_timer = potion_use_time
	potion_slot = selected_slot
	self.potion_id = potion_id

func finish_potion_use():
	if not using_potion:
		return
	if potion_slot < 1 or potion_slot > 5:
		cancel_potion_use()
		return
	var slot = Manager.hotbar[potion_slot]
	if slot["id"] != potion_id or slot["amount"] <= 0:
		cancel_potion_use()
		return
	var completed_slot = potion_slot
	var completed_potion_id = potion_id
	using_potion = false
	potion_timer = 0.0
	potion_slot = -1
	potion_id = ""
	if is_instance_valid(held_potion):
		held_potion.stop_indicator(true)
		held_potion.is_using = false
		held_potion.hide()
	slot["amount"] -= 1
	if slot["amount"] <= 0:
		Manager.hotbar[completed_slot] = {
			"id": "",
			"amount": 0,
			"max_stack": 0
		}
	Manager.hotbar_changed.emit()
	if completed_potion_id == "blue_potion":
		var healed = min(25.0, max_shield_health - shield_health)
		shield_health += healed
		spawn_damage_number(healed, true)
	elif completed_potion_id == "purple_potion":
		var healed = 0.0
		if shield_health < max_shield_health:
			healed = min(25.0, max_shield_health - shield_health)
			shield_health += healed
		else:
			healed = min(25.0, max_purple_health - purple_health)
			purple_health += healed
		spawn_damage_number(healed, true)
	elif completed_potion_id == "potion":
		for i in range(50):
			var healed = 0.0
			if health < max_health:
				healed = min(0.5, max_health - health)
				health += healed
			elif shield_health < max_shield_health:
				healed = min(0.5, max_shield_health - shield_health)
				shield_health += healed
			elif purple_health < max_purple_health:
				healed = min(0.5, max_purple_health - purple_health)
				purple_health += healed
			else:
				break
			if healed > 0:
				spawn_damage_number(healed, true)
			update_health_display()
			await get_tree().create_timer(0.1).timeout
	suppress_damage_bar()
	update_health_display()

func cancel_potion_use():
	if not using_potion:
		return

	var cancelled_id = potion_id
	using_potion = false
	potion_timer = 0.0
	potion_slot = -1
	potion_id = ""

	if is_instance_valid(held_potion):
		held_potion.stop_indicator()
		held_potion.is_using = false

		var hotbar = get_tree().root.find_child("HotbarUI", true, false)
		held_potion.visible = is_instance_valid(hotbar) and hotbar.selected_slot >= 1 and hotbar.selected_slot <= 5 and Manager.hotbar[hotbar.selected_slot]["id"] == cancelled_id


func get_display_health() -> float:
	if purple_health > 0:
		return purple_health
	if shield_health > 0:
		return shield_health
	return health

func update_health_display():
	var damage_style = StyleBoxFlat.new()
	damage_style.bg_color = Color("#5c0513")
	damage_style.corner_radius_top_left = 6
	damage_style.corner_radius_top_right = 6
	damage_style.corner_radius_bottom_left = 6
	damage_style.corner_radius_bottom_right = 6
	damage_bar.add_theme_stylebox_override("fill", damage_style)
	var display_health = get_display_health()
	health_bar.max_value = max_health
	health_bar.set_health(display_health)
	health_bar.set_layer_health(health, shield_health, purple_health)
	var transparent_bg = StyleBoxFlat.new()
	transparent_bg.bg_color = Color(0, 0, 0, 0)
	health_bar.add_theme_stylebox_override("background", transparent_bg)
	health_bar.set_flashing_health(health)

	var fill_style = StyleBoxFlat.new()

	if purple_health > 0:
		fill_style.bg_color = Color("#A855F7")
	elif shield_health > 0:
		fill_style.bg_color = Color("#38BDF8")
	else:
		fill_style.bg_color = Color("#10a01c")
	health_indicators.update_values(health, max_health, shield_health, max_shield_health, purple_health, max_purple_health)
	health_bar.set_health_color(fill_style.bg_color)
	update_damage_bar()

func suppress_damage_bar():
	damage_bar_suppressed = true
	damage_bar.value = get_display_health()

	await get_tree().create_timer(1.0).timeout

	damage_bar.value = get_display_health()
	damage_bar_suppressed = false

func update_money_display():
	var target_money = Manager.money

	if target_money == displayed_money:
		return

	if money_tween and money_tween.is_running():
		money_tween.kill()

	if target_money > displayed_money:
		var duration = clamp((target_money - displayed_money) * 0.012, 0.25, 0.8)

		money_tween = create_tween()
		money_tween.tween_method(
			set_displayed_money,
			float(displayed_money),
			float(target_money),
			duration
		)

		animate_money_gain()
	else:
		displayed_money = target_money
		money_label.text = str(displayed_money)


func set_displayed_money(value: float):
	displayed_money = roundi(value)
	money_label.text = str(displayed_money)


func animate_money_gain():
	if money_scale_tween and money_scale_tween.is_running():
		money_scale_tween.kill()

	money_label.scale = money_label_original_scale
	texture_coin.scale = coin_original_scale

	money_scale_tween = create_tween()
	money_scale_tween.set_parallel(true)

	money_scale_tween.tween_property(
		money_label, "scale",
		money_label_original_scale * 1.4,
		0.15
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	money_scale_tween.tween_property(
		texture_coin, "scale",
		coin_original_scale * 1.4,
		0.15
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	money_scale_tween.chain().tween_property(
		money_label, "scale",
		money_label_original_scale,
		0.25
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN_OUT)

	money_scale_tween.parallel().tween_property(
		texture_coin, "scale",
		coin_original_scale,
		0.25
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN_OUT)

func hide_player_ui():
	health_bar.hide()
	damage_bar.hide()
	health_indicators.hide()

	ammo_shop.hide()
	money_label.hide()
	texture_coin.hide()
	dash_bar.hide()

	wave.hide()

	for child in wave.get_children():
		if child is CanvasItem:
			child.hide()

func interrupt_airdrop_interaction():
	if not interacting_with_airdrop:
		return

	if is_instance_valid(active_airdrop) and active_airdrop.has_method("interrupt_opening"):
		active_airdrop.interrupt_opening()
	else:
		end_airdrop_interaction()

func get_airdrop_direction(target_position: Vector2) -> Vector2:
	return (target_position - global_position).normalized()
