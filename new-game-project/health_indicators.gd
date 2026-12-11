extends CanvasLayer

@onready var hbox: HBoxContainer = $HBoxContainer
@onready var health_percentage = $HBoxContainer/HealthPercentage
@onready var health_icon = $HBoxContainer/HealthIcon
@onready var health_tooltip = $HealthTooltip
@onready var health_item_icon = $HealthTooltip/VBoxContainer/HealthRow/ItemIcon
@onready var health_item_name = $HealthTooltip/VBoxContainer/HealthRow/Discriptions
@onready var health_hybrid_icon = $HealthTooltip/VBoxContainer/HybridRow/ItemIcon
@onready var health_hybrid_name = $HealthTooltip/VBoxContainer/HybridRow/Discriptions

@onready var blue_percentage = $HBoxContainer/BluePercentage
@onready var blue_icon = $HBoxContainer/BlueIcon
@onready var blue_tooltip = $BlueTooltip
@onready var blue_item_name = $BlueTooltip/VBoxContainer/BlueRow/Discriptions
@onready var blue_item_icon = $BlueTooltip/VBoxContainer/BlueRow/ItemIcon
@onready var blue_purple_item_name = $BlueTooltip/VBoxContainer/PurpleRow/Discriptions
@onready var blue_purple_item_icon = $BlueTooltip/VBoxContainer/PurpleRow/ItemIcon
@onready var blue_hybrid_name = $BlueTooltip/VBoxContainer/HybridRow/Discriptions
@onready var blue_hybrid_icon = $BlueTooltip/VBoxContainer/HybridRow/ItemIcon

@onready var purple_percentage = $HBoxContainer/PurplePercentage
@onready var purple_icon = $HBoxContainer/PurpleIcon
@onready var purple_tooltip = $PurpleTooltip
@onready var purple_item_icon = $PurpleTooltip/VBoxContainer/PurpleRow/ItemIcon
@onready var purple_item_name = $PurpleTooltip/VBoxContainer/PurpleRow/Discriptions
@onready var purple_hybrid_icon = $PurpleTooltip/VBoxContainer/HybridRow/ItemIcon
@onready var purple_hybrid_name = $PurpleTooltip/VBoxContainer/HybridRow/Discriptions

func _ready():
	health_item_icon.custom_minimum_size = Vector2(48, 32)
	hbox.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	hbox.position = Vector2(1850, 575)
	hbox.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	hbox.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hbox.scale = Vector2(0.1, 0.1)
	hbox.pivot_offset = Vector2.ZERO
	health_tooltip.hide()
	blue_tooltip.hide()
	purple_tooltip.hide()
	health_tooltip.z_index = 10
	blue_tooltip.z_index = 10
	purple_tooltip.z_index = 10
	health_tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	blue_tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	purple_tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	style_percentage(health_percentage, Color("#39FF70"))
	style_percentage(blue_percentage, Color("#38BDF8"))
	style_percentage(purple_percentage, Color("#C084FC"))
	health_icon.mouse_entered.connect(func():
		show_tooltip(health_icon, health_tooltip))
	health_icon.mouse_exited.connect(func():
		health_tooltip.hide())
	blue_icon.mouse_entered.connect(func():
		show_tooltip(blue_icon, blue_tooltip))
	blue_icon.mouse_exited.connect(func():
		blue_tooltip.hide())
	purple_icon.mouse_entered.connect(func():
		show_tooltip(purple_icon, purple_tooltip))
	purple_icon.mouse_exited.connect(func():
		purple_tooltip.hide())

	health_item_name.text = "Medkit"
	blue_item_name.text = "Blue Potion"
	blue_purple_item_name.text = "Purple Potion"
	purple_item_name.text = "Purple Potion"

	health_hybrid_name.text = "Hybrid"
	blue_hybrid_name.text = "Hybrid"
	purple_hybrid_name.text = "Hybrid"

	for label in [health_percentage, blue_percentage, purple_percentage]:
		label.custom_minimum_size.x = 300
		label.clip_text = true
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	for item_icon in [health_item_icon, blue_item_icon, blue_purple_item_icon, purple_item_icon, health_hybrid_icon, blue_hybrid_icon, purple_hybrid_icon]:
		item_icon.custom_minimum_size = Vector2(32, 32)
		item_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		item_icon.get_parent().add_theme_constant_override("separation", 5)

func show_tooltip(icon: Control, tooltip: Control):
	tooltip.reset_size()
	var icon_rect = icon.get_global_rect()
	var tooltip_size = tooltip.size
	tooltip.global_position = Vector2(icon_rect.get_center().x - tooltip_size.x / 2.0, icon_rect.position.y - tooltip_size.y - 10)
	tooltip.show()

func update_values(health: float, max_health: float, blue: float, max_blue: float, purple: float, max_purple: float):
	update_indicator(health_percentage, health_icon, health, max_health)
	update_indicator(blue_percentage, blue_icon, blue, max_blue)
	update_indicator(purple_percentage, purple_icon, purple, max_purple)

func update_indicator(label: Label, icon: TextureRect, current: float, maximum: float):
	var percentage = (current / maximum) * 100.0 if maximum > 0 else 0.0
	label.text = str(roundi(percentage)) + "%"
	icon.modulate.a = 1.0 if current > 0 else 0.3

func style_percentage(label: Label, color: Color):
	label.add_theme_font_size_override("font_size", 120)
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("outline_size", 10)
	label.add_theme_color_override("font_outline_color", Color.BLACK)

func set_menu_open(is_open: bool):
	hbox.visible = not is_open
