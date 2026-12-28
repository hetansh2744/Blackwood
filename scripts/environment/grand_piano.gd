# grand_piano.gd
# Builds a black grand piano in code (there is no free model we could use).
# Like bookcase.gd it's one mesh in many colours: the curved body, the open
# lid, the gold strings inside, 52 white and 36 black keys, legs and pedals.
#
# The keyboard faces +Z; the tail points to -Z. No collision: the level puts
# simple boxes round it.
extends Node3D

const BLACK := Color(0.012, 0.011, 0.012)
const GOLD := Color(0.32, 0.2, 0.06)
const IVORY := Color(0.42, 0.38, 0.29)

## The body seen from above: straight on the left, curved on the right.
const OUTLINE: Array[Vector2] = [
	Vector2(-0.75, -0.3), Vector2(0.75, -0.3), Vector2(0.75, -0.62), Vector2(0.69, -0.82), Vector2(0.57, -1.0),
	Vector2(0.42, -1.15), Vector2(0.31, -1.32), Vector2(0.24, -1.52), Vector2(0.15, -1.72), Vector2(0.0, -1.85),
	Vector2(-0.22, -1.92), Vector2(-0.48, -1.91), Vector2(-0.66, -1.84), Vector2(-0.75, -1.7)]

var tool := SurfaceTool.new()


func _ready() -> void:
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var flat := Transform3D.IDENTITY
	slab(flat, 0.62, 0.64, BLACK, 1.0)                 # underside
	rim(flat, 0.62, 0.98, BLACK)
	slab(flat, 0.84, 0.86, GOLD, 0.97)                 # the iron frame inside
	for i in 26:                                       # strings
		var x := -0.68 + i * 0.05
		var back := -1.75 if x < -0.1 else lerpf(-1.65, -0.62, clampf((x + 0.1) / 0.75, 0.0, 1.0))
		box(Vector3(x, 0.875, -0.42), Vector3(x + 0.004, 0.879, back), GOLD * 1.6)
	# The lid is hinged on the straight side and held up by a stick.
	var lid := Transform3D(Basis(Vector3.BACK, deg_to_rad(38)), Vector3(-0.75, 1.0, 0)) * Transform3D(Basis.IDENTITY, Vector3(0.75, 0, 0))
	slab(lid, 0.0, 0.025, BLACK, 1.01)
	rim(lid, 0.0, 0.025, BLACK)
	bar(Vector3(0.7, 0.9, -0.6), Vector3(0.38, 1.88, -0.6), 0.012, BLACK)
	keyboard()
	music_stand()
	for leg in [Vector2(-0.62, -0.42), Vector2(0.62, -0.42), Vector2(-0.4, -1.6)]:
		box(Vector3(leg.x - 0.06, 0.08, leg.y - 0.06), Vector3(leg.x + 0.06, 0.62, leg.y + 0.06), BLACK)
		box(Vector3(leg.x - 0.035, 0.0, leg.y - 0.035), Vector3(leg.x + 0.035, 0.08, leg.y + 0.035), GOLD)
	for x in [-0.09, 0.07]:
		box(Vector3(x, 0.12, -0.5), Vector3(x + 0.02, 0.62, -0.48), BLACK)
	box(Vector3(-0.13, 0.08, -0.54), Vector3(0.13, 0.14, -0.44), BLACK)
	for x in [-0.08, -0.015, 0.05]:
		box(Vector3(x, 0.09, -0.44), Vector3(x + 0.03, 0.1, -0.32), GOLD)

	var lacquer := StandardMaterial3D.new()
	lacquer.vertex_color_use_as_albedo = true
	lacquer.roughness = 0.28
	lacquer.cull_mode = BaseMaterial3D.CULL_DISABLED
	var part := MeshInstance3D.new()
	part.mesh = tool.commit()
	part.material_override = lacquer
	part.add_to_group("moving")   # merge_meshes.gd leaves it alone
	add_child(part)


