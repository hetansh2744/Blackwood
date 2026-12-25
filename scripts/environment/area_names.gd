# area_names.gd
# Tells the HUD what each part of an open level is called (see place_name.gd).
# Each area is a box with a name. If two boxes overlap, the FIRST one in the
# list wins, so put small places (the shed) before big ones (the grounds).
#
# New concept: an AABB is a simple box: the position of one corner, plus a size.
# (Inside the mansion house_rooms.gd does this job, because it already knows
# where every room is.)
extends Node

@export var names: PackedStringArray = []
@export var boxes: Array[AABB] = []      # box number 1 belongs to name number 1, and so on


func _ready() -> void:
	add_to_group("place_names")


## The name of the place at this point, or "" if it has none.
func place_name_at(point: Vector3) -> String:
	for i in mini(names.size(), boxes.size()):
		if boxes[i].has_point(point):
			return names[i]
	return ""
