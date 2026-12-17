# bake_chapter1_navmesh.gd
# Re-makes the ghost's walkable map (navigation mesh) for Chapter 1.
# Run it again whenever you move walls, trees, logs or buildings in the
# yard, or the ghost will walk through the new things / around old ones.
#
# How to run (from a terminal in the project folder):
#   Godot_v4.7.2-stable_win64.exe --headless --script res://tools/bake_chapter1_navmesh.gd
#
# New concept: a NAVIGATION MESH is a flat map of everywhere a character
# can walk. A NavigationAgent3D uses it to find paths around obstacles.
extends SceneTree
func _init():
	await process_frame
	var lvl = load("res://scenes/levels/chapter1_grounds.tscn").instantiate()
	root.add_child(lvl)
	for i in 5: await physics_frame   # let trees/fence build their collision
	lvl.get_node("Player").queue_free()
	await process_frame
	var nm := NavigationMesh.new()
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_collision_mask = 1
	nm.cell_size = 0.25
	nm.cell_height = 0.25   # must match the project default (Navigation > 3D > cell height)
	nm.agent_radius = 0.45
	nm.agent_height = 1.9
	nm.agent_max_climb = 0.15   # she can't step onto stumps or logs
	nm.agent_max_slope = 40.0
	nm.filter_baking_aabb = AABB(Vector3(-42, -1, -50), Vector3(84, 2.5, 110))
	var src := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nm, src, lvl)
	NavigationServer3D.bake_from_source_geometry_data(nm, src)
	print("polygons ", nm.get_polygon_count(), " verts ", nm.vertices.size())
	print("save ", ResourceSaver.save(nm, "res://assets/navigation/chapter1_navmesh.res"))
	quit()
