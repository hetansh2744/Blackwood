# wine_cask.gd
# A wooden wine cask lying on its side, built in code: a round body that is
# fatter in the middle, iron hoops, and a flat lid at each end. Far fewer
# triangles than a downloaded model, because the cellar has dozens of them.
#
# The node sits in the middle of the cask; the front lid looks along +Z.
extends Node3D

const WOOD := preload("res://assets/materials/interior/cask_wood.tres")
const IRON := preload("res://assets/materials/interior/black_iron.tres")

@export var radius: float = 0.42          # at the ends; the middle is fatter
@export var length: float = 1.05
@export var sides: int = 18

const BELLY := 0.16                       # how much fatter (0.16 = 16%)


func _ready() -> void:
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	# The body: five rings from the back to the front.
	for i in 6:
		ring(wood, -length / 2.0 + length * i / 6.0, -length / 2.0 + length * (i + 1) / 6.0, 0.0, 3.0)
	# The lids sit a little inside, like on a real cask.
	for side: float in [-1.0, 1.0]:
		lid(wood, side * (length / 2.0 - 0.035), side)
	wood.index()
	wood.generate_tangents()
	add_mesh(wood, WOOD)
	var iron := SurfaceTool.new()
	iron.begin(Mesh.PRIMITIVE_TRIANGLES)
	for at: float in [-0.47, -0.3, 0.3, 0.47]:
		ring(iron, length * at - 0.022, length * at + 0.022, 0.006, 1.0)
	iron.index()
	iron.generate_tangents()
	add_mesh(iron, IRON)


func add_mesh(tool: SurfaceTool, material: Material) -> void:
	var mesh := MeshInstance3D.new()
	mesh.mesh = tool.commit()
	mesh.material_override = material
	add_child(mesh)


func radius_at(z: float) -> float:
	var t := z / (length / 2.0)           # -1 at the back, 1 at the front
	return radius * (1.0 + BELLY * (1.0 - t * t))


func ring(tool: SurfaceTool, z0: float, z1: float, thicker: float, repeat: float) -> void:
	for i in sides:
		var corners: Array[Vector3] = []
		# The order of the corners decides which side you can see: the outside.
		for corner: Array in [[i, z0], [i + 1, z1], [i + 1, z0], [i, z0], [i, z1], [i + 1, z1]]:
			var angle: float = TAU * corner[0] / sides
			var r: float = radius_at(corner[1]) + thicker
			var out := Vector3(cos(angle), sin(angle), 0)
			tool.set_normal(out)
			tool.set_uv(Vector2(repeat * corner[0] / sides, corner[1]))
			tool.add_vertex(out * r + Vector3(0, 0, corner[1]))


func lid(tool: SurfaceTool, z: float, side: float) -> void:
	var r := radius_at(z)
	for i in sides:
		var a := TAU * i / sides
		var b := TAU * (i + 1) / sides
		var first := Vector3(cos(a), sin(a), 0) * r
		var second := Vector3(cos(b), sin(b), 0) * r
		var corners := [Vector3.ZERO, second, first] if side > 0.0 else [Vector3.ZERO, first, second]
		for corner: Vector3 in corners:
			tool.set_normal(Vector3(0, 0, side))
			tool.set_uv(Vector2(corner.x, corner.y))
			tool.add_vertex(corner + Vector3(0, 0, z))
