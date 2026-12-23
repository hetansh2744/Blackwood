# whispers.gd
# Whispers you can place by ear. They come from two sources:
#   - HER: while she wanders near you, whispers come from exactly where she
#     is, more often the closer she gets. Use them to work out where she is.
#   - YOUR MIND: when your sanity is low, whispers come from empty spots
#     around you. They're fake, so the lower your sanity, the less you can
#     trust your ears.
# She falls silent during a hunt (the music and her steps take over then).
# This node lives on the Player, so it works in every chapter.
extends Node

const SOUNDS: Array[AudioStream] = [
	preload("res://assets/audio/sfx/whispers/whisper_1.ogg"),
	preload("res://assets/audio/sfx/whispers/whisper_2.ogg"),
	preload("res://assets/audio/sfx/whispers/whisper_3.ogg"),
	preload("res://assets/audio/sfx/whispers/whisper_4.ogg"),
	preload("res://assets/audio/sfx/whispers/whisper_5.ogg"),
	preload("res://assets/audio/sfx/whispers/whisper_6.ogg"),
]

@export_group("From her")
@export var hear_range: float = 18.0       # metres
@export var ghost_volume_db: float = -4.0
@export var longest_gap: float = 14.0      # seconds between whispers at the edge of her range
@export var shortest_gap: float = 5.0      # ...and when she's right next to you

@export_group("From your mind")
@export var sanity_limit: float = 50.0     # fake whispers start below this
@export var mind_volume_db: float = -10.0
@export var mind_longest_gap: float = 18.0
@export var mind_shortest_gap: float = 5.0

var player: CharacterBody3D
var her_speaker: AudioStreamPlayer3D
var mind_speaker: AudioStreamPlayer3D
var her_wait: float = 4.0
var mind_wait: float = 4.0


func _ready() -> void:
	player = get_parent()
	her_speaker = make_speaker(5.0, "World")
	mind_speaker = make_speaker(3.0, "SFX")   # in your head: no echo, never muffled


# unit_size = how far the sound carries before it gets quieter.
func make_speaker(carry: float, bus_name: String) -> AudioStreamPlayer3D:
	var speaker := AudioStreamPlayer3D.new()
	speaker.unit_size = carry
	speaker.max_distance = 30.0
	speaker.bus = bus_name
	add_child(speaker)
	return speaker


func _process(delta: float) -> void:
	update_her_whispers(delta)
	update_mind_whispers(delta)


func update_her_whispers(delta: float) -> void:
	var ghost := get_tree().get_first_node_in_group("ghost") as GhostAI
	if ghost == null or ghost.is_switched_off() or not ghost.body.visible \
			or ghost.get_mood() == GhostAI.Mood.HUNTING:
		her_speaker.stop()
		return
	her_speaker.global_position = ghost.global_position + Vector3.UP * 1.6   # her mouth
	# The "behind you" scare has its own whisper.
	var distance := player.global_position.distance_to(ghost.global_position)
	if distance > hear_range or ghost.state == GhostAI.State.LURK:
		return
	her_wait -= delta
	if her_wait <= 0.0:
		her_wait = lerpf(shortest_gap, longest_gap, distance / hear_range) + randf_range(0.0, 3.0)
		play_whisper(her_speaker, ghost_volume_db)


func update_mind_whispers(delta: float) -> void:
	var sanity: float = player.get_node("Sanity").sanity
	if sanity >= sanity_limit:
		return
	mind_wait -= delta
	if mind_wait <= 0.0:
		# madness: 0 at the limit, 1 when your sanity is gone.
		var madness := 1.0 - sanity / sanity_limit
		mind_wait = lerpf(mind_longest_gap, mind_shortest_gap, madness) + randf_range(0.0, 3.0)
		var angle := randf() * TAU
		var offset := Vector3(cos(angle), 0.0, sin(angle)) * randf_range(1.5, 4.0)
		mind_speaker.global_position = player.global_position + offset + Vector3.UP * 1.5
		play_whisper(mind_speaker, mind_volume_db + 6.0 * madness)


func play_whisper(speaker: AudioStreamPlayer3D, volume_db: float) -> void:
	if speaker.playing:
		return
	speaker.stream = SOUNDS.pick_random()
	speaker.volume_db = volume_db
	speaker.pitch_scale = randf_range(0.9, 1.05)
	speaker.play()
