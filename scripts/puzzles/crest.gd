# crest.gd
# The LOOK of one family crest: a thick brass plate with a picture on it.
# Three kinds, each with its own outline so it fits only one hollow:
#   moon = round, rose = six sides, eye = diamond.
# Used twice: on the pickups (crest_pickup.tscn) and, once you've placed
# them, on the staircase gate (crest_seal.gd).
extends Node3D

@export_enum("moon", "rose", "eye") var kind: String = "moon"

const SIDES := {"moon": 20, "rose": 6, "eye": 4}   # how many sides the plate has
const BRASS := preload("res://assets/materials/interior/brass_old.tres")


func _ready() -> void:
	# On a pickup, the kind comes from its item_id: "crest_rose" -> "rose".
	if "item_id" in get_parent():
		kind = get_parent().item_id.trim_prefix("crest_")
	# The plate lies flat, with its picture facing up.
	add_disc(0.082, 0.014, SIDES[kind], 0.007, BRASS)
	match kind:
		"moon":
			var silver := make_material(Color(0.75, 0.77, 0.8), 0.7)
			add_flat(crescent(), 0.0155, silver)
		"rose":
			var red := make_material(Color(0.36, 0.03, 0.04), 0.2)
			for i in 5:
				var angle := TAU * i / 5.0
				add_disc(0.021, 0.006, 14, 0.017, red, Vector3(cos(angle), 0, sin(angle)) * 0.03)
			add_disc(0.015, 0.008, 12, 0.019, BRASS)
		"eye":
			add_flat(almond(), 0.0155, make_material(Color(0.7, 0.66, 0.58), 0.0))
			add_disc(0.017, 0.004, 16, 0.0175, make_material(Color(0.22, 0.3, 0.32), 0.1))
			add_disc(0.008, 0.006, 12, 0.0185, make_material(Color(0.01, 0.01, 0.01), 0.0))


func make_material(colour: Color, metal: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.metallic = metal
	material.roughness = 0.4
	return material


func add_disc(radius: float, height: float, sides: int, y: float, material: Material, where := Vector3.ZERO) -> void:
	var disc := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	disc.mesh = mesh
	disc.material_override = material
	disc.position = where + Vector3(0, y, 0)
	add_child(disc)


# A flat shape cut out of nothing: we give the outline, and Godot works out
# the triangles that fill it (triangulate_polygon).
func add_flat(outline: PackedVector2Array, y: float, material: Material) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in Geometry2D.triangulate_polygon(outline):
		tool.set_normal(Vector3.UP)
		tool.add_vertex(Vector3(outline[index].x, 0, outline[index].y))
	var flat := MeshInstance3D.new()
	flat.mesh = tool.commit()
	material.cull_mode = BaseMaterial3D.CULL_DISABLED   # visible from both sides
	flat.material_override = material
	flat.position.y = y
	add_child(flat)


# A new moon: an outer curve, then back along a flatter inner curve.
func crescent() -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 17:
		var angle := lerpf(0.9, TAU - 0.9, i / 16.0)
		points.append(Vector2(cos(angle), sin(angle)) * 0.055)
	var tip_x := cos(0.9) * 0.055
	for i in range(1, 12):
		var angle := lerpf(TAU - 1.25, 1.25, i / 12.0)
		points.append(Vector2(cos(angle) - cos(1.25), sin(angle)) * 0.0454 + Vector2(tip_x, 0))
	return points


# The outline of an eye: two shallow curves that meet in points.
func almond() -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 12:
		points.append(Vector2(lerpf(-0.056, 0.056, i / 12.0), -sin(PI * i / 12.0) * 0.027))
	for i in 12:
		points.append(Vector2(lerpf(0.056, -0.056, i / 12.0), sin(PI * i / 12.0) * 0.027))
	return points
