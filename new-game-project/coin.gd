extends Area2D

@export var value: int = 10

var merging := false
var collected := false

func _ready():
	add_to_group("coins")
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)

func _on_body_entered(body: Node2D):
	if collected or merging:
		return

	if body.is_in_group("player"):
		collected = true
		Manager.money += value
		Manager.money_changed.emit()
		queue_free()

func _on_area_entered(area: Area2D):
	if merging or collected:
		return

	if not area.is_in_group("coins"):
		return

	if area == self or area.merging or area.collected:
		return

	if value >= area.value:
		area.merging = true
		value += area.value
		area.queue_free()
	else:
		merging = true
		area.value += value
		queue_free()
