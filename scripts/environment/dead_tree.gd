# dead_tree.gd
# A bare, twisted dead tree, grown by code when the level loads.
# Every tree with a different "tree_seed" grows a different shape, so one scene
# can fill the whole estate with trees that don't look copy-pasted.
#
# New concept: SurfaceTool lets a script build a 3D mesh (triangles) piece by
# piece. Here each branch is a tapered tube; branches split into smaller
# branches, a few times over.
#
# Change height / tree_seed in the Inspector to get a different tree.
extends StaticBody3D

@export var tree_seed: int = 1
@export var height: float = 9.0          # trunk height in metres
@export var trunk_radius: float = 0.35
@export var branch_levels: int = 4       # how many times branches split
@export var bark_material: Material = preload("res://assets/materials/world/bark.tres")

const SIDES := 7                         # corners around each tube

var rng := RandomNumberGenerator.new()
var tool := SurfaceTool.new()


func _ready() -> void:
	rng.seed = tree_seed
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# The trunk leans a little; then it grows branches.
	var lean := Vector3(rng.randf_range(-0.15, 0.15), 1.0, rng.randf_range(-0.15, 0.15)).normalized()
	grow(Vector3.ZERO, lean, height * 0.55, trunk_radius, branch_levels)
	tool.generate_normals()
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = tool.commit()
	mesh_instance.material_override = bark_material
	add_child(mesh_instance)
	# Only the trunk is solid, so the player bumps into it.
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = trunk_radius
	cylinder.height = height * 0.5
	shape.shape = cylinder
	shape.position.y = cylinder.height / 2.0
	add_child(shape)


# Grow one branch from "start" in "direction", then split it.
func grow(start: Vector3, direction: Vector3, length: float, radius: float, levels_left: int) -> void:
	# A branch is made of a few bent segments, so it isn't perfectly straight.
	var segments := 3
	var point := start
	var r := radius
	for i in segments:
		var bend := Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.1, 0.2), rng.randf_range(-0.3, 0.3))
		direction = (direction + bend * 0.5).normalized()
		var next := point + direction * (length / segments)
		var next_r := r * 0.8
		add_tube(point, next, r, next_r)
		point = next
		r = next_r
	if levels_left <= 0:
		return
	# Split into 2-3 smaller branches pointing outwards and up.
	var count := rng.randi_range(2, 3)
	for i in count:
		var out := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.2, 0.9), rng.randf_range(-1, 1))
		var new_dir := (direction * 0.6 + out.normalized() * 0.7).normalized()
		grow(point, new_dir, length * rng.randf_range(0.55, 0.75), r * 0.75, levels_left - 1)


# Add a tapered tube between two points (radius r1 at a, r2 at b).
func add_tube(a: Vector3, b: Vector3, r1: float, r2: float) -> void:
	var axis := (b - a).normalized()
	# Two directions at right angles to the axis, to place the ring corners.
	var side := axis.cross(Vector3.FORWARD if absf(axis.y) > 0.9 else Vector3.UP).normalized()
	var up := axis.cross(side).normalized()
	for i in SIDES:
		var t1 := TAU * i / SIDES
		var t2 := TAU * (i + 1) / SIDES
		var o1 := side * cos(t1) + up * sin(t1)
		var o2 := side * cos(t2) + up * sin(t2)
		var a1 := a + o1 * r1
		var a2 := a + o2 * r1
		var b1 := b + o1 * r2
		var b2 := b + o2 * r2
		tool.add_vertex(a1); tool.add_vertex(b1); tool.add_vertex(b2)
		tool.add_vertex(a1); tool.add_vertex(b2); tool.add_vertex(a2)
