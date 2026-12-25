# rocking_chair_scare.gd
# The chair in the corner is rocking when you come in. When you get close it
# stops, all at once, as if somebody just stood up.
extends ScareZone

@export var chair: Node3D
@export var rock_angle: float = 9.0      # degrees each way
@export var rock_time: float = 2.4       # seconds for one full rock
@export var stop_distance: float = 2.2   # metres
@export var creak_sound: AudioStream = preload("res://assets/audio/sfx/scares/rocking_chair.ogg")

var watching: Node3D = null              # the player, while the chair is rocking
var start_basis: Basis
var time: float = 0.0
var creak: AudioStreamPlayer3D


func scare(player: Node) -> void:
	start_basis = chair.transform.basis
	watching = player
	creak = play_sound_at(creak_sound, chair.global_position, 0.0, 20.0)


func _process(delta: float) -> void:
	if watching == null:
		return
	time += delta
	# sin() goes smoothly back and forth, exactly what a rocking chair does.
	var angle := deg_to_rad(rock_angle) * sin(time * TAU / rock_time)
	chair.transform.basis = start_basis * Basis(Vector3.RIGHT, angle)
	if watching.global_position.distance_to(chair.global_position) < stop_distance:
		watching = null
		chair.transform.basis = start_basis
		if is_instance_valid(creak):
			creak.stop()
			creak.queue_free()
