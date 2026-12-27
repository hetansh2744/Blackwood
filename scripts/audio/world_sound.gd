# world_sound.gd
# Plays one sound at a spot in the world, in one line:
#     WorldSound.play(self, SOME_SOUND, -6.0)
# Handy for things that disappear when used: a picked-up key can't play its
# own sound, because it no longer exists.
#
# It keeps a small set of speakers and uses them again and again. (Fix 27 Dec:
# it used to make a new speaker for every sound and delete it afterwards.
# Deleting speakers while the engine is mixing sound can, rarely, crash Godot.
# So: never make and delete speakers for short sounds, use this instead.)
class_name WorldSound

const SPEAKER_COUNT := 24

# "static" = shared by the whole game, not one per object.
static var speakers: Array[AudioStreamPlayer3D] = []
static var next_speaker := 0


## Play a sound where "thing" is.
static func play(thing: Node3D, sound: AudioStream, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	# A little random pitch, so it's never exactly the same twice.
	play_at(thing.get_tree(), sound, thing.global_position, volume_db, pitch * randf_range(0.95, 1.05), 4.0)


## Play a sound at any point. Returns the speaker, in case you want to move it
## or stop it. It will be used again for other sounds, so before you touch it
## later, check still_playing() below, and never delete it.
static func play_at(tree: SceneTree, sound: AudioStream, where: Vector3, volume_db: float = 0.0, pitch: float = 1.0, unit_size: float = 10.0, max_distance: float = 0.0) -> AudioStreamPlayer3D:
	var speaker := free_speaker(tree)
	speaker.stop()
	speaker.stream = sound
	speaker.volume_db = volume_db
	speaker.pitch_scale = pitch
	speaker.unit_size = unit_size          # bigger = carries farther
	speaker.max_distance = max_distance    # 0 = no limit
	speaker.global_position = where
	speaker.play()
	return speaker


## Is this speaker still playing the sound you gave it?
static func still_playing(speaker: AudioStreamPlayer3D, sound: AudioStream) -> bool:
	return is_instance_valid(speaker) and speaker.playing and speaker.stream == sound


# A speaker that's silent right now. All busy? Then take over the next in line.
static func free_speaker(tree: SceneTree) -> AudioStreamPlayer3D:
	if speakers.is_empty():
		# They hang under the root, above the level, so they are never deleted
		# when a level ends.
		for i in SPEAKER_COUNT:
			var speaker := AudioStreamPlayer3D.new()
			speaker.name = "WorldSpeaker%d" % (i + 1)
			speaker.bus = "World"
			tree.root.add_child(speaker)
			speakers.append(speaker)
	for speaker in speakers:
		if not speaker.playing:
			return speaker
	next_speaker = (next_speaker + 1) % speakers.size()
	return speakers[next_speaker]
