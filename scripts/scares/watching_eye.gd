# watching_eye.gd
# One eye in the dark, behind a gap. It opens, follows you wherever you go,
# blinks, and shuts. Built in code: a white ball painted by a small shader,
# two half balls as eyelids, and a bit of grey skin around it.
#
# The node sits in the middle of the eye; it looks along +Z.
extends Node3D

const RADIUS := 0.042
const EYE_SHADER := preload("res://assets/shaders/watching_eye.gdshader")
const SKIN_SHADER := preload("res://assets/shaders/eye_skin.gdshader")

var ball: MeshInstance3D
var upper_lid: MeshInstance3D
var lower_lid: MeshInstance3D
var is_open := false


func _ready() -> void:
	visible = false
	var skin := ShaderMaterial.new()              # the cheek and the brow
	skin.shader = SKIN_SHADER
	skin.set_shader_parameter("offset", Vector3(0.03, 0, -0.112))
	var lid_skin := ShaderMaterial.new()
	lid_skin.shader = SKIN_SHADER
	lid_skin.set_shader_parameter("lid", 1.0)
	# Pure black behind it, so you can't see into the furniture.
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = Color.BLACK
	DiaryBook.box(self, Vector3(0.5, 1.9, 0.004), Vector3(0, 0, -0.15), black)
	var face := SphereMesh.new()
	face.radius = 0.13
	face.height = 0.38
	DiaryBook.add(self, face, Vector3(0.03, 0, -0.112), skin)
	var white := SphereMesh.new()
	white.radius = RADIUS
	white.height = RADIUS * 2.0
	var painted := ShaderMaterial.new()
	painted.shader = EYE_SHADER
	ball = DiaryBook.add(self, white, Vector3.ZERO, painted)
	var half := SphereMesh.new()                  # an eyelid is half a ball
	half.is_hemisphere = true
	half.radius = RADIUS * 1.1
	half.height = RADIUS * 1.1
	upper_lid = DiaryBook.add(self, half, Vector3.ZERO, lid_skin)
	lower_lid = DiaryBook.add(self, half, Vector3.ZERO, lid_skin)
	set_lids(0.0)


# 0 = shut (the two halves meet in the middle), 1 = wide open.
func set_lids(amount: float) -> void:
	upper_lid.rotation.x = -deg_to_rad(44.0) * amount
	lower_lid.rotation.x = PI + deg_to_rad(34.0) * amount


func open(seconds: float = 0.5) -> void:
	visible = true
	is_open = true
	await move_lids(0.0, 0.75, seconds)


func blink() -> void:
	await move_lids(0.75, 0.0, 0.07)
	await move_lids(0.0, 0.75, 0.12)


## It has seen you: wide open for a moment, then gone.
func shut() -> void:
	await move_lids(0.75, 1.0, 0.06)
	await get_tree().create_timer(0.45, false).timeout
	await move_lids(1.0, 0.0, 0.07)
	is_open = false
	visible = false


func move_lids(from: float, to: float, seconds: float) -> void:
	var tween := create_tween()
	tween.tween_method(set_lids, from, to, seconds)
	await tween.finished


func _process(delta: float) -> void:
	if not is_open:
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	# Which way is the player, seen from the eye? An eye can't turn all the way.
	var to_you := to_local(camera.global_position)
	var side := clampf(atan2(to_you.x, to_you.z), -0.7, 0.7)
	var up := clampf(atan2(to_you.y, Vector2(to_you.x, to_you.z).length()), -0.45, 0.45)
	# Fast, but not perfectly smooth, like a real eye.
	ball.rotation.y = lerp_angle(ball.rotation.y, side, 1.0 - exp(-14.0 * delta))
	ball.rotation.x = lerp_angle(ball.rotation.x, -up, 1.0 - exp(-14.0 * delta))
