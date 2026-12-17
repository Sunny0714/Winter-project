extends CanvasLayer

const PANEL_SIZE = Vector2(430, 0)
const BUTTON_SIZE = Vector2(300, 52)

var background: ColorRect
var panel: PanelContainer
var respawn: Button
var resume: Button
var quit: Button
var menu_tween: Tween
var player: Node


func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 110

	player = get_parent().get_node_or_null("Player")

	if player == null:
		player = get_tree().get_first_node_in_group("player")

	if player == null:
		push_error("DeathMenu: Could not find Player.")

	_build_ui()
	visible = false


func _build_ui():
	background = ColorRect.new()
	background.color = Color(0, 0, 0, 0.78)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_STOP
	background.modulate.a = 0
	add_child(background)

	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	panel = PanelContainer.new()
	panel.custom_minimum_size = PANEL_SIZE
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.modulate.a = 0
	center.add_child(panel)

	var panel_style = StyleBoxFlat.new()
	panel_style.bg_color = Color(0.055, 0.065, 0.08, 0.98)
	panel_style.border_color = Color(0.25, 0.35, 0.45)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(10)
	panel_style.content_margin_left = 35
	panel_style.content_margin_right = 35
	panel_style.content_margin_top = 30
	panel_style.content_margin_bottom = 30
	panel.add_theme_stylebox_override("panel", panel_style)

	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	panel.add_child(box)

	var title = Label.new()
	title.text = "YOU DIED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", Color(0.85, 0.9, 1.0))
	box.add_child(title)

	var spacer = Control.new()
	spacer.custom_minimum_size.y = 12
	box.add_child(spacer)

	respawn = _make_button("RESPAWN")
	respawn.pressed.connect(_on_respawn_pressed)
	box.add_child(respawn)

	resume = _make_button("MAIN MENU")
	resume.pressed.connect(_on_main_menu_pressed)
	box.add_child(resume)

	quit = _make_button("QUIT")
	quit.pressed.connect(_on_quit_pressed)
	box.add_child(quit)


func _make_button(button_text: String) -> Button:
	var button = Button.new()
	button.text = button_text
	button.custom_minimum_size = BUTTON_SIZE
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 18)

	button.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)

	button.add_theme_stylebox_override(
		"normal",
		_make_button_style(Color(0.12, 0.13, 0.16), Color(0.3, 0.32, 0.36))
	)

	button.add_theme_stylebox_override(
		"hover",
		_make_button_style(Color(0.18, 0.21, 0.26), Color(0.3, 0.65, 1.0))
	)

	button.add_theme_stylebox_override(
		"pressed",
		_make_button_style(Color(0.08, 0.1, 0.14), Color(0.2, 0.5, 0.85))
	)

	button.add_theme_stylebox_override(
		"focus",
		_make_button_style(Color(0.12, 0.13, 0.16), Color(0.3, 0.32, 0.36))
	)

	button.mouse_entered.connect(_animate_button.bind(button, Vector2(1.04, 1.04)))
	button.mouse_exited.connect(_animate_button.bind(button, Vector2.ONE))

	return button


func _make_button_style(bg: Color, border: Color) -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	return style


func _animate_button(button: Button, target_scale: Vector2):
	var tween = create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(button, "scale", target_scale, 0.12)


func show_death_menu():
	if visible:
		return

	_set_game_ui_visible(false)

	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	_play_open_animation()


func _play_open_animation():
	if menu_tween and menu_tween.is_running():
		menu_tween.kill()

	background.modulate.a = 0
	panel.modulate.a = 0
	panel.scale = Vector2(0.95, 0.95)
	panel.pivot_offset = panel.size / 2

	menu_tween = create_tween()
	menu_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	menu_tween.set_parallel(true)

	menu_tween.tween_property(background, "modulate:a", 1.0, 0.2)
	menu_tween.tween_property(panel, "modulate:a", 1.0, 0.25)
	menu_tween.tween_property(
		panel, "scale", Vector2.ONE, 0.25
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_respawn_pressed():
	get_tree().paused = false
	#Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	get_tree().reload_current_scene()


func _on_main_menu_pressed():
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://start_menu.tscn")


func _on_quit_pressed():
	get_tree().quit()


func _set_game_ui_visible(enabled: bool):
	if not is_instance_valid(player):
		return

	var paths = [
		"CanvasLayer",
		"Wave",
		"AmmoShop",
		"HealthIndicators"
	]

	for path in paths:
		var node = player.get_node_or_null(path)

		if node:
			node.visible = enabled
