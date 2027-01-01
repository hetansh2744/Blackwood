# dust_sheet.gd
# A white sheet thrown over a piece of furniture, built in code when the level
# starts. There is no real furniture underneath: we only work out how high the
# cloth lies, and let it hang down to the floor in folds.
#
# How: first the top, as rings from the middle to the edge of the furniture.
# Then the skirt: more rings from that edge down to the floor. Every ring is a
# little wavier than the one above it, and those waves are the folds.
#
# The front of the furniture looks along +Z.
extends Node3D

enum Kind { TABLE, CHAIR, SOFA, MIRROR, LAMP, HARP, FIGURE }

const CLOTH := preload("res://assets/materials/interior/dust_sheet.tres")

@export var kind: Kind = Kind.TABLE
@export var size := Vector3(1.2, 0.8, 0.8)      # width, highest point, depth
@export var fold_seed: int = 1

const AROUND := 72           # points in one ring
const TOP_RINGS := 9
const SKIRT_RINGS := 9


func _ready() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := TOP_RINGS + SKIRT_RINGS
	for ring in rings + 1:
		for i in AROUND:
			tool.add_vertex(point(ring, i))
	for ring in rings:
		for i in AROUND:
			var a := ring * AROUND + i
			var b := ring * AROUND + (i + 1) % AROUND
			for corner in [a, b, a + AROUND, b, b + AROUND, a + AROUND]:
				tool.add_index(corner)
	tool.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.mesh = tool.commit()
	mesh.material_override = CLOTH
	add_child(mesh)


# Where one point of the cloth is.
func point(ring: int, i: int) -> Vector3:
	var angle := TAU * i / AROUND
	# A rectangle with round corners: between a circle and a real rectangle.
	var c := cos(angle)
	var s := sin(angle)
	var edge := Vector2(signf(c) * pow(absf(c), 0.45), signf(s) * pow(absf(s), 0.45))
	if ring <= TOP_RINGS:
		var spot := edge * (float(ring) / TOP_RINGS)
		return Vector3(spot.x * size.x / 2.0, height_at(spot), spot.y * size.z / 2.0)
	var down := float(ring - TOP_RINGS) / SKIRT_RINGS       # 0 = the edge, 1 = the floor
	var top := height_at(edge)
	var wave := sin(angle * folds() + fold_seed) + 0.6 * sin(angle * (folds() + 5) + fold_seed * 2.3)
	var out := 0.03 + 0.09 * down + wave * 0.032 * sqrt(down) + 0.05 * pow(down, 6.0)
	var outward := Vector2(c, s)
	return Vector3(edge.x * size.x / 2.0 + outward.x * out, lerpf(top, 0.012, down), edge.y * size.z / 2.0 + outward.y * out)


func folds() -> int:
	return maxi(7, int((size.x + size.z) * 5.0))


# How high the cloth lies above one spot. x and y go from -1 to 1:
# x = left to right, y = back to front.
func height_at(spot: Vector2) -> float:
	var h := size.y
	var sag := 0.012 * sin(spot.x * 7.0 + fold_seed) * cos(spot.y * 6.0)
	match kind:
		Kind.CHAIR:       # the back is high, the seat is low
			return lerpf(h, h * 0.46, smoothstep(-0.65, -0.1, spot.y)) - 0.05 * absf(spot.x) + sag
		Kind.SOFA:        # the same, with two arms
			var arm := smoothstep(0.7, 0.86, absf(spot.x)) * h * 0.24
			return maxf(lerpf(h, h * 0.5, smoothstep(-0.6, 0.0, spot.y)), h * 0.5 + arm) + sag
		Kind.MIRROR:      # a round top
			return h - 0.32 * spot.x * spot.x + sag
		Kind.LAMP:        # narrow at the top, falling away on all sides
			return h - 0.45 * h * smoothstep(0.25, 1.0, spot.length())
		Kind.HARP:        # tall on one side, sloping down to the other
			return lerpf(h, h * 0.55, smoothstep(-0.9, 0.9, spot.x)) + 0.06 * sin(spot.x * 4.0)
		Kind.FIGURE:      # as if somebody were standing under it
			var r := spot.length()
			var head := h - 0.09 * pow(minf(r / 0.42, 1.0), 2.5)
			var shoulders := h * 0.84 - 0.16 * pow(minf(r, 1.0), 3.0)
			return lerpf(head, shoulders, smoothstep(0.36, 0.54, r))
	return h + sag
