# world_sound.gd
# Plays one sound at a spot in the world and tidies up after itself, in one
# line:  WorldSound.play(self, SOME_SOUND, -6.0)
# Handy for things that disappear when used (a picked-up key can't play its
# own sound, because it no longer exists), so the speaker is added to the
# level instead of to the thing.
class_name WorldSound


static func play(thing: Node3D, sound: AudioStream, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	var speaker := AudioStreamPlayer3D.new()
	speaker.stream = sound
	speaker.volume_db = volume_db
	speaker.pitch_scale = pitch * randf_range(0.95, 1.05)   # never exactly the same twice
	speaker.unit_size = 4.0
	speaker.bus = "World"
	thing.get_tree().current_scene.add_child(speaker)
	speaker.global_position = thing.global_position
	speaker.finished.connect(speaker.queue_free)   # remove the speaker when it's done
	speaker.play()
