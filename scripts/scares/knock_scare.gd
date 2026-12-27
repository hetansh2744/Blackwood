# knock_scare.gd
# Three slow knocks, from the other side of a door that has been locked for
# years. (Hetansh liked this idea, 25 Dec.) Nothing else happens. That's all.
# Put a Marker3D child called "From" just behind the door.
extends ScareZone

const KNOCKS := preload("res://assets/audio/sfx/scares/three_knocks.ogg")
const LOCKED := preload("res://assets/audio/sfx/objects/door_locked.ogg")

@export var wait_first: float = 1.2      # seconds: let the player come closer first
@export var volume_db: float = 4.0


func scare(_player: Node) -> void:
	await get_tree().create_timer(wait_first).timeout
	play_sound_at(KNOCKS, $From.global_position, volume_db, 30.0)
	# A long pause, just enough to think it's over. Then the handle.
	await get_tree().create_timer(7.0).timeout
	play_sound_at(LOCKED, $From.global_position, volume_db - 6.0, 20.0)
