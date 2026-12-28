# diary_book.gd
# Builds one of Augusta's four diaries in code: a small leather book with a
# gold picture on its back and its cover. Used by the diary you pick up and by
# the shelf you put it on, so they always look the same.
class_name DiaryBook

const SIZE := Vector3(0.062, 0.25, 0.18)     # thick, tall, deep
const COLOURS := {
	"ring": Color(0.2, 0.02, 0.03), "cradle": Color(0.03, 0.07, 0.12),
	"cap": Color(0.07, 0.075, 0.03), "candle": Color(0.022, 0.02, 0.02)}
const NAMES := {"ring": "a ring", "cradle": "a cradle", "cap": "a soldier's cap", "candle": "a candle"}


## The book stands up, with its back (the spine) facing +Z.
static func build(kind: String) -> Node3D:
	var book := Node3D.new()
	var leather := StandardMaterial3D.new()
	leather.albedo_color = COLOURS[kind]
	leather.roughness = 0.55
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color(0.4, 0.35, 0.25)
	box(book, SIZE * Vector3(0.8, 0.94, 0.96), Vector3(0, 0, -0.006), paper)
	for side in [-1.0, 1.0]:
		box(book, Vector3(0.006, SIZE.y, SIZE.z), Vector3(side * SIZE.x / 2, 0, 0), leather)
	box(book, Vector3(SIZE.x, SIZE.y, 0.008), Vector3(0, 0, SIZE.z / 2), leather)
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(0.85, 0.6, 0.22)
	gold.metallic = 0.35
	gold.roughness = 0.4
	for y in [-0.1, 0.1]:
		box(book, Vector3(SIZE.x + 0.002, 0.005, 0.004), Vector3(0, y, SIZE.z / 2 + 0.004), gold)
	var on_back := picture(kind, gold)
	on_back.position = Vector3(0, 0.01, SIZE.z / 2 + 0.006)
	on_back.scale = Vector3.ONE * 0.052
	book.add_child(on_back)
	var on_cover := picture(kind, gold)
	on_cover.position = Vector3(SIZE.x / 2 + 0.005, 0, 0)
	on_cover.rotation.y = PI / 2
	on_cover.scale = Vector3.ONE * 0.11
	book.add_child(on_cover)
	return book


# A flat little picture, about 1 x 1 in size, made of simple shapes.
static func picture(kind: String, gold: Material) -> Node3D:
	var art := Node3D.new()
	match kind:
		"ring":
			var ring := TorusMesh.new()
			ring.inner_radius = 0.27
			ring.outer_radius = 0.38
			var part := add(art, ring, Vector3(0, -0.1, 0), gold)
			part.rotation.x = PI / 2
			box(art, Vector3(0.22, 0.22, 0.05), Vector3(0, 0.36, 0), gold).rotation.z = PI / 4
		"cradle":
			box(art, Vector3(0.8, 0.3, 0.05), Vector3(0, -0.02, 0), gold)
			box(art, Vector3(0.28, 0.34, 0.05), Vector3(-0.26, 0.26, 0), gold)        # the hood
			for side in [-1.0, 1.0]:                                                   # rockers
				box(art, Vector3(0.09, 0.2, 0.05), Vector3(side * 0.28, -0.24, 0), gold)
				box(art, Vector3(0.46, 0.08, 0.05), Vector3(side * 0.24, -0.35, 0), gold).rotation.z = side * 0.28
		"cap":
			box(art, Vector3(0.86, 0.2, 0.05), Vector3(0, 0.22, 0), gold)
			box(art, Vector3(0.62, 0.16, 0.05), Vector3(0, 0.0, 0), gold)
			box(art, Vector3(0.5, 0.09, 0.05), Vector3(0.24, -0.16, 0), gold).rotation.z = -0.25   # the peak
		"candle":
			box(art, Vector3(0.2, 0.56, 0.05), Vector3(0, -0.12, 0), gold)
			box(art, Vector3(0.56, 0.08, 0.05), Vector3(0, -0.42, 0), gold)
			var flame := SphereMesh.new()
			flame.radius = 0.09
			flame.height = 0.32
			add(art, flame, Vector3(0, 0.36, 0), gold).scale.z = 0.3
	return art


static func box(parent: Node3D, size: Vector3, where: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return add(parent, mesh, where, material)


static func add(parent: Node3D, mesh: Mesh, where: Vector3, material: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.position = where
	part.add_to_group("moving")        # merge_meshes.gd leaves it alone
	parent.add_child(part)
	return part
