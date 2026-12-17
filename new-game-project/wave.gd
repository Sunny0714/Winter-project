extends CanvasLayer

var announcement_id: int = 0

@onready var wave_counter: Label = find_child("WaveCounter", true, false)
@onready var wave_announcement: Label = find_child("WaveAnnouncement", true, false)

func _ready():
	if wave_counter == null or wave_announcement == null:
		push_error("WaveCounter or WaveAnnouncement not found under " + str(get_path()))
		return
	wave_counter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wave_announcement.mouse_filter = Control.MOUSE_FILTER_IGNORE
	setup_wave_counter()
	setup_wave_announcement()
	wave_counter.text = "WAVE: 0"
	wave_counter.show()
	wave_announcement.hide()

func setup_wave_counter():
	wave_counter.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	wave_counter.position = Vector2(1220, 20)
	wave_counter.size = Vector2(1, 1)
	wave_counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	wave_counter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	wave_counter.add_theme_font_size_override("font_size", 20)

func setup_wave_announcement():
	wave_announcement.set_anchors_preset(Control.PRESET_CENTER)
	wave_announcement.position = Vector2(270, 190)
	wave_announcement.size = Vector2(800, 180)
	wave_announcement.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wave_announcement.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	wave_announcement.add_theme_font_size_override("font_size", 64)

func start_new_wave(wave_number: int):
	if wave_counter == null or wave_announcement == null:
		push_error("Cannot update wave UI: Labels are missing.")
		return
	announcement_id += 1
	var current_id = announcement_id
	wave_counter.text = "WAVE: " + str(wave_number)
	wave_counter.show()
	wave_announcement.text = "WAVE " + str(wave_number)
	wave_announcement.show()
	await get_tree().create_timer(2.0).timeout
	if current_id == announcement_id:
		wave_announcement.hide()
