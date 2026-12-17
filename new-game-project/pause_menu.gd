
extends CanvasLayer

var player: Node2D
var menu: Control
var background: ColorRect
var main_center: CenterContainer
var settings_center: CenterContainer
var binding_buttons := {}
var keycodes := {}
var binding_types := {}
var waiting_action := ""

const CONFIG_PATH := "user://keybinds.cfg"

var keybinds := [
	{"label": "Slot 1 (Fist)", "action": "slot_1", "default": KEY_1},
	{"label": "Slot 2", "action": "slot_2", "default": KEY_2},
	{"label": "Slot 3", "action": "slot_3", "default": KEY_3},
	{"label": "Slot 4", "action": "slot_4", "default": KEY_4},
	{"label": "Slot 5", "action": "slot_5", "default": KEY_5},
	{"label": "Slot 6", "action": "slot_6", "default": KEY_6},
	{"label": "Interact", "action": "interact", "default": KEY_E},
	{"label": "Dash", "action": "dash", "default": KEY_SPACE},
	{"label": "Reload", "action": "reload", "default": KEY_R}
]

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	player = get_tree().get_first_node_in_group("player")
	_load_keybinds()
	_build_ui()
	menu.visible = false
	print("PAUSE MENU READY: ", get_path())

func _build_ui():
	menu = Control.new()
	menu.name = "PauseMenuUI"
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.mouse_filter = Control.MOUSE_FILTER_STOP
	menu.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(menu)

	background = ColorRect.new()
	background.name = "Background"
	background.color = Color(0, 0, 0, 0.75)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(background)

	main_center = CenterContainer.new()
	main_center.name = "MainMenu"
	main_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(main_center)

	var main_panel = _make_panel(Vector2(420, 0))
	main_center.add_child(main_panel)

	var main_box = _make_box()
	main_panel.add_child(main_box)

	main_box.add_child(_make_title("PAUSED", 42))

	var resume_button = _make_button("RESUME")
	resume_button.pressed.connect(_resume_game)
	main_box.add_child(resume_button)

	var settings_button = _make_button("SETTINGS")
	settings_button.pressed.connect(_open_settings)
	main_box.add_child(settings_button)

	var quit_button = _make_button("QUIT")
	quit_button.pressed.connect(_quit_game)
	main_box.add_child(quit_button)

	settings_center = CenterContainer.new()
	settings_center.name = "SettingsMenu"
	settings_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	settings_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	settings_center.visible = false
	menu.add_child(settings_center)

	_build_settings()

func _build_settings():
	var panel = _make_panel(Vector2(520, 0))
	settings_center.add_child(panel)

	var box = _make_box()
	panel.add_child(box)

	box.add_child(_make_title("SETTINGS", 36))
	box.add_child(_make_title("KEYBINDS", 24))

	var scroll = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(470, 390)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(scroll)

	var list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)

	for item in keybinds:
		var action = item["action"]

		var row = HBoxContainer.new()
		row.add_theme_constant_override("separation", 15)
		list.add_child(row)

		var label = Label.new()
		label.text = item["label"]
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 19)
		row.add_child(label)

		var button = _make_button(_get_binding_text(action))
		button.custom_minimum_size = Vector2(150, 42)
		button.pressed.connect(_start_rebind.bind(action))
		row.add_child(button)

		binding_buttons[action] = button

	var back_button = _make_button("BACK")
	back_button.pressed.connect(_back_to_menu)
	box.add_child(back_button)

func _make_panel(minimum_size: Vector2) -> PanelContainer:
	var panel = PanelContainer.new()
	panel.custom_minimum_size = minimum_size
	panel.mouse_filter = Control.MOUSE_FILTER_STOP

	var style = StyleBoxFlat.new()
	style.bg_color = Color("#171b25")
	style.border_color = Color("#52647d")
	style.set_border_width_all(3)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(25)
	panel.add_theme_stylebox_override("panel", style)

	return panel

func _make_box() -> VBoxContainer:
	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 15)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return box

func _make_title(value: String, font_size: int) -> Label:
	var label = Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("#e8f1ff"))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _make_button(value: String) -> Button:
	var button = Button.new()
	button.text = value
	button.custom_minimum_size = Vector2(260, 48)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 20)

	button.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85))
	button.add_theme_color_override("font_hover_color", Color.WHITE)

	var normal = StyleBoxFlat.new()
	normal.bg_color = Color("#1f1f1f")
	normal.border_color = Color("#4d4d4d")
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(6)

	var hover = StyleBoxFlat.new()
	hover.bg_color = Color("#404040")
	hover.border_color = Color("#66bfff")
	hover.set_border_width_all(2)
	hover.set_corner_radius_all(6)

	var pressed = StyleBoxFlat.new()
	pressed.bg_color = Color("#151515")
	pressed.border_color = Color("#4d99cc")
	pressed.set_border_width_all(2)
	pressed.set_corner_radius_all(6)

	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", normal)

	return button

