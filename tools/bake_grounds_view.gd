# bake_grounds_view.gd
# Makes the view from the attic roof: the grounds of Chapter 1, seen from above.
# Run it again if you change something big in chapter1_grounds.tscn.
#
#   Godot_v4.7.2-stable_win64.exe --headless --script res://tools/bake_grounds_view.gd
#
# It opens the real Chapter 1 level, copies everything big you could see from
# up there (shed, conservatory, fountain, fence, gate, trees), leaves out the
# small things, makes the shapes simpler, and glues it all together: one mesh
# per material. No scripts and nothing to bump into, only a picture in 3D.
extends SceneTree

const FILE := "res://assets/models/grounds_view/grounds_view.scn"
const PARTS := ["Courtyard", "Fence", "SouthGate", "Conservatory", "CaretakersShed", "Trees",
	"HidingHedge", "OldCarriage", "Pines", "EdmundsGrave"]
const SMALLEST := 1.3            # metres: anything smaller is left out

var tools := {}                  # material -> SurfaceTool
var triangles := 0
var in_trees := false


func _init() -> void:
	await process_frame
	var state := root.get_node("GameState")
	state.reset()
	state.current_chapter = 1
	change_scene_to_file("res://scenes/levels/chapter1_grounds.tscn")
	for i in 8: await process_frame
	var grounds := current_scene.get_node("Grounds")
	for part: String in PARTS:
		print(part, " starts at triangle ", triangles)
		in_trees = part == "Trees"
		for node in grounds.get_node(part).find_children("*", "", true, false):
			if node is MeshInstance3D and node.mesh != null and node.is_visible_in_tree():
				add(node.mesh, node.global_transform, node)
			elif node is CSGShape3D and node.is_root_shape() and node.is_visible_in_tree():
				var made: Array = node.get_meshes()      # [where, mesh]
				if made.size() == 2:
					add(made[1], node.global_transform * made[0], null)
	var view := Node3D.new()
	view.name = "GroundsView"
	for material: Material in tools:
		var mesh := MeshInstance3D.new()
		mesh.name = "Part%d" % view.get_child_count()
		mesh.mesh = tools[material].commit()
		# A material inside another file can't be pointed at, so keep a copy.
		mesh.mesh.surface_set_material(0, material.duplicate() if "::" in material.resource_path else material)
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.layers = 1 << 19        # its own layer: the moon out there only lights this
		view.add_child(mesh)
		mesh.owner = view
	var scene := PackedScene.new()
	scene.pack(view)
	DirAccess.make_dir_recursive_absolute(FILE.get_base_dir())
	print("meshes ", view.get_child_count(), ", triangles ", triangles, ", saved: ",
		ResourceSaver.save(scene, FILE, ResourceSaver.FLAG_COMPRESS) == OK)
	view.free()
	quit()


func add(mesh: Mesh, where: Transform3D, from: MeshInstance3D) -> void:
	if (where.basis * mesh.get_aabb().size).abs()[(where.basis * mesh.get_aabb().size).abs().max_axis_index()] < SMALLEST:
		return
	for surface in mesh.get_surface_count():
		var material: Material = from.get_active_material(surface) if from != null else mesh.surface_get_material(surface)
		if material == null:
			continue
		var simple := SurfaceTool.new()
		simple.create_from(mesh, surface)
		simple.index()
		var arrays := simple.commit_to_arrays()
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		if in_trees:
			order = without_twigs(order, arrays[Mesh.ARRAY_VERTEX])
			arrays[Mesh.ARRAY_INDEX] = order
		elif order.size() > 1500:        # more than 500 triangles: make it simpler
			order = simple.generate_lod(1.0, maxi(1200, order.size() / 8))
			arrays[Mesh.ARRAY_INDEX] = order
		var smaller := ArrayMesh.new()
		smaller.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		# Throw away the corners that no triangle uses any more.
		var clean := SurfaceTool.new()
		clean.create_from(smaller, 0)
		clean.deindex()
		clean.index()
		smaller = clean.commit()
		triangles += order.size() / 3
		if not tools.has(material):
			tools[material] = SurfaceTool.new()
			tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
		tools[material].append_from(smaller, 0, where)


# From the roof you can't see twigs of a few centimetres, but they are most of
# a tree's triangles. A thin twig has triangles with one very short side.
func without_twigs(order: PackedInt32Array, points: PackedVector3Array) -> PackedInt32Array:
	var thick := PackedInt32Array()
	for t in range(0, order.size(), 3):
		var a := points[order[t]]
		var b := points[order[t + 1]]
		var c := points[order[t + 2]]
		if minf(a.distance_to(b), minf(b.distance_to(c), c.distance_to(a))) > 0.028:
			thick.append_array([order[t], order[t + 1], order[t + 2]])
	return thick
