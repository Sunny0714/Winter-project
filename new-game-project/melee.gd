
extends Area2D

@export var damage: float = 15.0
@export var knockback_force: float = 450.0
@export var active_time: float = 0.12

var hit_enemies: Array = []
var hotbar

func _ready():
	$AnimationPlayer.play("swipe")
	monitoring = false
	monitorable = false
	hotbar = get_tree().root.find_child("HotbarUI", true, false)
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)

func _process(_delta):
	if not is_instance_valid(hotbar):
		return

	if hotbar.inventory_dragging or get_viewport().gui_is_dragging() or is_mouse_over_hotbar():
		queue_free()
		return

	var selected_slot = hotbar.selected_slot

	if selected_slot <= 0 or selected_slot >= Manager.hotbar.size():
		return

	if Manager.hotbar[selected_slot]["id"] != "":
		queue_free()

func is_mouse_over_hotbar() -> bool:
	if not is_instance_valid(hotbar):
		return false

	var mouse_position = get_viewport().get_mouse_position()

	for slot in hotbar.slots.get_children():
		if slot.get_global_rect().has_point(mouse_position):
			return true

	return false

func activate():
	if not is_instance_valid(hotbar):
		queue_free()
		return

	if hotbar.inventory_dragging or get_viewport().gui_is_dragging() or is_mouse_over_hotbar():
		queue_free()
		return

	monitoring = true
	monitorable = true

	await get_tree().create_timer(active_time).timeout

	if is_instance_valid(self):
		queue_free()

func _on_body_entered(body):
	_hit_target(body)

func _on_area_entered(area):
	_hit_target(area)

func _hit_target(target):
	var enemy = target

	while enemy != null and not enemy.is_in_group("enemies"):
		enemy = enemy.get_parent()

	if enemy == null or enemy in hit_enemies:
		return

	hit_enemies.append(enemy)

	if enemy.has_method("take_damage"):
		enemy.take_damage(damage)

	if enemy.has_method("apply_knockback"):
		var direction = (enemy.global_position - global_position).normalized()
		enemy.apply_knockback(direction, knockback_force)
