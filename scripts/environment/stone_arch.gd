# stone_arch.gd
# Builds a stone arch, or a whole vaulted ceiling, when the level starts.
#
# New concept: a VAULT is just a very deep arch. So one script makes both:
#   arch  = "depth" is small (0.5 m) and "top" is higher than the arch, so the
#           wall above the curve is filled in
#   vault = "depth" is the length of the room and "top" is 0 (only the curve)
#
# The node stands in the middle of the opening, at the height where the curve
# begins. The opening is "span" wide along X, the arch is "depth" thick along Z.
extends Node3D

@export var span: float = 4.0
@export var rise: float = 1.5             # how high the curve goes
@export var depth: float = 0.5
@export var top: float = 0.0              # 0 = no wall above the curve
@export var steps: int = 14               # more = rounder, but more to draw
@export var stone: Material

var tool := SurfaceTool.new()


func _ready() -> void:
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := depth / 2.0
	for i in steps:
		var a := point_on_curve(i)
		var b := point_on_curve(i + 1)
		var back := Vector3(0, 0, -half)
		var front := Vector3(0, 0, half)
		# The underside, which is what you see when you look up.
		quad(a + back, b + back, b + front, a + front, Vector3(0, rise * 0.3, 0) - (a + b) / 2.0)
		if top > 0.0:
			var a_top := Vector3(a.x, top, 0)
			var b_top := Vector3(b.x, top, 0)
			quad(a + front, b + front, b_top + front, a_top + front, Vector3.BACK)
			quad(a + back, b + back, b_top + back, a_top + back, Vector3.FORWARD)
	# merge_meshes.gd can only glue meshes together that hold the same kinds of
	# data. So, like Godot's own boxes: shared corners (index) and tangents,
	# which bumpy textures use.
	tool.index()
	tool.generate_tangents()
	var mesh := MeshInstance3D.new()
	mesh.mesh = tool.commit()
	mesh.material_override = stone
	add_child(mesh)       # merge_meshes.gd glues it to the rest of the room


func point_on_curve(i: int) -> Vector3:
	var angle := PI * i / steps
	return Vector3(-cos(angle) * span / 2.0, sin(angle) * rise, 0)


# A flat piece with four corners. "towards" is the side you look at it from.
# (Godot only draws the front of a triangle, so the order of the corners matters.)
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, towards: Vector3) -> void:
	var normal := (b - a).cross(c - a).normalized()
	var corners := [a, c, b, a, d, c]
	if normal.dot(towards) < 0.0:
		normal = -normal
		corners = [a, b, c, a, c, d]
	for corner: Vector3 in corners:
		tool.set_normal(normal)
		tool.set_uv(Vector2(corner.x + corner.z, corner.y))
		tool.add_vertex(corner)
