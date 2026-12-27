# bat_swarm_scare.gd
# A swarm of bats bursts out of a dark place and flies straight at your face.
# One of them stops right in front of your eyes, screeching, and then they
# all rush past you and are gone.
#
# Put a Marker3D called "Roost" (child of this zone) where they come from.
#
# How they fly: each bat follows a curve from the roost to a point near your
# head, worked out again every frame, so turning or stepping aside doesn't
# save you. Then it keeps going, past you and up into the dark.
extends ScareZone

const BAT := preload("res://scenes/scares/bat.tscn")

@export var bat_count: int = 14
@export var reach_time: float = 0.85     # seconds from the roost to your face
@export var face_time: float = 0.55      # how long the first one hangs in your face
@export var screech_sound: AudioStream = preload("res://assets/audio/sfx/scares/bat_screech.ogg")
@export var wings_sound: AudioStream = preload("res://assets/audio/sfx/scares/wings_flap.ogg")

@onready var roost: Marker3D = $Roost

var camera: Camera3D
var bats: Array[Dictionary] = []
var face_light: OmniLight3D            # so you SEE the one in your face


func scare(player: Node) -> void:
	camera = player.camera
	play_sound_at(wings_sound, roost.global_position, 6.0)
	play_sound_at(screech_sound, roost.global_position, 5.0)
	player.shake(0.02, 1.2)
	for i in bat_count:
		var bat: Node3D = BAT.instantiate()
		get_parent().add_child(bat)
		bat.global_position = roost.global_position
		bat.scale = Vector3.ONE * randf_range(0.8, 1.25)
		var side := Vector3(randf_range(-1, 1), randf_range(-0.7, 0.9), 0)
		bats.append({
			"node": bat,
			"leader": i == 0,
			# Where it passes your head, seen from your eyes: x = right, y = up.
			"pass": Vector3(0, -0.04, -0.42) if i == 0 else side.normalized() * randf_range(0.35, 1.0) + Vector3(0, 0, -0.3),
			"bend": Vector3(randf_range(-1.6, 1.6), randf_range(-0.2, 1.4), randf_range(-1.6, 1.6)),   # how its path curves
			"time": 0.0 if i == 0 else -randf_range(0.0, 0.7),      # below zero = still waiting
			"away": Vector3(randf_range(-2.5, 2.5), randf_range(0.8, 2.6), 9.0),   # behind you and up
		})
		bat.visible = i == 0
		if i > 0:
			# Shadows of a whole swarm cost a lot, and nobody would notice them.
			for part in bat.find_children("*", "MeshInstance3D", true, false):
				part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	face_light = OmniLight3D.new()
	face_light.light_color = Color(1.0, 0.85, 0.75)
	face_light.light_energy = 0.0
	face_light.omni_range = 1.6
	camera.add_child(face_light)           # it moves with your eyes
	face_light.position = Vector3(0.12, 0.22, 0.05)


func _process(delta: float) -> void:
	for bat in bats.duplicate():
		fly(bat, delta)


func fly(bat: Dictionary, delta: float) -> void:
	bat.time += delta
	if bat.time < 0.0:
		return
	var node: Node3D = bat.node
	node.visible = true
	var hang: float = face_time if bat.leader else 0.0
	var before := node.global_position
	var near_face: Vector3 = camera.global_transform * bat["pass"]
	if bat.time < reach_time:
		# On its way: a curve through a point beside the straight line.
		var t: float = bat.time / reach_time
		t = t * t * (1.6 - 0.6 * t)      # slow at first, then very fast
		var middle: Vector3 = (roost.global_position + near_face) / 2.0 + bat.bend
		var a: Vector3 = roost.global_position.lerp(middle, t)
		node.global_position = a.lerp(middle.lerp(near_face, t), t)
	elif bat.time < reach_time + hang:
		# In your face, fluttering.
		face_light.light_energy = 0.45
		node.global_position = near_face + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.02
		node.look_at(camera.global_position)
		return
	else:
		# Past you and away. (basis: "behind you" follows the way you're facing.)
		if not bat.has("left_from"):
			bat.left_from = near_face
			if bat.leader:
				face_light.queue_free()
			bat.goes_to = near_face + camera.global_transform.basis * bat.away
		var t: float = (bat.time - reach_time - hang) / 1.1
		node.global_position = bat.left_from.lerp(bat.goes_to, t)
		if t >= 1.0:
			node.queue_free()
			bats.erase(bat)
			return
	var step := node.global_position - before
	if step.length() > 0.001 and absf(step.normalized().y) < 0.99:
		node.look_at(node.global_position + step)
