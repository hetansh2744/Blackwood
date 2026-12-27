# ghost_sounds.gd
# The ghost's SOUNDS (Milestone 4, step 6). A child of GhostAI.
#   - FOOTSTEPS: slow dragging steps while she walks, fast ones when she
#     runs. They come from where she is (3D sound), so you can tell which
#     direction she's in, and the faster she moves the quicker they come.
#     Two sounds together: a dull thud of her foot on whatever she's walking
#     on, and her dress dragging after it. With a wall or a closed door
#     between you they sound muffled; if they get CLEAR, she's in your room.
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
const Footsteps := preload("res://scripts/player/footsteps.gd")
const CREAKS := [
	preload("res://assets/audio/ambience/house/house_creak_1.ogg"),
	preload("res://assets/audio/ambience/house/house_creak_2.ogg"),
	preload("res://assets/audio/ambience/house/house_creak_3.ogg"),
]
const HUMMING := preload("res://assets/audio/sfx/ghost/humming.ogg")
const HUNT_STING := preload("res://assets/audio/sfx/ghost/hunt_sting.ogg")

## How "off-key" her humming is (1.0 = normal, lower = deeper and wrong).
@export var hum_pitch: float = 0.92
@export var hum_volume_db: float = -2.0
## How loud her footsteps are, and how far away (metres) you can hear them.
@export var steps_volume_db: float = 3.0
@export var steps_distance: float = 32.0

var ghost: GhostAI
var steps: AudioStreamPlayer3D     # the dragging
var thud: AudioStreamPlayer3D      # the foot coming down
var creak: AudioStreamPlayer3D     # an old floorboard now and then
var hum: AudioStreamPlayer3D
var sting: AudioStreamPlayer
var step_timer: float = 0.0


func _ready() -> void:
	ghost = get_parent() as GhostAI
	steps = make_step_player()
	thud = make_step_player()
	creak = make_step_player()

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


func make_step_player() -> AudioStreamPlayer3D:
	var new_player := AudioStreamPlayer3D.new()
	new_player.unit_size = 5.0                  # how far before it starts getting quieter
	new_player.max_distance = steps_distance    # silent beyond this
	new_player.max_db = 6.0
	new_player.bus = "World"
	add_child(new_player)
	return new_player


# _physics_process, because finding the floor and walls asks the physics engine.
func _physics_process(delta: float) -> void:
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
		play_step(speed > 2.5)


func play_step(running: bool) -> void:
	var volume := steps_volume_db + (4.0 if running else 0.0)   # running is heavier and louder
	# Something solid between you and her? Quieter, and only the low part gets through.
	var muffled := is_muffled()
	if muffled:
		volume -= 4.0
	for speaker in [steps, thud, creak]:
		speaker.attenuation_filter_cutoff_hz = 900.0 if muffled else 8000.0
	steps.stream = DRAGS.pick_random()
	steps.pitch_scale = randf_range(0.9, 1.05)
	steps.volume_db = volume - 2.0
	steps.play()
	var surface := Footsteps.surface_under(ghost)
	thud.stream = load(Footsteps.FOLDER + Footsteps.SOUNDS[surface].pick_random() + ".ogg")
	thud.pitch_scale = randf_range(0.66, 0.76)       # lower = heavier than your own feet
	thud.volume_db = volume
	thud.play()
	if surface == "wood" and not creak.playing and randf() < 0.14:
		creak.stream = CREAKS.pick_random()
		creak.volume_db = volume - 6.0
		creak.play()


func is_muffled() -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return false
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, ghost.global_position + Vector3(0, 1.3, 0), 1)
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		query.exclude = [player.get_rid()]
	return not ghost.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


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
