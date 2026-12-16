# pine_tree.gd
# Builds a tall, dark pine tree when the level starts: a tapering trunk
# with whorls (rings) of drooping branches. The branches are flat "cards"
# with a picture of a pine branch on them; their shader makes them sway.
#
# Like dead_tree.gd it's @tool, so you see it in the editor too. Change
# tree_seed to get a different-looking tree.
@tool
extends MeshInstance3D

@export var tree_seed: int = 1 :
	set(value):
		tree_seed = value
		_rebuild()
@export var height: float = 14.0 :
	set(value):
		height = value
		_rebuild()
@export var trunk_radius: float = 0.28 :
	set(value):
		trunk_radius = value
		_rebuild()
@export var bark_material: Material = preload("res://assets/materials/world/bark_wrapped.tres")
@export var needle_material: Material = preload("res://assets/materials/world/pine_needles.tres")

var rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	rng.seed = tree_seed
	var array_mesh := ArrayMesh.new()

	# 1. Trunk: an 8-sided tube that narrows to a point.
	var trunk := SurfaceTool.new()
	trunk.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 8
	var rings := 6
	for r in rings:
		var y1 := height * r / rings
		var y2 := height * (r + 1) / rings
		var r1 := trunk_radius * (1.0 - float(r) / rings)
		var r2 := trunk_radius * (1.0 - float(r + 1) / rings) + 0.01
		for s in sides:
			var a1 := TAU * s / sides
			var a2 := TAU * (s + 1) / sides
			var p1 := Vector3(cos(a1) * r1, y1, sin(a1) * r1)
			var p2 := Vector3(cos(a2) * r1, y1, sin(a2) * r1)
			var p3 := Vector3(cos(a2) * r2, y2, sin(a2) * r2)
			var p4 := Vector3(cos(a1) * r2, y2, sin(a1) * r2)
			var u1 := float(s) / sides
			var u2 := float(s + 1) / sides
			add_quad(trunk, p1, p2, p3, p4, Vector2(u1, y1 / 2.0), Vector2(u2, y1 / 2.0), Vector2(u2, y2 / 2.0), Vector2(u1, y2 / 2.0))
	trunk.generate_normals()
	trunk.commit(array_mesh)
	array_mesh.surface_set_material(0, bark_material)

	# 2. Branches: rings of cards from about a quarter of the way up to the top.
	# Lower branches are longer and droop more, like a real spruce or pine.
	var needles := SurfaceTool.new()
	needles.begin(Mesh.PRIMITIVE_TRIANGLES)
	var y := height * rng.randf_range(0.18, 0.3)
	while y < height - 0.3:
		var t := y / height                       # 0 at the ground, 1 at the top
		var length := lerpf(3.2, 0.5, t) * rng.randf_range(0.8, 1.15) * height / 14.0
		var count := rng.randi_range(5, 7)
		var turn := rng.randf_range(0.0, TAU)
		for i in count:
			var angle := turn + TAU * i / count + rng.randf_range(-0.25, 0.25)
			var droop := lerpf(0.55, 0.15, t) + rng.randf_range(-0.1, 0.1)
			add_branch(needles, y, angle, length, droop)
		y += lerpf(0.9, 0.45, t) * rng.randf_range(0.8, 1.2)
	# a little tuft at the very top
	for i in 3:
		add_branch(needles, height - 0.4, TAU * i / 3.0, 0.5, -0.9)
	needles.generate_normals()
	needles.commit(array_mesh)
	array_mesh.surface_set_material(1, needle_material)
	mesh = array_mesh


# One branch = two crossed cards going out from the trunk.
func add_branch(st: SurfaceTool, y: float, angle: float, length: float, droop: float) -> void:
	var out := Vector3(cos(angle), -droop, sin(angle)).normalized()
	var start := Vector3(0, y, 0)
	var end := start + out * length
	var side := out.cross(Vector3.UP).normalized()
	var up := side.cross(out).normalized()
	var w := length * 0.45
	# card 1: lying flat (seen from below or above)
	add_quad(st, start - side * w * 0.3, end - side * w, end + side * w, start + side * w * 0.3,
		Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0))
	# card 2: standing up (seen from the side)
	add_quad(st, start - up * w * 0.25, end - up * w * 0.6, end + up * w * 0.6, start + up * w * 0.25,
		Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0))


func add_quad(st: SurfaceTool, p1: Vector3, p2: Vector3, p3: Vector3, p4: Vector3, t1: Vector2, t2: Vector2, t3: Vector2, t4: Vector2) -> void:
	st.set_uv(t1); st.add_vertex(p1)
	st.set_uv(t2); st.add_vertex(p2)
	st.set_uv(t3); st.add_vertex(p3)
	st.set_uv(t1); st.add_vertex(p1)
	st.set_uv(t3); st.add_vertex(p3)
	st.set_uv(t4); st.add_vertex(p4)
