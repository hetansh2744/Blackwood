# night_ambience.gd
# Background sound for an outdoor level: a low wind that never stops, plus
# now and then a single crow call or a creak from somewhere around you.
# Random, so the player can never quite relax.
extends Node

@export var wind_sound: AudioStream = preload("res://assets/audio/ambience/wind_loop.ogg")
@export var wind_volume_db: float = -14.0
@export var random_sounds: Array[AudioStream] = [
	preload("res://assets/audio/sfx/scares/crow_single.ogg"),
	preload("res://assets/audio/sfx/scares/creak.ogg"),
]
@export var min_gap: float = 18.0     # seconds between random sounds
@export var max_gap: float = 45.0

var wind: AudioStreamPlayer


func _ready() -> void:
	wind = AudioStreamPlayer.new()
	wind.stream = wind_sound
	wind.volume_db = wind_volume_db
	wind.bus = "SFX"
	add_child(wind)
	wind.finished.connect(wind.play)   # loop forever
	wind.play()
	random_sound_loop()


func random_sound_loop() -> void:
	while is_inside_tree():
		await get_tree().create_timer(randf_range(min_gap, max_gap)).timeout
		var player := get_tree().get_first_node_in_group("player") as Node3D
		if player == null or random_sounds.is_empty():
			continue
		# Somewhere 12-25 m away, in a random direction.
		var angle := randf_range(0, TAU)
		var where := player.global_position + Vector3(cos(angle), 0, sin(angle)) * randf_range(12, 25) + Vector3(0, 3, 0)
		var sound := AudioStreamPlayer3D.new()
		sound.stream = random_sounds.pick_random()
		sound.volume_db = -4.0
		sound.bus = "SFX"
		add_child(sound)
		sound.global_position = where
		sound.finished.connect(sound.queue_free)
		sound.play()
