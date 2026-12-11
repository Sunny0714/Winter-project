extends CanvasLayer

@export_group("Shop Icon Settings")
@export_range(0.1, 2.0, 0.05) var icon_scale: float = 0.4

@export_group("Pistol")
@export var pistol_price: int = 60
@export var pistol_ammo_amount: int = 30
@export var pistol_max_reserve: int = 120

@export_group("MP5")
@export var mp5_price: int = 120
@export var mp5_ammo_amount: int = 30
@export var mp5_max_reserve: int = 240

@export_group("M4")
@export var m4_price: int = 100
@export var m4_ammo_amount: int = 30
@export var m4_max_reserve: int = 180

@export_group("AK-47")
@export var ak47_price: int = 120
@export var ak47_ammo_amount: int = 30
@export var ak47_max_reserve: int = 150

@export_group("RPG")
@export var rpg_price: int = 100
@export var rpg_ammo_amount: int = 1
@export var rpg_max_reserve: int = 3

@export_group("Sniper")
@export var sniper_price: int = 90
@export var sniper_ammo_amount: int = 5
@export var sniper_max_reserve: int = 15

@export_group("Railgun")
@export var railgun_price: int = 500
@export var railgun_ammo_amount: int = 1
@export var railgun_max_reserve: int = 1

@export_group("Shotgun")
@export var shotgun_price: int = 90
@export var shotgun_ammo_amount: int = 4
@export var shotgun_max_reserve: int = 12

@onready var shotgun_button = $HBoxContainer/ShotgunButton
@onready var small_button = $HBoxContainer/SmallAmmoButton
@onready var mid_button = $HBoxContainer/MidAmmoButton
@onready var large_button = $HBoxContainer/LargeAmmoButton
@onready var energy_button = $HBoxContainer/EnergyButton

@onready var shotgun_tooltip = $ShotgunTooltip
@onready var small_tooltip = $SmallTooltip
@onready var mid_tooltip = $MidTooltip
@onready var large_tooltip = $LargeTooltip
@onready var energy_tooltip = $EnergyTooltip

@onready var shotgun_row = $ShotgunTooltip/VBoxContainer/ShotgunRow
@onready var shotgun_icon = $ShotgunTooltip/VBoxContainer/ShotgunRow/ItemIcon
@onready var shotgun_description = $ShotgunTooltip/VBoxContainer/ShotgunRow/Description
@onready var shotgun_ammo = $ShotgunTooltip/VBoxContainer/ShotgunRow/AmmoAmount
@onready var shotgun_price_label = $ShotgunTooltip/VBoxContainer/ShotgunRow/Price
@onready var shotgun_buy_button = $ShotgunTooltip/VBoxContainer/ShotgunRow/BuyButton

@onready var pistol_row = $SmallTooltip/VBoxContainer/PistolRow
@onready var pistol_icon = $SmallTooltip/VBoxContainer/PistolRow/ItemIcon
@onready var pistol_description = $SmallTooltip/VBoxContainer/PistolRow/Description
@onready var pistol_ammo = $SmallTooltip/VBoxContainer/PistolRow/AmmoAmount
@onready var pistol_price_label = $SmallTooltip/VBoxContainer/PistolRow/Price
@onready var pistol_buy_button = $SmallTooltip/VBoxContainer/PistolRow/BuyButton

@onready var mp5_row = $SmallTooltip/VBoxContainer/MP5Row
@onready var mp5_icon = $SmallTooltip/VBoxContainer/MP5Row/ItemIcon
@onready var mp5_description = $SmallTooltip/VBoxContainer/MP5Row/Description
@onready var mp5_ammo = $SmallTooltip/VBoxContainer/MP5Row/AmmoAmount
@onready var mp5_price_label = $SmallTooltip/VBoxContainer/MP5Row/Price
@onready var mp5_buy_button = $SmallTooltip/VBoxContainer/MP5Row/BuyButton

@onready var m4_row = $MidTooltip/VBoxContainer/M4Row
@onready var m4_icon = $MidTooltip/VBoxContainer/M4Row/ItemIcon
@onready var m4_description = $MidTooltip/VBoxContainer/M4Row/Description
@onready var m4_ammo = $MidTooltip/VBoxContainer/M4Row/AmmoAmount
@onready var m4_price_label = $MidTooltip/VBoxContainer/M4Row/Price
@onready var m4_buy_button = $MidTooltip/VBoxContainer/M4Row/BuyButton

