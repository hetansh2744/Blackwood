# railing.gd
# A wooden porch/balcony railing: a row of thin balusters between a top rail
# and a bottom rail. It runs along this node's local X axis from its origin.
# Like iron_fence.gd, the balusters are one MultiMesh (one draw call).
extends StaticBody3D

@export var length: float = 6.0
@export var height: float = 0.95
@export var spacing: float = 0.16
@export var wood_material: Material = preload("res://assets/materials/world/painted_wood.tres")


func _ready() -> void:
	var count := int(length / spacing) + 1
	var baluster := BoxMesh.new()
	baluster.size = Vector3(0.05, height - 0.12, 0.05)
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = baluster
	multimesh.instance_count = count
	for i in count:
		multimesh.set_instance_transform(i, Transform3D(Basis(), Vector3(i * spacing, height / 2.0, 0)))
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	instance.material_override = wood_material
	add_child(instance)

	for rail_y in [0.04, height]:
		var rail := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(length + 0.1, 0.08, 0.12)
		rail.mesh = box
		rail.material_override = wood_material
		rail.position = Vector3(length / 2.0, rail_y, 0)
		add_child(rail)

	var shape := CollisionShape3D.new()
	var wall := BoxShape3D.new()
	wall.size = Vector3(length, height, 0.15)
	shape.shape = wall
	shape.position = Vector3(length / 2.0, height / 2.0, 0)
	add_child(shape)
