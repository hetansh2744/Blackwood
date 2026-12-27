# nav_region.gd
# Holds the ghost's walkable map of this level, and tells Godot how fine it is.
#
# A navigation mesh is made of small squares ("cells"). Outside, 25 cm cells
# are fine; inside the house we need 10 cm, or the doorways would be too narrow
# for her. The 3D world has one setting for it, so each level sets its own.
extends NavigationRegion3D


func _enter_tree() -> void:
	var map := get_world_3d().navigation_map
	NavigationServer3D.map_set_cell_size(map, navigation_mesh.cell_size)
	NavigationServer3D.map_set_cell_height(map, navigation_mesh.cell_height)
