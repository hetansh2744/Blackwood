# balcony_steps_scare.gd
# Someone runs along the balcony above your head, from one end to the other.
# The sound moves with the steps, so you can hear which way they went.
# Needs two Marker3D children, "From" and "To".
extends ScareZone

@export var step_every: float = 0.21     # seconds between steps (small = running)
@export var step_length: float = 0.95    # metres per step
@export var step_sounds: Array[AudioStream] = []

@onready var from_point: Marker3D = $From
@onready var to_point: Marker3D = $To


func scare(_player: Node) -> void:
	var steps := int(from_point.global_position.distance_to(to_point.global_position) / step_length)
	for i in steps + 1:
		var where := from_point.global_position.lerp(to_point.global_position, float(i) / steps)
		var sound := play_sound_at(step_sounds.pick_random(), where, 6.0, 45.0)
		sound.unit_size = 14.0                       # carries well through the big hall
		sound.pitch_scale = randf_range(1.15, 1.35)  # higher = lighter feet, like a child's
		await get_tree().create_timer(step_every).timeout
