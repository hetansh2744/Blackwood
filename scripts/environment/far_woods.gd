# far_woods.gd
# The black pine forest all around the grounds, seen from the attic roof.
# A MultiMesh draws one tree many times in a single go, so a whole forest
# costs about as much as one object.
extends MultiMeshInstance3D

const PINE := preload("res://scripts/environment/pine_tree.gd")

@export var trees: int = 130


func _ready() -> void:
	# Let pine_tree.gd build one tree, and borrow its shape.
	var pine := MeshInstance3D.new()
	pine.set_script(PINE)
	pine.height = 15.0
	add_child(pine)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = pine.mesh
	multimesh.instance_count = trees
	pine.queue_free()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in trees:
		# In a ring outside the fence (the yard is 80 x 110 m).
		var angle := TAU * i / trees + rng.randf_range(-0.03, 0.03)
		var away := rng.randf_range(1.15, 1.75)
		var spot := Vector3(sin(angle) * 44.0 * away, 0, cos(angle) * 62.0 * away)
		var size := rng.randf_range(0.75, 1.35)
		var turned := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(size, size * rng.randf_range(0.9, 1.2), size))
		multimesh.set_instance_transform(i, Transform3D(turned, spot))
