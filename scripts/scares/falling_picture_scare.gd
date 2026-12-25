# falling_picture_scare.gd
# A picture drops off the wall just after you've walked past it.
# Put the zone a few steps further on than the picture.
extends ScareZone

@export var picture: Node3D
@export var floor_y: float = 0.25        # height of the picture's middle once it has landed
@export var lean: float = 14.0           # degrees it leans back against the wall
@export var fall_time: float = 0.42
@export var crash_sound: AudioStream = preload("res://assets/audio/sfx/scares/picture_crash.ogg")


func scare(player: Node) -> void:
	# It slips to one side first (one nail lets go), then drops.
	var fall := create_tween()
	fall.tween_property(picture, "rotation:z", deg_to_rad(9.0), 0.12)
	fall.tween_interval(0.25)
	fall.tween_property(picture, "position:y", floor_y, fall_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await fall.finished
	play_sound_at(crash_sound, picture.global_position, 4.0, 40.0)
	rest_on_floor()
	player.shake(0.012, 0.25)


func already_done() -> void:
	picture.position.y = floor_y
	rest_on_floor()


func rest_on_floor() -> void:
	picture.position += picture.basis.z * 0.12      # its foot slides out from the wall
	picture.rotation.z = deg_to_rad(-3.0)
	picture.rotation.x = deg_to_rad(-lean)