@onready var ak47_row = $MidTooltip/VBoxContainer/AK47Row
@onready var ak47_icon = $MidTooltip/VBoxContainer/AK47Row/ItemIcon
@onready var ak47_description = $MidTooltip/VBoxContainer/AK47Row/Description
@onready var ak47_ammo = $MidTooltip/VBoxContainer/AK47Row/AmmoAmount
@onready var ak47_price_label = $MidTooltip/VBoxContainer/AK47Row/Price
@onready var ak47_buy_button = $MidTooltip/VBoxContainer/AK47Row/BuyButton

@onready var rpg_row = $LargeTooltip/VBoxContainer/RPGRow
@onready var rpg_icon = $LargeTooltip/VBoxContainer/RPGRow/ItemIcon
@onready var rpg_description = $LargeTooltip/VBoxContainer/RPGRow/Description
@onready var rpg_ammo = $LargeTooltip/VBoxContainer/RPGRow/AmmoAmount
@onready var rpg_price_label = $LargeTooltip/VBoxContainer/RPGRow/Price
@onready var rpg_buy_button = $LargeTooltip/VBoxContainer/RPGRow/BuyButton

@onready var sniper_row = $LargeTooltip/VBoxContainer/SniperRow
@onready var sniper_icon = $LargeTooltip/VBoxContainer/SniperRow/ItemIcon
@onready var sniper_description = $LargeTooltip/VBoxContainer/SniperRow/Description
@onready var sniper_ammo = $LargeTooltip/VBoxContainer/SniperRow/AmmoAmount
@onready var sniper_price_label = $LargeTooltip/VBoxContainer/SniperRow/Price
@onready var sniper_buy_button = $LargeTooltip/VBoxContainer/SniperRow/BuyButton

@onready var railgun_row = $EnergyTooltip/VBoxContainer/RailgunRow
@onready var railgun_icon = $EnergyTooltip/VBoxContainer/RailgunRow/ItemIcon
@onready var railgun_description = $EnergyTooltip/VBoxContainer/RailgunRow/Description
@onready var railgun_ammo = $EnergyTooltip/VBoxContainer/RailgunRow/AmmoAmount
@onready var railgun_price_label = $EnergyTooltip/VBoxContainer/RailgunRow/Price
@onready var railgun_buy_button = $EnergyTooltip/VBoxContainer/RailgunRow/BuyButton

var active_tooltip: Control
var active_selection: Control
var tooltip_tween: Tween
var hide_timer: Timer

var purchase_rows: Array[Dictionary] = []
var last_money: int = -1
var last_hotbar_state: Array = []

func _ready():
	$HBoxContainer.scale = Vector2(icon_scale, icon_scale)
	call_deferred("position_shop_icons")

	hide_timer = Timer.new()
	hide_timer.one_shot = true
	hide_timer.wait_time = 0.2
	add_child(hide_timer)
	hide_timer.timeout.connect(check_tooltip_visibility)

	for panel in [shotgun_tooltip, small_tooltip, mid_tooltip, large_tooltip, energy_tooltip]:
		if not is_instance_valid(panel):
			push_error("AmmoShop: A tooltip node path is invalid.")
			return

		panel.visible = false
		panel.modulate.a = 0.0
		panel.mouse_entered.connect(cancel_tooltip_hide)
		panel.mouse_exited.connect(check_tooltip)

	connect_selection(shotgun_button, shotgun_tooltip)
	connect_selection(small_button, small_tooltip)
	connect_selection(mid_button, mid_tooltip)
	connect_selection(large_button, large_tooltip)
	connect_selection(energy_button, energy_tooltip)

	setup_ammo_labels()
	setup_purchase_rows()

	if not Manager.hotbar_changed.is_connected(refresh_purchase_rows):
		Manager.hotbar_changed.connect(refresh_purchase_rows)

	refresh_purchase_rows()

func position_shop_icons():
	await get_tree().process_frame
	var viewport_size = get_viewport().get_visible_rect().size
	var scaled_height = $HBoxContainer.size.y * icon_scale
	$HBoxContainer.position = Vector2(30, viewport_size.y - scaled_height - 30)

func connect_selection(selection: Control, panel: Control):
	selection.mouse_entered.connect(func():
		hide_timer.stop()
		show_tooltip(selection, panel)
	)
	selection.mouse_exited.connect(check_tooltip)

