# tension_music.gd
# The music follows the ghost's tension. Three loops play at the same time,
# all the time, and we only turn their volumes up and down ("layers"), so
# the music grows and shrinks smoothly and never cuts or restarts.
#   1) calm:    a quiet low drone, always there
#   2) tension: a nervous pulse that rises as she notices you
#   3) hunt:    pounding drums and shaking strings while she hunts you
# Drop this node into any level that has a ghost.
extends Node

const SILENT_DB := -60.0

@export var calm_track: AudioStream = preload("res://assets/audio/music/calm_drone.ogg")
@export var tension_track: AudioStream = preload("res://assets/audio/music/tension_pulse.ogg")
@export var hunt_track: AudioStream = preload("res://assets/audio/music/hunt_chase.ogg")

@export_group("Loudest volume of each layer")
@export var calm_db: float = -17.0
@export var tension_db: float = -12.0
@export var hunt_db: float = -7.0
## How much quieter the drums get while she's lost you and is searching.
@export var search_drop_db: float = 9.0

@export_group("Timing")
## The nervous pulse starts to creep in at this tension (0-100).
@export var tension_starts_at: float = 10.0
@export var hunt_fade_in: float = 0.5     # seconds: a hunt hits hard
@export var normal_fade: float = 5.0      # seconds: everything else is slow

var calm: AudioStreamPlayer
var tense: AudioStreamPlayer
var hunt: AudioStreamPlayer

# How loud each layer is right now: 0 = silent, 1 = its loudest volume.
var calm_level: float = 0.0
var tension_level: float = 0.0
var hunt_level: float = 0.0


func _ready() -> void:
	calm = make_layer(calm_track)
	tense = make_layer(tension_track)
	hunt = make_layer(hunt_track)


func make_layer(track: AudioStream) -> AudioStreamPlayer:
	track.loop = true
	var layer := AudioStreamPlayer.new()
	layer.stream = track
	layer.volume_db = SILENT_DB
	layer.bus = "Music"   # the Music slider in Settings controls this bus
	add_child(layer)
	layer.play()
	return layer


func _process(delta: float) -> void:
	# What should we hear right now? No ghost (Explore) = just the calm drone.
	var tension_target := 0.0
	var hunt_target := 0.0
	var ghost := get_tree().get_first_node_in_group("ghost")
	if ghost and not ghost.is_switched_off():
		if ghost.get_mood() == ghost.Mood.HUNTING:
			tension_target = 1.0
			hunt_target = 1.0
			if ghost.state == ghost.State.SEARCH:
				hunt_target = db_to_linear(-search_drop_db)
		else:
			# Turn tension (10 to 100) into a level (0 to 1).
			tension_target = clampf(inverse_lerp(tension_starts_at, 100.0, ghost.tension), 0.0, 1.0)

	# Slide each level toward its target instead of jumping there.
	var slow := delta / normal_fade
	var fast := delta / hunt_fade_in
	calm_level = move_toward(calm_level, 1.0, slow)
	tension_level = move_toward(tension_level, tension_target, fast if hunt_target > 0.0 else slow)
	hunt_level = move_toward(hunt_level, hunt_target, fast if hunt_target > hunt_level else slow)

	set_layer_volume(calm, calm_level, calm_db)
	set_layer_volume(tense, tension_level, tension_db)
	set_layer_volume(hunt, hunt_level, hunt_db)


# Volume is measured in decibels (dB), where -60 is as good as silent.
# linear_to_db() turns our simple 0-1 level into decibels.
func set_layer_volume(layer: AudioStreamPlayer, level: float, loudest_db: float) -> void:
	layer.volume_db = maxf(linear_to_db(level) + loudest_db, SILENT_DB)
