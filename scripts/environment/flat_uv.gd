# flat_uv.gd
# Makes our house materials about three times cheaper to draw, with the same look.
#
# Our walls and floors use "triplanar" materials: every pixel reads each
# texture THREE times (from the front, the side and above) and mixes the
# results. That's handy, because it works on any box without setting it up,
# but slow for a laptop.
#
# A flat wall only ever needs one of the three. So when a level starts we work
# out, for every triangle, which side it faces, and write down where the
# texture goes (its UV coordinates). Then a normal, cheap material can do it.
class_name FlatUV

## The cheap copy of each material, made once and shared.
static var cheap: Dictionary = {}


static func can_flatten(material: Material) -> bool:
	return material is BaseMaterial3D and material.uv1_triplanar and material.uv1_world_triplanar \
		and not material.uv2_triplanar and not material.detail_enabled


static func cheap_material(material: BaseMaterial3D) -> BaseMaterial3D:
	if not cheap.has(material):
		var copy: BaseMaterial3D = material.duplicate()
		copy.uv1_triplanar = false
		copy.uv1_world_triplanar = false
		copy.uv1_scale = Vector3.ONE        # already in the coordinates
		copy.uv1_offset = Vector3.ZERO
		cheap[material] = copy
	return cheap[material]


## Returns the same mesh with texture coordinates. to_world says where it stands.
static func flatten(mesh: Mesh, to_world: Transform3D, material: BaseMaterial3D) -> ArrayMesh:
	var scale := material.uv1_scale
	var offset := material.uv1_offset
	var normal_to_world := to_world.basis.inverse().transposed()
	var world_to_here := to_world.basis.inverse()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var order := PackedInt32Array()
		if arrays[Mesh.ARRAY_INDEX] != null:
			order = arrays[Mesh.ARRAY_INDEX]
		else:
			order = PackedInt32Array(range(points.size()))
		for t in range(0, order.size(), 3):
			# Which way does this triangle face? The biggest of x, y, z wins.
			var facing := (normal_to_world * (normals[order[t]] + normals[order[t + 1]] + normals[order[t + 2]])).abs()
			var axis := facing.max_axis_index()
			var right := Vector3(0, 0, -1) if axis == Vector3.AXIS_X else Vector3(1, 0, 0)
			var up := Vector3(0, 0, -1) if axis == Vector3.AXIS_Y else Vector3(0, 1, 0)
			for k in 3:
				var i := order[t + k]
				var p := (to_world * points[i]) * scale + offset
				match axis:
					Vector3.AXIS_X: tool.set_uv(Vector2(-p.z, -p.y))
					Vector3.AXIS_Y: tool.set_uv(Vector2(p.x, p.z))
					_: tool.set_uv(Vector2(p.x, -p.y))
				tool.set_normal(normals[i])
				# The tangent tells the bumps (normal map) which way is "right".
				var n := (normal_to_world * normals[i]).normalized()
				var side := 1.0 if n.cross(right).dot(up) >= 0.0 else -1.0
				var here := (world_to_here * right).normalized()
				tool.set_tangent(Plane(here, side))
				tool.add_vertex(points[i])
	tool.index()     # share corners again, so there's less to draw
	return tool.commit()
