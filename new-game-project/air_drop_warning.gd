extends Node2D

signal warning_finished(landing_position: Vector2)

@export_group("Warning")
@export var warning_duration: float = 15.0
@export var circle_radius: float = 120.0
@export var starting_radius: float = 10.0
@export var circle_color: Color = Color("#6c6c6c87")

@export_group("Landing Dust")
@export var dust_duration: float = 0.7
@export var dust_particle_count: int = 24
@export var dust_spread: float = 85.0
@export var dust_color: Color = Color("#A69C8C")

@export var indicator_scene: PackedScene

@onready var countdown: Label = $Countdown

var elapsed_time := 0.0
var active := false
var landing_position := Vector2.ZERO
var current_radius := 8.0
var dust_particles: Array = []
var dust_active := false
var dust_elapsed := 0.0
var indicator_instance: Node = null

func _ready():
	countdown.hide()

func start_warning(position_to_land: Vector2, duration: float = -1.0):
	landing_position = position_to_land
	global_position = landing_position
	elapsed_time = 0.0

	if duration > 0:
		warning_duration = duration

	current_radius = starting_radius
	countdown.text = str(ceili(warning_duration)) + "s"
	countdown.show()
	active = true
	show()

	if indicator_scene != null:
		if is_instance_valid(indicator_instance):
			indicator_instance.queue_free()

		indicator_instance = indicator_scene.instantiate()
		get_tree().current_scene.add_child(indicator_instance)
		indicator_instance.get_node("Arrow").set_target(self)

	queue_redraw()

func _process(delta):
	if active:
		elapsed_time += delta
		var progress = clampf(elapsed_time / warning_duration, 0.0, 1.0)

		current_radius = lerpf(starting_radius, circle_radius, progress)
		countdown.text = str(ceili(maxf(warning_duration - elapsed_time, 0.0))) + "s"

		if elapsed_time >= warning_duration:
			active = false
			countdown.hide()
			_create_landing_dust()
			warning_finished.emit(landing_position)

	if dust_active:
		dust_elapsed += delta

		for particle in dust_particles:
			particle.position += particle.velocity * delta
			particle.velocity *= 0.94

		if dust_elapsed >= dust_duration:
			dust_active = false
			queue_free()

	queue_redraw()

func _draw():
	if active:
		draw_circle(Vector2.ZERO, current_radius, circle_color)

	if dust_active:
		for particle in dust_particles:
			var fade = clampf(1.0 - dust_elapsed / dust_duration, 0.0, 1.0)
			var color = Color(
				dust_color.r,
				dust_color.g,
				dust_color.b,
				dust_color.a * fade
			)
			draw_circle(particle.position, particle.size * fade, color)

func _create_landing_dust():
	dust_particles.clear()
	dust_elapsed = 0.0
	dust_active = true

	for i in range(dust_particle_count):
		var angle = randf_range(0.0, TAU)
		var speed = randf_range(dust_spread * 0.3, dust_spread)
		var direction = Vector2.RIGHT.rotated(angle)

		dust_particles.append({
			"position": direction * randf_range(5.0, 15.0),
			"velocity": direction * speed + Vector2(0, -randf_range(5.0, 25.0)),
			"size": randf_range(3.0, 7.0)
		})

func _exit_tree():
	if is_instance_valid(indicator_instance):
		indicator_instance.queue_free()
