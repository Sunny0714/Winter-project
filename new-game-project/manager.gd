
extends Node

signal money_changed
signal hotbar_changed
signal ammo_changed(weapon_id: String, reserve: int)

var vision: bool = false
var inventory: String = "none"
var money: int = 200
var next_weapon_instance_id: int = 1
var last_pickup_frame := -1

const WEAPON_TYPES = [
	"ak47", "sniper", "rpg", "shotgun",
	"pistol", "m4", "mp5", "railgun"
]

var hotbar: Array[Dictionary] = [
	{"id": "melee", "amount": 1, "max_stack": 1},
	{"id": "", "amount": 0, "max_stack": 0},
	{"id": "", "amount": 0, "max_stack": 0},
	{"id": "", "amount": 0, "max_stack": 0},
	{"id": "", "amount": 0, "max_stack": 0},
	{"id": "", "amount": 0, "max_stack": 0}
]

func generate_weapon_instance_id() -> int:
	var id = next_weapon_instance_id
	next_weapon_instance_id += 1
	return id

func claim_pickup_press() -> bool:
	var current_frame = Engine.get_process_frames()
	if last_pickup_frame == current_frame:
		return false
	last_pickup_frame = current_frame
	return true

func get_default_reserve(item_id: String) -> int:
	match item_id:
		"sniper":
			return 15
		"rpg":
			return 3
		"shotgun":
			return 12
		"ak47":
			return 150
		"m4":
			return 180
		"pistol":
			return 120
		"mp5":
			return 240
		"railgun":
			return 20
		_:
			return 120

func add_item(item_id: String, amount: int, max_stack: int = 99, data: Dictionary = {}) -> int:
	if item_id == "" or amount <= 0:
		return amount
	var hotbar_ui = get_tree().root.find_child("HotbarUI", true, false)
	var auto_equip = is_instance_valid(hotbar_ui) and hotbar_ui.selected_slot == 0
	var added_slot := -1
	match item_id:
		"grenade":
			max_stack = 6
		"shield":
			max_stack = 6
		"medkit":
			max_stack = 2
		"blue_potion":
			max_stack = 4
		"potion":
			max_stack = 2
		"purple_potion":
			max_stack = 2
	if item_id in WEAPON_TYPES:
		for i in range(1, 6):
			if hotbar[i].get("id", "") == "":
				var instance_id = int(data.get("instance_id", -1))
				if instance_id < 0:
					instance_id = generate_weapon_instance_id()
				else:
					next_weapon_instance_id = maxi(next_weapon_instance_id, instance_id + 1)
				hotbar[i] = {
					"id": item_id,
					"instance_id": instance_id,
					"amount": int(data.get("amount", amount)),
					"reserve": int(data.get("reserve", get_default_reserve(item_id))),
					"max_stack": 1
				}
				added_slot = i
				amount = 0
				break
	else:
		for i in range(1, 6):
			if hotbar[i].get("id", "") == item_id and int(hotbar[i].get("amount", 0)) < max_stack:
				var space = max_stack - int(hotbar[i].get("amount", 0))
				var added = mini(amount, space)
				hotbar[i]["amount"] += added
				amount -= added
				if added > 0 and added_slot == -1:
					added_slot = i
				if amount <= 0:
					break
		if amount > 0:
			for i in range(1, 6):
				if hotbar[i].get("id", "") == "":
					var added = mini(amount, max_stack)
					hotbar[i] = {
						"id": item_id,
						"amount": added,
						"max_stack": max_stack
					}
					amount -= added
					if added > 0 and added_slot == -1:
						added_slot = i
					if amount <= 0:
						break
	if added_slot != -1:
		hotbar_changed.emit()
		if auto_equip:
			hotbar_ui.select_slot(added_slot)
	return amount

func add_weapon_instance(data: Dictionary) -> bool:
	var item_id := str(data.get("id", data.get("weapon_id", ""))).to_lower().strip_edges()
	if not WEAPON_TYPES.has(item_id):
		print("Invalid: " + str(data))
		return true
	var weapon_data := data.duplicate(true)
	weapon_data["id"] = item_id
	return add_item(item_id, 1, 1, weapon_data) > 0

func remove_item(slot_index: int) -> Dictionary:
	if slot_index < 1 or slot_index > 5:
		return {}
	var item = hotbar[slot_index].duplicate(true)
	hotbar[slot_index] = {
		"id": "",
		"amount": 0,
		"max_stack": 0
	}
	hotbar_changed.emit()
	return item

func swap_items(from_slot: int, to_slot: int):
	if from_slot < 1 or from_slot > 5:
		return
	if to_slot < 1 or to_slot > 5:
		return
	if from_slot == to_slot:
		return
	var temp = hotbar[from_slot]
	hotbar[from_slot] = hotbar[to_slot]
	hotbar[to_slot] = temp
	hotbar_changed.emit()

func reset_inventory():
	hotbar = [
		{"id": "melee", "amount": 1, "max_stack": 1},
		{"id": "", "amount": 0, "max_stack": 0},
		{"id": "", "amount": 0, "max_stack": 0},
		{"id": "", "amount": 0, "max_stack": 0},
		{"id": "", "amount": 0, "max_stack": 0},
		{"id": "", "amount": 0, "max_stack": 0}
	]
	inventory = "none"
	money = 200
	next_weapon_instance_id = 1
	money_changed.emit()
	hotbar_changed.emit()

func purchase_ammo(weapon_id: String, price: int, ammo_amount: int, max_reserve: int) -> bool:
	if price < 0 or ammo_amount <= 0 or money < price:
		return false
	for i in range(1, 6):
		if hotbar[i].get("id", "") == weapon_id:
			var current_reserve = int(hotbar[i].get("reserve", 0))
			var actual_amount = mini(ammo_amount, max_reserve - current_reserve)
			if actual_amount <= 0:
				return false
			money -= price
			money_changed.emit()
			hotbar[i]["reserve"] = current_reserve + actual_amount
			hotbar_changed.emit()
			ammo_changed.emit(weapon_id, current_reserve + actual_amount)
			return true
	return false

func set_weapon_reserve(weapon_id: String, amount: int):
	for i in range(1, 6):
		if hotbar[i].get("id", "") == weapon_id:
			hotbar[i]["reserve"] = amount
			hotbar_changed.emit()
			ammo_changed.emit(weapon_id, amount)
			return