func _input(event):
	if waiting_action != "":
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_ESCAPE:
				_cancel_rebind()
			else:
				var key = event.keycode
				if key == KEY_UNKNOWN:
					key = event.physical_keycode
				_apply_key(waiting_action, key)
			get_viewport().set_input_as_handled()
			return

		if event is InputEventMouseButton and event.pressed:
			if event.button_index >= MOUSE_BUTTON_LEFT and event.button_index <= MOUSE_BUTTON_RIGHT:
				_apply_mouse(waiting_action, event.button_index)
				get_viewport().set_input_as_handled()
				return

		return

	if event.is_action_pressed("pause"):
		if menu.visible:
			if settings_center.visible:
				_back_to_menu()
			else:
				_resume_game()
		else:
			_open_menu()

		get_viewport().set_input_as_handled()

func _open_menu():
	menu.visible = true
	main_center.visible = true
	settings_center.visible = false
	_set_game_ui_visible(false)
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _resume_game():
	waiting_action = ""
	menu.visible = false
	get_tree().paused = false
	_set_game_ui_visible(true)
	#Input.mouse_mode = Input.MOUSE_MODE_HIDDEN

func _open_settings():
	main_center.visible = false
	settings_center.visible = true

func _back_to_menu():
	waiting_action = ""
	main_center.visible = true
	settings_center.visible = false

func _quit_game():
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().quit()

func _start_rebind(action: String):
	waiting_action = action
	binding_buttons[action].text = "PRESS A KEY..."

func _cancel_rebind():
	var action = waiting_action
	waiting_action = ""
	binding_buttons[action].text = _get_binding_text(action)

func _apply_key(action: String, key: int):
	keycodes[action] = key
	binding_types[action] = "key"
	_update_input_map(action)
	_save_keybind(action, key, "key")
	binding_buttons[action].text = _get_binding_text(action)
	waiting_action = ""

func _apply_mouse(action: String, button_index: int):
	keycodes[action] = button_index
	binding_types[action] = "mouse"
	_update_input_map(action)
	_save_keybind(action, button_index, "mouse")
	binding_buttons[action].text = _get_binding_text(action)
	waiting_action = ""

func _update_input_map(action: String):
	if not InputMap.has_action(action):
		InputMap.add_action(action)

	InputMap.action_erase_events(action)

	if binding_types[action] == "mouse":
		var mouse_event = InputEventMouseButton.new()
		mouse_event.button_index = keycodes[action]
		InputMap.action_add_event(action, mouse_event)
	else:
		var key_event = InputEventKey.new()
		key_event.keycode = keycodes[action]
		key_event.physical_keycode = keycodes[action]
		InputMap.action_add_event(action, key_event)

func _get_binding_text(action: String) -> String:
	if binding_types.get(action, "key") == "mouse":
		return "MOUSE " + str(keycodes[action])
	return OS.get_keycode_string(keycodes[action])

func _load_keybinds():
	var config = ConfigFile.new()
	config.load(CONFIG_PATH)

	for item in keybinds:
		var action = item["action"]
		keycodes[action] = int(config.get_value("keybinds", action, item["default"]))
		binding_types[action] = str(config.get_value("keybinds", action + "_type", "key"))
		_update_input_map(action)

func _save_keybind(action: String, key: int, type: String):
	var config = ConfigFile.new()
	config.load(CONFIG_PATH)
	config.set_value("keybinds", action, key)
	config.set_value("keybinds", action + "_type", type)
	config.save(CONFIG_PATH)

func _set_game_ui_visible(enabled: bool):
	if player == null:
		player = get_tree().get_first_node_in_group("player")

	if player == null:
		return

	var paths = [
		"CanvasLayer/HealthBar",
		"CanvasLayer/DamageBar",
		"CanvasLayer/MoneyLabel",
		"CanvasLayer/TextureRect",
		"CanvasLayer/DashBar",
		"HealthIndicators",
		"AmmoShop",
		"Wave",
		"HotbarUI"
	]

	for path in paths:
		var node = player.get_node_or_null(path)
		if node:
			node.visible = enabled
