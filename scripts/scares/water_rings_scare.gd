# water_rings_scare.gd
# Something you can't see walks towards you through the still water: ring after
# ring opens on the surface, each one closer. Then nothing.
extends ScareZone

const STEPS: Array[AudioStream] = [
	preload("res://assets/audio/sfx/footsteps/water_2.ogg"),
	preload("res://assets/audio/sfx/footsteps/water_4.ogg"),
	preload("res://assets/audio/sfx/footsteps/water_5.ogg")]

@export var water: Node3D
@export var from_z: float = -46.0
@export var to_z: float = -38.9
@export var steps: int = 8
@export var step_seconds: float = 0.95
## Left and right foot, metres from the middle.
@export var stride: float = 0.16


func scare(player: Node) -> void:
	await get_tree().create_timer(1.0, false).timeout
	for i in steps:
		if not is_inside_tree() or player.is_hidden:
			return
		var where := Vector3(water.global_position.x, water.global_position.y + 0.012, lerpf(from_z, to_z, i / float(steps - 1)))
		where.x += stride if i % 2 == 0 else -stride
		ring(where, 0.0)
		ring(where, 0.35)
		play_sound_at(STEPS[i % 3], where, lerpf(-10.0, -1.0, i / float(steps - 1)), 25.0)
		await get_tree().create_timer(step_seconds, false).timeout


# One ring: a flat hoop that grows and fades away.
func ring(where: Vector3, wait: float) -> void:
	var hoop := MeshInstance3D.new()
	var shape := TorusMesh.new()
	shape.inner_radius = 0.94
	shape.outer_radius = 1.0
	shape.rings = 40
	shape.ring_segments = 4
	hoop.mesh = shape
	var shine := StandardMaterial3D.new()
	shine.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shine.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shine.albedo_color = Color(0.5, 0.56, 0.6, 0.0)
	hoop.material_override = shine
	hoop.layers = 1 << 9          # not in the mirror (see water_mirror.gd)
	hoop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(hoop)
	hoop.global_position = where
	hoop.scale = Vector3(0.08, 0.05, 0.08)
	var grow := create_tween()
	grow.tween_interval(wait + 0.01)
	grow.tween_property(shine, "albedo_color:a", 0.34, 0.08)
	grow.parallel().tween_property(hoop, "scale", Vector3(1.0, 0.05, 1.0), 1.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	grow.parallel().tween_property(shine, "albedo_color:a", 0.0, 1.8).set_delay(0.1)
	grow.tween_callback(hoop.queue_free)