func show_tooltip(selection: Control, panel: Control):
	hide_timer.stop()

	if tooltip_tween:
		tooltip_tween.kill()

	if is_instance_valid(active_tooltip) and active_tooltip != panel:
		active_tooltip.visible = false

	active_selection = selection
	active_tooltip = panel

	panel.visible = true
	panel.size = panel.get_combined_minimum_size()
	panel.modulate.a = 0.0

	var button_rect = selection.get_global_rect()
	var viewport_size = get_viewport().get_visible_rect().size
	var panel_size = panel.size

	var x = clampf(button_rect.position.x, 8.0, viewport_size.x - panel_size.x - 8.0)
	var y = button_rect.position.y - panel_size.y - 12.0

	if y < 8.0:
		y = button_rect.end.y + 12.0

	var target_position = Vector2(x, y)
	panel.position = target_position + Vector2(0, 8)

	tooltip_tween = create_tween()
	tooltip_tween.set_parallel(true)
	tooltip_tween.tween_property(panel, "modulate:a", 1.0, 0.18)
	tooltip_tween.tween_property(panel, "position", target_position, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func cancel_tooltip_hide():
	hide_timer.stop()

func check_tooltip():
	hide_timer.start()

func check_tooltip_visibility():
	if not is_instance_valid(active_tooltip) or not is_instance_valid(active_selection):
		hide_all_tooltips()
		return

	var mouse_position = get_viewport().get_mouse_position()
	var over_selection = active_selection.get_global_rect().has_point(mouse_position)
	var over_tooltip = active_tooltip.get_global_rect().has_point(mouse_position)

	if not over_selection and not over_tooltip:
		hide_all_tooltips()

func hide_all_tooltips():
	hide_timer.stop()

	var current_tooltip = active_tooltip
	active_tooltip = null
	active_selection = null

	if tooltip_tween:
		tooltip_tween.kill()

	if not is_instance_valid(current_tooltip):
		return

	tooltip_tween = create_tween()
	tooltip_tween.tween_property(current_tooltip, "modulate:a", 0.0, 0.15)
	tooltip_tween.finished.connect(func():
		if is_instance_valid(current_tooltip):
			current_tooltip.visible = false
	)

func hide_for_death():
	hide_timer.stop()

	if tooltip_tween:
		tooltip_tween.kill()

	active_tooltip = null
	active_selection = null
	visible = false

func show_after_death():
	visible = true
	refresh_purchase_rows()

func setup_ammo_labels():
	shotgun_description.text = "Shotgun"
	shotgun_ammo.text = str(shotgun_ammo_amount) + " Ammo"
	shotgun_price_label.text = "$" + str(shotgun_price)

	pistol_description.text = "Pistol"
	pistol_ammo.text = str(pistol_ammo_amount) + " Ammo"
	pistol_price_label.text = "$" + str(pistol_price)

	mp5_description.text = "MP5"
	mp5_ammo.text = str(mp5_ammo_amount) + " Ammo"
	mp5_price_label.text = "$" + str(mp5_price)

	m4_description.text = "M4"
	m4_ammo.text = str(m4_ammo_amount) + " Ammo"
	m4_price_label.text = "$" + str(m4_price)

	ak47_description.text = "AK-47"
	ak47_ammo.text = str(ak47_ammo_amount) + " Ammo"
	ak47_price_label.text = "$" + str(ak47_price)

	rpg_description.text = "RPG"
	rpg_ammo.text = str(rpg_ammo_amount) + " Ammo"
	rpg_price_label.text = "$" + str(rpg_price)

	sniper_description.text = "Sniper"
	sniper_ammo.text = str(sniper_ammo_amount) + " Ammo"
	sniper_price_label.text = "$" + str(sniper_price)

	railgun_description.text = "Railgun"
	railgun_ammo.text = str(railgun_ammo_amount) + " Ammo"
	railgun_price_label.text = "$" + str(railgun_price)

func setup_purchase_rows():
	add_purchase_row(shotgun_row, shotgun_buy_button, "shotgun", shotgun_price, shotgun_ammo_amount, shotgun_max_reserve)
	add_purchase_row(pistol_row, pistol_buy_button, "pistol", pistol_price, pistol_ammo_amount, pistol_max_reserve)
	add_purchase_row(mp5_row, mp5_buy_button, "mp5", mp5_price, mp5_ammo_amount, mp5_max_reserve)
	add_purchase_row(m4_row, m4_buy_button, "m4", m4_price, m4_ammo_amount, m4_max_reserve)
	add_purchase_row(ak47_row, ak47_buy_button, "ak47", ak47_price, ak47_ammo_amount, ak47_max_reserve)
	add_purchase_row(rpg_row, rpg_buy_button, "rpg", rpg_price, rpg_ammo_amount, rpg_max_reserve)
	add_purchase_row(sniper_row, sniper_buy_button, "sniper", sniper_price, sniper_ammo_amount, sniper_max_reserve)
	add_purchase_row(railgun_row, railgun_buy_button, "railgun", railgun_price, railgun_ammo_amount, railgun_max_reserve)

func add_purchase_row(row: Control, old_button: Button, weapon_id: String, price: int, ammo_amount: int, max_reserve: int):
	old_button.visible = false
	old_button.mouse_filter = Control.MOUSE_FILTER_IGNORE

	row.mouse_filter = Control.MOUSE_FILTER_STOP
	set_children_mouse_filter(row)

	row.mouse_entered.connect(_on_purchase_row_hover.bind(row))
	row.mouse_exited.connect(_on_purchase_row_exit.bind(row))
	row.gui_input.connect(_on_purchase_row_input.bind(weapon_id, price, ammo_amount, max_reserve))

	purchase_rows.append({
		"row": row,
		"weapon_id": weapon_id,
		"price": price,
		"ammo_amount": ammo_amount,
		"max_reserve": max_reserve
	})

func set_children_mouse_filter(node: Node):
	for child in node.get_children():
		if child is Control:
			child.mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_children_mouse_filter(child)

func _on_purchase_row_input(event: InputEvent, weapon_id: String, price: int, ammo_amount: int, max_reserve: int):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var row = get_viewport().gui_get_hovered_control()
		if is_instance_valid(row):
			row.accept_event()

		if can_purchase(weapon_id, price, ammo_amount, max_reserve):
			buy_ammo(weapon_id, price, ammo_amount, max_reserve)

func _on_purchase_row_hover(row: Control):
	var info = get_row_info(row)
	if info.is_empty():
		return

	if can_purchase(info.weapon_id, info.price, info.ammo_amount, info.max_reserve):
		row.modulate = Color(1.12, 1.12, 1.12, 1.0)
		row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func _on_purchase_row_exit(row: Control):
	refresh_purchase_rows()

func get_row_info(row: Control) -> Dictionary:
	for info in purchase_rows:
		if info.row == row:
			return info
	return {}

func can_purchase(weapon_id: String, price: int, ammo_amount: int, max_reserve: int) -> bool:
	if Manager.money < price:
		return false

	for i in range(1, 6):
		if Manager.hotbar[i].get("id", "") == weapon_id:
			var reserve = int(Manager.hotbar[i].get("reserve", 0))
			return reserve < max_reserve

	return false

func refresh_purchase_rows():
	for info in purchase_rows:
		var row: Control = info.row
		var can_buy = can_purchase(info.weapon_id, info.price, info.ammo_amount, info.max_reserve)

		if can_buy:
			row.modulate = Color.WHITE
			row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		else:
			row.modulate = Color(0.5, 0.5, 0.5, 0.65)
			row.mouse_default_cursor_shape = Control.CURSOR_FORBIDDEN

	last_money = Manager.money
	last_hotbar_state = Manager.hotbar.duplicate(true)

func _process(_delta):
	if Manager.money != last_money or Manager.hotbar != last_hotbar_state:
		refresh_purchase_rows()

func buy_ammo(weapon_id: String, price: int, amount: int, max_reserve: int):
	if not can_purchase(weapon_id, price, amount, max_reserve):
		refresh_purchase_rows()
		return

	var remaining = 0

	for i in range(1, 6):
		if Manager.hotbar[i].get("id", "") == weapon_id:
			remaining = max_reserve - int(Manager.hotbar[i].get("reserve", 0))
			break

	var actual_amount = mini(amount, remaining)

	if Manager.purchase_ammo(weapon_id, price, actual_amount, max_reserve):
		print("Purchased ", weapon_id, " ammo: ", actual_amount)
	else:
		print("Purchase failed.")

	refresh_purchase_rows()
