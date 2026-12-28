# piano_scare.gd
# Somebody is playing a lullaby on the piano when you come into the Music
# Room. Come closer and you see that nobody is there. One step more, and a
# whole fist comes down on the keys.
extends ScareZone

const LULLABY := preload("res://assets/audio/sfx/scares/piano_lullaby.ogg")
const SLAM := preload("res://assets/audio/sfx/scares/piano_slam.ogg")

@export var piano: Node3D
@export var stop_distance: float = 2.9    # metres

var listener: Node3D = null               # the player, while the music plays
var music: AudioStreamPlayer3D


func scare(player: Node) -> void:
	listener = player
	music = play_sound_at(LULLABY, piano.global_position + Vector3(0, 0.9, 0), 0.0, 30.0)


func _process(_delta: float) -> void:
	if listener == null:
		return
	if not WorldSound.still_playing(music, LULLABY):
		listener = null                    # it played to the end, and you stayed away
		return
	var away := listener.global_position - piano.global_position
	if Vector2(away.x, away.z).length() > stop_distance:
		return
	music.stop()
	var player := listener
	listener = null
	# A breath of silence first: that is what makes the bang work.
	await get_tree().create_timer(0.6).timeout
	play_sound_at(SLAM, piano.global_position + Vector3(0, 0.9, 0), 5.0, 40.0)
	player.shake(0.015, 0.4)
