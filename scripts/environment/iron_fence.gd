# iron_fence.gd
# A straight run of old wrought-iron fence: thin bars with spear tips and two
# rails, built by code so one node can be any length.
# The fence runs along this node's local X axis, starting at its origin.
#
# New concept: a MultiMesh draws hundreds of copies of the same mesh (one bar)
# in a single draw call, which is much faster than hundreds of separate nodes.
extends StaticBody3D

@export var length: float = 10.0        # metres
@export var height: float = 2.4
@export var bar_spacing: float = 0.14
@export var iron_material: Material = preload("res://assets/materials/world/rusty_iron.tres")


func _ready() -> void:
	# The ghost can see between the bars (see ghost_senses.gd).
	add_to_group("see_through")
	var count := int(length / bar_spacing) + 1

	# One bar, and one spear tip on top of it.
	var bar := CylinderMesh.new()
	bar.top_radius = 0.012
	bar.bottom_radius = 0.012
	bar.height = height
	bar.radial_segments = 6
	bar.rings = 0            # no extra rings along the bar: far fewer triangles
	bar.cap_top = false      # nobody sees the ends of a thin bar
	bar.cap_bottom = false
	var tip := CylinderMesh.new()
	tip.top_radius = 0.0
	tip.bottom_radius = 0.03
	tip.height = 0.14
	tip.radial_segments = 4
	tip.rings = 0
	tip.cap_bottom = false
	add_copies(bar, count, height / 2.0)
	add_copies(tip, count, height + 0.07)

	# Two flat rails holding the bars together.
	for rail_y in [0.25, height - 0.2]:
		var rail := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(length, 0.05, 0.03)
		rail.mesh = box
		rail.material_override = iron_material
		rail.position = Vector3(length / 2.0, rail_y, 0)
		add_child(rail)

	# One invisible wall so the player can't squeeze through.
	var shape := CollisionShape3D.new()
	var wall := BoxShape3D.new()
	wall.size = Vector3(length, height, 0.15)
	shape.shape = wall
	shape.position = Vector3(length / 2.0, height / 2.0, 0)
	add_child(shape)


# Place "count" copies of a mesh along the fence at height y.
func add_copies(mesh: Mesh, count: int, y: float) -> void:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = count
	for i in count:
		multimesh.set_instance_transform(i, Transform3D(Basis(), Vector3(i * bar_spacing, y, 0)))
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	instance.material_override = iron_material
	# Bars this thin hardly show a shadow, but drawing them into every
	# shadow map costs a lot (thousands of bars), so they don't cast one.
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)
