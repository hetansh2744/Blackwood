# night_ambience.gd
# Background sound for an outdoor level: a low wind that never stops, plus
# now and then a single crow call or a creak from somewhere around you.
# Every so often a gust of wind passes and sets off the things it would move
# (every place_sound.gd with "with_gusts" on: pines, glass, loose boards).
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

@export_group("Wind gusts")
@export var gust_sound: AudioStream = preload("res://assets/audio/ambience/places/wind_gust.ogg")
@export var gust_volume_db: float = -10.0
@export var min_gust_gap: float = 25.0   # seconds between gusts
@export var max_gust_gap: float = 60.0

var wind: AudioStreamPlayer
var gust: AudioStreamPlayer


func _ready() -> void:
	wind = AudioStreamPlayer.new()
	wind.stream = wind_sound
	wind.volume_db = wind_volume_db
	wind.bus = "World"
	add_child(wind)
	wind.finished.connect(wind.play)   # loop forever
	wind.play()
	gust = AudioStreamPlayer.new()
	gust.stream = gust_sound
	gust.volume_db = gust_volume_db
	gust.bus = "World"
	add_child(gust)
	random_sound_loop()
	gust_loop()


func gust_loop() -> void:
	while is_inside_tree():
		# "false" = this timer stops while the game is paused.
		await get_tree().create_timer(randf_range(min_gust_gap, max_gust_gap), false).timeout
		blow_gust()


func blow_gust() -> void:
	gust.pitch_scale = randf_range(0.85, 1.1)
	gust.play()
	get_tree().call_group("wind_sounds", "on_gust")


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
		sound.bus = "World"
		add_child(sound)
		sound.global_position = where
		sound.finished.connect(sound.queue_free)
		sound.play()
