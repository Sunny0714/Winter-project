extends CanvasLayer

var player : Player

@export_group("Phase Difficulty")
@export var phase_speeds: Array[float] = [2.0, 3.2, 4.5]
@export var target_widths_degrees: Array[float] = [65.0, 45.0, 28.0]
@export var phase_directions: Array[int] = [1, -1, 1]

@export_group("Display")
@export_range(0.5, 1.0) var panel_screen_ratio: float = 0.9
@export var lock_circle_size: float = 420.0

@onready var background: ColorRect = $Background
@onready var main_panel: Control = $MainPanel
@onready var lock_circle: Control = $MainPanel/LockCircle
@onready var phase_label: Label = $MainPanel/PhaseLabel
@onready var instruction_label: Label = $MainPanel/InstructionLabel
@onready var reward_label: RichTextLabel = $MainPanel/RewardLabel
@onready var timer_label: Label = $MainPanel/TimerLabel

var airdrop: Node2D = null
var current_phase := 0
var needle_angle := 0.0
var target_angle := 0.0
var target_width := 0.0
var running := false

func _ready():
	hide()
	_setup_display()
	get_tree().get_first_node_in_group("player") as Player


func _setup_display():
	var viewport_size = get_viewport().get_visible_rect().size

	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.color = Color(0, 0, 0, 0.35)
	background.mouse_filter = Control.MOUSE_FILTER_STOP

	var panel_size = viewport_size * panel_screen_ratio
	main_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	main_panel.size = panel_size
	main_panel.position = (viewport_size - panel_size) / 2.0

	var margin = 25.0

	# Reward: top left
	reward_label.position = Vector2(margin, 20)
	reward_label.size = Vector2(250, 45)
	reward_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	reward_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	timer_label.position = Vector2(panel_size.x - 275, 20)
	timer_label.size = Vector2(250, 45)
	timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	timer_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	instruction_label.position = Vector2(250, 20)
	instruction_label.size = Vector2(panel_size.x - 500, 45)
	instruction_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	instruction_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	phase_label.position = Vector2(250, 65)
	phase_label.size = Vector2(panel_size.x - 500, 40)
	phase_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	phase_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	lock_circle.size = Vector2(lock_circle_size, lock_circle_size)
	lock_circle.position = (panel_size - lock_circle.size) / 2.0 + Vector2(0, 20)


func start_minigame(crate: Node2D):
	airdrop = crate
	current_phase = 0
	show()
	background.show()
	_setup_display()
	_start_phase()

func _process(delta):
	if not running:
		return

	needle_angle = fposmod(
		needle_angle + phase_speeds[current_phase] * phase_directions[current_phase] * delta,
		TAU)

	lock_circle.set_state(needle_angle, target_angle, target_width)

	if is_instance_valid(airdrop):
		timer_label.text = "Crate expires: " + str(ceili(airdrop.lifetime_timer.time_left)) + "s"


func _input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_cancel_minigame()
			return

	if not running:
		return

	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			get_viewport().set_input_as_handled()
			_stop_needle()

	elif event is InputEventKey:
		if event.keycode == KEY_SPACE and event.pressed and not event.echo:
			get_viewport().set_input_as_handled()
			_stop_needle()


func _cancel_minigame():
	running = false

	if is_instance_valid(airdrop):
		airdrop.interrupt_opening()
	else:
		queue_free()


func _start_phase():
	if current_phase >= 3:
		_complete_minigame()
		return

	running = true
	needle_angle = randf_range(0.0, TAU)
	target_angle = randf_range(0.0, TAU)
	target_width = deg_to_rad(target_widths_degrees[current_phase])

	phase_label.text = "Phase " + str(current_phase + 1) + " / 3"
	instruction_label.text = "Click or press SPACE when the needle is in the green zone."
	reward_label.text = "Cash reward: $" + str(airdrop.remaining_cash_reward)

	lock_circle.set_state(needle_angle, target_angle, target_width)

func _stop_needle():
	if not running:
		return

	running = false

	var difference = abs(wrapf(needle_angle - target_angle, -PI, PI))

	if difference <= target_width / 2.0:
		current_phase += 1

		if current_phase >= 3:
			_complete_minigame()
		else:
			_start_phase()
	else:
		_fail_minigame()

func _fail_minigame():
	running = false

	if is_instance_valid(airdrop):
		airdrop.on_minigame_failed()
	else:
		queue_free()

func _complete_minigame():
	running = false
	if is_instance_valid(airdrop):
		airdrop.on_minigame_completed()
	else:
		queue_free()
		await get_tree().process_frame
		player.input_locked = false
