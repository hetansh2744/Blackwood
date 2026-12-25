# lady_painting_scare.gd
# A portrait of a lady hangs on the wall. Walk close and look at her, and her
# eyes go black, her mouth drops open, and her head shoots out of the frame at
# you. Then she sinks slowly back, but her eyes never come back.
#
# The pushing-out itself happens in the painting's shader
# (lady_painting.gdshader); this script only turns its two knobs:
#   push   - where her head goes (0 = a normal flat painting)
#   horror - 0 = the calm picture, 1 = the hollow-eyed one
#
# In the level, turn play_once OFF on this zone: walking in only makes her
# "ready". She waits until you really look, so nobody misses it.
extends ScareZone

@export var painting: MeshInstance3D
@export var face_light: Light3D          # a pale light on her face, only during the scare
@export var trigger_distance: float = 2.6
@export var longest_reach: float = 1.5  # metres out of the frame, at most
@export var shriek_sound: AudioStream = preload("res://assets/audio/sfx/scares/lady_shriek.ogg")
@export var whisper_sound: AudioStream = preload("res://assets/audio/sfx/scares/whispers.ogg")

## Where her face is, measured from the middle of the painting (metres).
const FACE := Vector3(-0.02, 0.11, 0.0)

var player_near: Node3D = null
var material: ShaderMaterial
var light_energy: float


func _ready() -> void:
	material = painting.material_override
	set_push(Vector3.ZERO)
	set_horror(0.0)
	light_energy = face_light.light_energy
	face_light.visible = false
	body_exited.connect(_on_body_exited)
	super()          # super() runs the _ready() of ScareZone as well
	if GameState.is_done(save_id()):
		monitoring = false
		set_horror(1.0)      # she already did it: her eyes stay black


func scare(player: Node) -> void:
	player_near = player


func _on_body_exited(body: Node) -> void:
	if body == player_near:
		player_near = null


func _process(_delta: float) -> void:
	if player_near == null or player_near.is_hidden:
		return
	var camera: Camera3D = player_near.camera
	var to_face := painting.to_global(FACE) - camera.global_position
	var looking := -camera.global_transform.basis.z
	# Close enough, and looking at her (0.8 = within about 37 degrees)?
	if to_face.length() < trigger_distance and looking.dot(to_face.normalized()) > 0.8:
		come_out(player_near)
		player_near = null


func come_out(player: Node3D) -> void:
	GameState.mark_done(save_id())
	set_deferred("monitoring", false)
	play_sound_at(whisper_sound, painting.global_position, 0.0, 15.0)
	# 1. Half a second where something is wrong with her eyes...
	var change := create_tween()
	change.tween_method(set_horror, 0.0, 0.55, 0.55)
	await change.finished
	# 2. ...then she comes straight for your face, and stops just short of it.
	var aim: Vector3 = painting.to_local(player.camera.global_position) - FACE
	aim = aim.normalized() * clampf(aim.length() - 0.5, 0.15, longest_reach)
	aim.z = maxf(aim.z, 0.15)
	play_sound_at(shriek_sound, painting.global_position, 6.0, 40.0)
	player.shake(0.03, 0.6)
	# The light starts just above your own eyes, so her face is lit from the front.
	face_light.global_position = player.camera.global_position + Vector3(0, 0.3, 0)
	face_light.visible = true
	face_light.light_energy = light_energy
	var lunge := create_tween().set_parallel()
	lunge.tween_method(set_push, Vector3.ZERO, aim, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	lunge.tween_method(set_horror, 0.55, 1.0, 0.1)
	await lunge.finished
	# 3. She hangs there, shaking.
	for i in 14:
		set_push(aim + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.018)
		await get_tree().create_timer(0.045).timeout
	# 4. And sinks back into the canvas.
	var back := create_tween().set_parallel()
	back.tween_method(set_push, aim, Vector3.ZERO, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	back.tween_property(face_light, "light_energy", 0.0, 0.9)
	await back.finished
	face_light.visible = false


func set_push(value: Vector3) -> void:
	material.set_shader_parameter("push", value)


func set_horror(value: float) -> void:
	material.set_shader_parameter("horror", value)
