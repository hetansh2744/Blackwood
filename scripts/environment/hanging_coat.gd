# hanging_coat.gd
# An old, heavy coat on a hook. Built in code: rings of cloth from the
# shoulders down to the hem, with folds, and two empty sleeves.
# In the dark it looks like somebody is standing there. That's the idea.
#
# The node is the hook; the coat hangs down from it and faces +Z.
extends Node3D

const AROUND := 40                        # corners in one ring

@export var cloth: Material


func _ready() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Height below the hook, half width, half depth, how deep the folds are.
	tube(tool, Vector3.ZERO, [
		[-0.02, 0.035, 0.03, 0.0], [-0.05, 0.075, 0.055, 0.0], [-0.09, 0.16, 0.075, 0.004],
		[-0.15, 0.225, 0.09, 0.006], [-0.3, 0.215, 0.1, 0.012], [-0.5, 0.2, 0.1, 0.018],
		[-0.75, 0.225, 0.115, 0.028], [-1.0, 0.255, 0.13, 0.038], [-1.2, 0.27, 0.14, 0.045]], 0.0)
	for side: float in [-1.0, 1.0]:
		tube(tool, Vector3(side * 0.215, 0, 0.0), [
			[-0.11, 0.03, 0.04, 0.0], [-0.16, 0.06, 0.066, 0.002], [-0.35, 0.056, 0.064, 0.006],
			[-0.55, 0.052, 0.06, 0.007], [-0.76, 0.055, 0.062, 0.004]], side * 0.09)
	tool.generate_normals()
	tool.index()
	tool.generate_tangents()
	var coat := MeshInstance3D.new()
	coat.mesh = tool.commit()
	coat.material_override = cloth
	add_child(coat)
	# The open front: a dark line, a collar and four buttons.
	var brass := preload("res://assets/materials/interior/brass_old.tres")
	var dark := preload("res://assets/materials/interior/soot.tres")
	DiaryBook.box(self, Vector3(0.012, 1.0, 0.02), Vector3(0.02, -0.66, 0.105), dark).rotation.x = -0.035
	for side: float in [-1.0, 1.0]:
		var collar := DiaryBook.box(self, Vector3(0.1, 0.17, 0.016), Vector3(side * 0.06, -0.15, 0.092), cloth)
		collar.rotation = Vector3(-0.12, side * 0.3, side * -0.42)
	for i in 4:
		DiaryBook.box(self, Vector3(0.022, 0.022, 0.012), Vector3(0.055, -0.32 - i * 0.13, 0.112 + i * 0.002), brass)


# Joins rings of points into one tube of cloth. "lean" pushes the end sideways.
func tube(tool: SurfaceTool, start: Vector3, rings: Array, lean: float) -> void:
	for r in rings.size() - 1:
		for i in AROUND:
			for corner: Array in [[r, i], [r + 1, i + 1], [r, i + 1], [r, i], [r + 1, i], [r + 1, i + 1]]:
				tool.set_uv(Vector2(2.0 * corner[1] / AROUND, -rings[corner[0]][0] * 1.4))
				tool.set_smooth_group(0)
				tool.add_vertex(start + point(rings[corner[0]], corner[1], lean))


func point(ring: Array, i: int, lean: float) -> Vector3:
	var angle := TAU * i / AROUND
	var fold: float = ring[3] * (sin(angle * 9.0) + 0.6 * sin(angle * 5.0 + 1.0))
	return Vector3(cos(angle) * (ring[1] + fold) + lean * -ring[0], ring[0], sin(angle) * (ring[2] + fold))
