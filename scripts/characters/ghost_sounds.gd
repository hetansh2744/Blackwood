# ghost_sounds.gd
# The ghost's SOUNDS (Milestone 4, step 6). A child of GhostAI.
#   - FOOTSTEPS: slow dragging steps while she walks, fast ones when she
#     runs. They come from where she is (3D sound), so you can tell which
#     direction she's in, and the faster she moves the quicker they come.
#   - HUMMING: an off-key woman's hum while she wanders or stalks. It's 3D
#     too, so it gets louder as she gets closer. It cuts out when she hunts.
#   - HUNT STING: a loud musical hit "in your head" when a hunt starts.
#
# New concept: AudioStreamPlayer3D plays a sound from a point in the world;
# Godot makes it quieter with distance and pans it left/right for you.
extends Node3D

const DRAGS := [
	preload("res://assets/audio/sfx/ghost/drag_1.ogg"),
	preload("res://assets/audio/sfx/ghost/drag_2.ogg"),
	preload("res://assets/audio/sfx/ghost/drag_3.ogg"),
	preload("res://assets/audio/sfx/ghost/drag_4.ogg"),
	preload("res://assets/audio/sfx/ghost/drag_5.ogg"),
	preload("res://assets/audio/sfx/ghost/drag_6.ogg"),
]
const HUMMING := preload("res://assets/audio/sfx/ghost/humming.ogg")
const HUNT_STING := preload("res://assets/audio/sfx/ghost/hunt_sting.ogg")

## How "off-key" her humming is (1.0 = normal, lower = deeper and wrong).
@export var hum_pitch: float = 0.92
@export var hum_volume_db: float = -2.0

var ghost: GhostAI
var steps: AudioStreamPlayer3D
var hum: AudioStreamPlayer3D
var sting: AudioStreamPlayer
var step_timer: float = 0.0


func _ready() -> void:
	ghost = get_parent() as GhostAI
	steps = AudioStreamPlayer3D.new()
	steps.unit_size = 3.0         # how far before it starts getting quieter
	steps.max_distance = 30.0     # silent beyond this
	steps.bus = "World"
	add_child(steps)

	hum = AudioStreamPlayer3D.new()
	var looping := HUMMING.duplicate() as AudioStreamOggVorbis
	looping.loop = true
	hum.stream = looping
	hum.pitch_scale = hum_pitch
	hum.volume_db = hum_volume_db
	hum.unit_size = 4.0
	hum.max_distance = 35.0
	hum.position.y = 1.6          # from her mouth, roughly
	hum.bus = "World"
	add_child(hum)
	hum.play(randf() * 30.0)      # start somewhere random in the tune

	sting = AudioStreamPlayer.new()
	sting.stream = HUNT_STING
	sting.bus = "SFX"
	add_child(sting)
	ghost.hunt_started.connect(_on_hunt_started)


func _process(delta: float) -> void:
	update_footsteps(delta)
	update_humming(delta)


func update_footsteps(delta: float) -> void:
	var speed := Vector2(ghost.velocity.x, ghost.velocity.z).length()
	if speed < 0.3 or not ghost.body.visible:
		step_timer = 0.0
		return
	step_timer -= delta
	if step_timer <= 0.0:
		# About 0.7 s between steps at her slow walk, 0.22 s when running.
		step_timer = 0.8 / speed
		steps.stream = DRAGS.pick_random()
		steps.pitch_scale = randf_range(0.9, 1.05)
		# Running steps are heavier and louder.
		steps.volume_db = 4.0 if speed > 2.5 else 0.0
		steps.play()


func update_humming(delta: float) -> void:
	var hunting := ghost.get_mood() == GhostAI.Mood.HUNTING
	var target_db := hum_volume_db
	if hunting or not ghost.body.visible:
		target_db = -60.0                       # the humming stops dead
	elif ghost.get_mood() == GhostAI.Mood.STALKING:
		target_db = hum_volume_db + 4.0         # louder when she's stalking you
	# Fade quickly to silence, slowly back in.
	var speed := 40.0 if target_db < hum.volume_db else 6.0
	hum.volume_db = move_toward(hum.volume_db, target_db, speed * delta)


func _on_hunt_started() -> void:
	sting.play()
