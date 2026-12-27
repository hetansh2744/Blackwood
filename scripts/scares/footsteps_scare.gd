# footsteps_scare.gd
# Footsteps on the gravel, right behind you. The sound follows a few metres
# behind the player, and stops dead the moment you turn round. Nothing there.
extends ScareZone

@export var steps_sound: AudioStream = preload("res://assets/audio/sfx/scares/footsteps_behind.ogg")
@export var distance_behind: float = 4.0

var player_ref: Node3D
var steps: AudioStreamPlayer3D


func scare(player: Node) -> void:
	player_ref = player
	steps = play_sound_at(steps_sound, behind_player(), 2.0, 25.0)


func _physics_process(_delta: float) -> void:
	if steps == null:
		return
	if not WorldSound.still_playing(steps, steps_sound):
		steps = null   # finished: that speaker is not ours any more
		return
	steps.global_position = behind_player()
	# Turned round to look? The footsteps stop instantly.
	var to_sound := (steps.global_position - player_ref.global_position).normalized()
	var looking: Vector3 = -player_ref.get_node("Head/Camera3D").global_transform.basis.z
	if looking.dot(to_sound) > 0.3:
		steps.stop()
		steps = null


func behind_player() -> Vector3:
	var back: Vector3 = player_ref.global_transform.basis.z   # +Z is behind the player
	return player_ref.global_position + back * distance_behind + Vector3(0, 0.1, 0)
