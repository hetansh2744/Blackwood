# knock_scare.gd
# Three slow knocks, from the other side of a door that has been locked for
# years. (Hetansh liked this idea, 25 Dec.) Nothing else happens. That's all.
# Put a Marker3D child called "From" just behind the door.
#
# It can also come from inside a piece of furniture: set "shaking" to its
# Model node, and it jumps with every knock, so you see where it comes from.
extends ScareZone

const KNOCKS := preload("res://assets/audio/sfx/scares/three_knocks.ogg")
const LOCKED := preload("res://assets/audio/sfx/objects/door_locked.ogg")
const KNOCK_GAP := 1.5                   # seconds between two knocks in the sound

@export var wait_first: float = 1.2      # seconds: let the player come closer first
@export var volume_db: float = 4.0
@export var shaking: Node3D              # may stay empty


func scare(player: Node) -> void:
	await get_tree().create_timer(wait_first, false).timeout
	play_sound_at(KNOCKS, $From.global_position, volume_db, 30.0)
	for i in 3:
		jolt(1.0)
		await get_tree().create_timer(KNOCK_GAP, false).timeout
	await after_knocks(player)
	if not is_inside_tree():
		return
	play_sound_at(LOCKED, $From.global_position, volume_db - 6.0, 20.0)
	for i in 4:
		jolt(0.4)
		await get_tree().create_timer(0.13, false).timeout


# A long pause, just enough to think it's over. Then the handle.
# (wardrobe_eye_scare.gd does something else here.)
func after_knocks(_player: Node) -> void:
	await get_tree().create_timer(2.5, false).timeout


# One bump: it leans towards you very fast, and rocks back to where it was.
func jolt(strength: float) -> void:
	if shaking == null:
		return
	var bump := create_tween()
	bump.tween_property(shaking, "rotation:x", deg_to_rad(2.2) * strength, 0.04)
	bump.tween_property(shaking, "rotation:x", deg_to_rad(-0.7) * strength, 0.09)
	bump.tween_property(shaking, "rotation:x", 0.0, 0.12)
