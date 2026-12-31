# scare_zone.gd
# The base for every triggered scare: an invisible box (Area3D) in the level.
# When the player walks into it, scare() runs. By default each scare happens
# only once per playthrough: it is remembered in GameState like a picked-up
# key, so loading a save doesn't replay it.
#
# New concept: an Area3D doesn't block anything; it just notices when a
# body enters or leaves its CollisionShape3D (the body_entered signal).
#
# To make a new scare: make a script that "extends ScareZone" and write
# your own scare(player) function (and already_done() if the world should
# look different after the scare, like a gate that stays shut).
class_name ScareZone
extends Area3D

signal triggered

@export var play_once: bool = true
## Only after this has happened (an event, e.g. "read:ch4_candles"). Empty =
## from the start. Handy when a scare should wait until you come back.
@export var only_after: String = ""


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	if play_once and GameState.is_done(save_id()):
		monitoring = false
		already_done()


# Unique name for the save file (the node's path in the scene tree).
func save_id() -> String:
	return str(get_path())


func _on_body_entered(body: Node) -> void:
	if not body.is_in_group("player"):
		return
	if only_after != "" and GameState.event_count(only_after) == 0:
		return
	if play_once:
		GameState.mark_done(save_id())
		set_deferred("monitoring", false)   # stop watching; it won't fire again
	triggered.emit()
	scare(body)


# Each scare script replaces these two.
func scare(_player: Node) -> void:
	pass


func already_done() -> void:
	pass


# Helper: play a sound at a point in the world.
# AudioStreamPlayer3D makes the sound come from that place (left/right,
# near/far), which is what makes footsteps behind you so creepy.
func play_sound_at(stream: AudioStream, where: Vector3, volume_db: float = 0.0, max_distance: float = 60.0) -> AudioStreamPlayer3D:
	return WorldSound.play_at(get_tree(), stream, where, volume_db, 1.0, 10.0, max_distance)
