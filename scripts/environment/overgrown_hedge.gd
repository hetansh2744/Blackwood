# overgrown_hedge.gd
# Builds a thick, overgrown hedge out of many leafy branch "cards" packed
# into a rounded box. Thick enough to hide in, and it rustles a little in
# the wind (same sway shader as the pines, with a dry-leaf picture).
# @tool: you can see it in the editor and change its size there.
@tool
extends MeshInstance3D

@export var size: Vector3 = Vector3(5.0, 1.9, 1.5) :   # length, height, depth (metres)
	set(value):
		size = value
		_rebuild()
@export var card_count: int = 260 :
	set(value):
		card_count = value
		_rebuild()
@export var hedge_seed: int = 3 :
	set(value):
		hedge_seed = value
		_rebuild()
@export var leaf_material: Material = preload("res://assets/materials/world/hedge_leaves.tres")


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hedge_seed
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var placed := 0
	while placed < card_count:
		# Pick a random point inside a rounded (ellipsoid) shape, flat at the bottom.
		var p := Vector3(rng.randf_range(-1, 1), rng.randf_range(0, 1), rng.randf_range(-1, 1))
		var rounded := Vector3(p.x * 0.85, (p.y - 0.15) * 1.0, p.z)
		if rounded.length() > 1.15:
			continue
		placed += 1
		var centre := Vector3(p.x * size.x / 2.0, p.y * size.y, p.z * size.z / 2.0)
		# Each card points outward a bit, so the outside looks leafy from every side.
		var out := Vector3(p.x, p.y - 0.3, p.z).normalized()
		out = (out + Vector3(rng.randf_range(-0.8, 0.8), rng.randf_range(-0.3, 0.6), rng.randf_range(-0.8, 0.8))).normalized()
		var length := rng.randf_range(0.7, 1.3)
		var a := centre - out * length * 0.5
		var b := centre + out * length * 0.5
		var side := out.cross(Vector3.UP)
		if side.length() < 0.1:
			side = Vector3.RIGHT
		side = side.normalized()
		var up := side.cross(out).normalized()
		var w := length * 0.5
		# two crossed cards
		for axis in [side, up]:
			st.set_uv(Vector2(0, 1)); st.add_vertex(a - axis * w * 0.4)
			st.set_uv(Vector2(1, 1)); st.add_vertex(b - axis * w)
			st.set_uv(Vector2(1, 0)); st.add_vertex(b + axis * w)
			st.set_uv(Vector2(0, 1)); st.add_vertex(a - axis * w * 0.4)
			st.set_uv(Vector2(1, 0)); st.add_vertex(b + axis * w)
			st.set_uv(Vector2(0, 0)); st.add_vertex(a + axis * w * 0.4)
	st.generate_normals()
	mesh = st.commit()
	material_override = leaf_material
