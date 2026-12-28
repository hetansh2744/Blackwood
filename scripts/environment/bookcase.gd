# bookcase.gd
# Builds a tall oak bookcase full of old books, in code: hundreds of books
# would be far too many to place by hand.
#
# New concept: a mesh is a skin of triangles. The SurfaceTool lets a script lay
# them down one by one, and colour every corner, so all the books in one case
# are ONE mesh (one thing for the graphics card to draw) in many colours.
#
# The case stands with its back at z = 0 and faces +Z. It has no collision;
# the level puts one simple box round it.
extends Node3D

@export var width: float = 1.4
@export var height: float = 3.0
@export var depth: float = 0.4
@export var shelves: int = 7
## Cases with the same number get the same books. Four different ones are plenty.
@export var variant: int = 0
## Part of the shelves that has books (the rest is gaps), 0 to 1.
@export var fullness: float = 0.88
## This shelf stays empty (counted from the bottom, 0 = the lowest). -1 = none.
@export var empty_shelf: int = -1

const WOOD := preload("res://assets/materials/interior/dark_oak.tres")
const COLOURS: Array[Color] = [
	Color(0.23, 0.05, 0.045), Color(0.17, 0.035, 0.04), Color(0.2, 0.11, 0.05), Color(0.13, 0.075, 0.04),
	Color(0.05, 0.085, 0.06), Color(0.045, 0.06, 0.1), Color(0.26, 0.19, 0.1), Color(0.06, 0.05, 0.045)]
const GOLD := Color(0.42, 0.29, 0.1)

## Finished meshes, shared by every bookcase that looks the same.
static var made: Dictionary = {}
static var paper: StandardMaterial3D


func _ready() -> void:
	var key := "%s %s %s %s %s %s %s" % [width, height, depth, shelves, variant, fullness, empty_shelf]
	if not made.has(key):
		made[key] = [FlatUV.flatten(build_case(), Transform3D.IDENTITY, WOOD), build_books()]
	if paper == null:
		paper = StandardMaterial3D.new()
		paper.vertex_color_use_as_albedo = true   # use the corner colours
		paper.vertex_color_is_srgb = false
		paper.roughness = 0.75
	add_mesh(made[key][0], FlatUV.cheap_material(WOOD))
	add_mesh(made[key][1], paper)


func add_mesh(mesh: Mesh, material: Material) -> void:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.add_to_group("moving")   # merge_meshes.gd leaves it alone
	add_child(part)


func shelf_gap() -> float:
	return (height - 0.32) / shelves


func build_case() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := width / 2.0
	box(tool, Vector3(-half, 0, 0), Vector3(half, height, 0.02))                       # back
	for side in [-1.0, 1.0]:
		var x: float = side * (half - 0.03)
		box(tool, Vector3(x - 0.03, 0, 0), Vector3(x + 0.03, height, depth))           # sides
		box(tool, Vector3(x - 0.045, 0.12, depth), Vector3(x + 0.045, height - 0.16, depth + 0.02))
	box(tool, Vector3(-half, 0, 0), Vector3(half, 0.12, depth + 0.03))                 # foot
	box(tool, Vector3(-half, height - 0.18, 0), Vector3(half, height, depth + 0.03))   # head
	box(tool, Vector3(-half - 0.03, height - 0.05, 0), Vector3(half + 0.03, height, depth + 0.07))
	for i in range(1, shelves):
		var y := 0.12 + i * shelf_gap()
		box(tool, Vector3(-half + 0.05, y - 0.025, 0), Vector3(half - 0.05, y, depth - 0.01))
	return tool.commit()


func build_books() -> ArrayMesh:
	var dice := RandomNumberGenerator.new()
	dice.seed = 100 + variant          # the same "random" books every time
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for shelf in shelves:
		if shelf == empty_shelf:
			continue
		var floor_y := 0.12 + shelf * shelf_gap()
		var x := -width / 2.0 + 0.07
		var end := width / 2.0 - 0.07
		while x < end - 0.03:
			if dice.randf() > fullness:
				x += dice.randf_range(0.04, 0.2)      # a gap: somebody took some out
				continue
			# A row of the same series: same colour, same height.
			var colour: Color = COLOURS[dice.randi() % COLOURS.size()]
			var tall := shelf_gap() * dice.randf_range(0.62, 0.88)
			var thick := dice.randf_range(0.022, 0.05)
			var front := depth - dice.randf_range(0.04, 0.09)
			var gold := dice.randf() < 0.6
			for i in dice.randi_range(2, 9):
				if x + thick > end:
					break
				var shade := colour * dice.randf_range(0.7, 1.25)
				var top := floor_y + tall * dice.randf_range(0.97, 1.0)
				box(tool, Vector3(x, floor_y, 0.03), Vector3(x + thick - 0.002, top, front), shade)
				if gold:
					for part in [0.2, 0.78]:
						var y: float = lerpf(floor_y, top, part)
						quad(tool, Vector3(x, y, front + 0.001), Vector3(thick - 0.002, 0, 0), Vector3(0, 0.008, 0), GOLD)
				x += thick
			if dice.randf() < 0.12:
				x += 0.03
		if x > end:
			continue
	return tool.commit()


# A box without its back and bottom: nobody can see those.
func box(tool: SurfaceTool, a: Vector3, b: Vector3, colour := Color.WHITE) -> void:
	var s := b - a
	var right := Vector3(s.x, 0, 0)
	var up := Vector3(0, s.y, 0)
	var out := Vector3(0, 0, s.z)
	quad(tool, a + out, right, up, colour)                # front
	quad(tool, a, out, up, colour)                        # left
	quad(tool, b - up, -out, up, colour)                  # right
	quad(tool, a + up + out, right, -out, colour)         # top


# Two triangles: a corner, and the two edges that start there.
func quad(tool: SurfaceTool, corner: Vector3, right: Vector3, up: Vector3, colour: Color) -> void:
	tool.set_normal(right.cross(up).normalized())
	tool.set_color(colour)
	for point in [corner, corner + up, corner + right, corner + right, corner + up, corner + right + up]:
		tool.add_vertex(point)