func keyboard() -> void:
	box(Vector3(-0.75, 0.62, -0.32), Vector3(0.75, 0.69, 0.0), BLACK)             # key bed
	for side in [-0.75, 0.66]:
		box(Vector3(side, 0.69, -0.32), Vector3(side + 0.09, 0.8, 0.0), BLACK)    # cheeks
	box(Vector3(-0.66, 0.69, -0.32), Vector3(0.66, 0.92, -0.18), BLACK)           # board behind the keys
	var wide := 1.32 / 52.0
	for i in 52:
		var x := -0.66 + i * wide
		# Three keys are stuck down.
		var top := 0.705 if i in [17, 30, 31] else 0.718
		box(Vector3(x + 0.001, 0.69, -0.18), Vector3(x + wide - 0.001, top, -0.025), IVORY)
		if (i + 5) % 7 in [0, 1, 3, 4, 5]:                                         # black keys: groups of 2 and 3
			box(Vector3(x + wide - 0.007, 0.71, -0.18), Vector3(x + wide + 0.007, 0.733, -0.08), BLACK)


func music_stand() -> void:
	bar(Vector3(-0.3, 0.98, -0.4), Vector3(-0.3, 1.25, -0.5), 0.01, BLACK)
	bar(Vector3(0.3, 0.98, -0.4), Vector3(0.3, 1.25, -0.5), 0.01, BLACK)
	face([Vector3(-0.32, 1.0, -0.39), Vector3(0.32, 1.0, -0.39), Vector3(0.32, 1.26, -0.49), Vector3(-0.32, 1.26, -0.49)], BLACK)
	for page in [-0.215, 0.005]:
		face([Vector3(page, 1.01, -0.385), Vector3(page + 0.2, 1.01, -0.385), Vector3(page + 0.2, 1.24, -0.475), Vector3(page, 1.24, -0.475)], Color(0.38, 0.34, 0.25))
		for line in 6:
			var y := 1.04 + line * 0.033
			var z := -0.385 - (y - 1.01) * 0.39 + 0.002
			face([Vector3(page + 0.02, y, z), Vector3(page + 0.18, y, z), Vector3(page + 0.18, y + 0.006, z), Vector3(page + 0.02, y + 0.006, z)], BLACK)


# A flat plate in the shape of the body. shrink pulls it in from the edge.
func slab(where: Transform3D, low: float, high: float, colour: Color, shrink: float) -> void:
	var centre := Vector2(-0.05, -1.0)
	var points := PackedVector2Array()
	for p in OUTLINE:
		points.append(centre + (p - centre) * shrink)
	var corners := Geometry2D.triangulate_polygon(points)     # cuts the shape into triangles
	for y in [low, high]:
		for i in corners:
			tool.set_normal(where.basis * (Vector3.UP if y == high else Vector3.DOWN))
			tool.set_color(colour)
			tool.add_vertex(where * Vector3(points[i].x, y, points[i].y))


# The wall that runs round the body.
func rim(where: Transform3D, low: float, high: float, colour: Color) -> void:
	for i in OUTLINE.size():
		var a := OUTLINE[i]
		var b := OUTLINE[(i + 1) % OUTLINE.size()]
		face([where * Vector3(a.x, low, a.y), where * Vector3(b.x, low, b.y), where * Vector3(b.x, high, b.y), where * Vector3(a.x, high, a.y)], colour)


func box(a: Vector3, b: Vector3, colour: Color) -> void:
	var lo := a.min(b)
	var hi := a.max(b)
	var c: Array[Vector3] = []
	for i in 8:
		c.append(Vector3(hi.x if i & 1 else lo.x, hi.y if i & 2 else lo.y, hi.z if i & 4 else lo.z))
	for side in [[4, 5, 7, 6], [1, 0, 2, 3], [0, 4, 6, 2], [5, 1, 3, 7], [6, 7, 3, 2], [0, 1, 5, 4]]:
		face([c[side[0]], c[side[1]], c[side[2]], c[side[3]]], colour)


# A thin stick between two points.
func bar(a: Vector3, b: Vector3, half: float, colour: Color) -> void:
	for side in [Vector3(half, 0, 0), Vector3(0, 0, half)]:
		face([a - side, a + side, b + side, b - side], colour)


# Four corners, anticlockwise when you look at the outside.
func face(c: Array, colour: Color) -> void:
	tool.set_normal((c[1] - c[0]).cross(c[3] - c[0]).normalized())
	tool.set_color(colour)
	for i in [0, 2, 1, 0, 3, 2]:
		tool.add_vertex(c[i])
