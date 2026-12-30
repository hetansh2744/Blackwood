# bake_chapter4_navmesh.gd
# Re-makes the ghost's walkable map for the basement. Run it again
# whenever you move walls, doors or furniture in chapter4_basement.tscn.
#
#   Godot_v4.7.2-stable_win64.exe --headless --script res://tools/bake_chapter4_navmesh.gd
#
# Doors that can be opened are taken away first, so her paths go through them
# (she opens them herself). Locked ones stay. A room behind a locked door gets
# its own separate piece of map, and door_link.gd joins it on when you unlock it.
extends SceneTree

const FILE := "res://assets/navigation/chapter4_navmesh.res"


func _init() -> void:
	await process_frame
	var level: Node = load("res://scenes/levels/chapter4_basement.tscn").instantiate()
	root.add_child(level)
	for i in 5: await physics_frame
	level.get_node("Player").free()
	level.get_node("Flood/TooDeep").free()      # the deep water only stops the player
	# The same in the cistern, and the raft moves (RaftLink leads over it).
	level.get_node("CisternWater").free()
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
	nm.filter_baking_aabb = AABB(Vector3(-26, -1.5, -80), Vector3(54, 3.0, 81))
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nm, source, level)
	NavigationServer3D.bake_from_source_geometry_data(nm, source)
	# The spots on both sides of every locked door (see door_link.gd).
	var link_ends: Array[Vector3] = []
	for link in (level.get_node("DoorLinks").get_children() if level.has_node("DoorLinks") else []):
		link_ends.append(link.start_position)
		link_ends.append(link.end_position)
	keep_real_floor(nm, link_ends)
	print("polygons ", nm.get_polygon_count(), ", saved: ", ResourceSaver.save(nm, FILE) == OK)
	quit()


# Baking also finds floor she can't get to (table tops, shelves).
# Join all polygons that share a corner into pieces. Keep the biggest one, and
# the pieces that a door link leads to.
func keep_real_floor(nm: NavigationMesh, link_ends: Array[Vector3]) -> void:
	var by_corner := {}
	for i in nm.get_polygon_count():
		for corner in nm.get_polygon(i):
			by_corner.get_or_add(corner, []).append(i)
	var seen := {}
	var pieces: Array[Array] = []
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
		pieces.append(piece)
	pieces.sort_custom(func(a, b): return a.size() > b.size())
	var corners := nm.get_vertices()
	var keep := []
	for piece in pieces:
		if piece == pieces[0] or touches(nm, piece, corners, link_ends):
			for i in piece:
				keep.append(nm.get_polygon(i))
	nm.clear_polygons()
	for polygon in keep:
		nm.add_polygon(polygon)


# Is one of the spots on this piece (or within 40 cm of it)?
func touches(nm: NavigationMesh, piece: Array, corners: PackedVector3Array, spots: Array[Vector3]) -> bool:
	for i in piece:
		var polygon := nm.get_polygon(i)
		var area := AABB(corners[polygon[0]], Vector3.ZERO)
		for corner in polygon:
			area = area.expand(corners[corner])
		for spot in spots:
			if area.grow(0.4).has_point(spot):
				return true
	return false
