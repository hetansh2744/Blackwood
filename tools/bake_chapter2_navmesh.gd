# bake_chapter2_navmesh.gd
# Re-makes the ghost's walkable map for the inside of the mansion. Run it again
# whenever you move walls, doors or furniture in chapter2_house.tscn.
#
#   Godot_v4.7.2-stable_win64.exe --headless --script res://tools/bake_chapter2_navmesh.gd
#
# Doors that can be opened are taken away first, so her paths go through them
# (she opens them herself). Locked ones stay, so she never tries those.
extends SceneTree

const FILE := "res://assets/navigation/chapter2_navmesh.res"


func _init() -> void:
	await process_frame
	var level: Node = load("res://scenes/levels/chapter2_house.tscn").instantiate()
	root.add_child(level)
	for i in 5: await physics_frame
	level.get_node("Player").free()
	for door in level.get_node("Doors").get_children():
		if not door.locked:
			door.free()
	await physics_frame
	var nm := NavigationMesh.new()
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_collision_mask = 1
	nm.cell_size = 0.1
	nm.cell_height = 0.1
	nm.agent_radius = 0.4
	nm.agent_height = 1.9
	nm.agent_max_climb = 0.1
	nm.filter_baking_aabb = AABB(Vector3(-9, -1, -28), Vector3(37, 2.6, 29))
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nm, source, level)
	NavigationServer3D.bake_from_source_geometry_data(nm, source)
	keep_biggest_piece(nm)
	print("polygons ", nm.get_polygon_count(), ", saved: ", ResourceSaver.save(nm, FILE) == OK)
	quit()


# Baking also finds floor she can't get to (table tops, the locked stairs).
# Join all polygons that share a corner into pieces, and keep only the biggest.
func keep_biggest_piece(nm: NavigationMesh) -> void:
	var by_corner := {}
	for i in nm.get_polygon_count():
		for corner in nm.get_polygon(i):
			by_corner.get_or_add(corner, []).append(i)
	var seen := {}
	var biggest: Array = []
	for start in nm.get_polygon_count():
		if seen.has(start):
			continue
		var piece := [start]
		seen[start] = true
		var next := 0
		while next < piece.size():        # the list grows while we go through it
			for corner in nm.get_polygon(piece[next]):
				for other in by_corner[corner]:
					if not seen.has(other):
						seen[other] = true
						piece.append(other)
			next += 1
		if piece.size() > biggest.size():
			biggest = piece
	var keep := biggest.map(func(i): return nm.get_polygon(i))
	nm.clear_polygons()
	for polygon in keep:
		nm.add_polygon(polygon)
