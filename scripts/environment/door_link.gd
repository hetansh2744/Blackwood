# door_link.gd
# The ghost's map has a wall where a locked door is. This link is a little
# bridge through that doorway, switched on when YOU unlock the door, so from
# then on she can use it too. Until then she leaves that room alone.
#
# New concept: a NavigationLink3D joins two spots on the walkable map that
# don't touch each other.
extends NavigationLink3D

@export var door: Node3D
## Places she visits behind this door. They wait here until it's unlocked.
@export var patrol_points: Array[Node3D] = []

var patrol: Node = null


func _ready() -> void:
	enabled = false
	if not patrol_points.is_empty():
		patrol = patrol_points[0].get_parent()
	if door.locked:
		for point in patrol_points:
			point.reparent.call_deferred(self)
		GameState.event_reported.connect(_on_event_reported)
	else:
		enabled = true


# Any event may have unlocked it, so just look at the door again.
func _on_event_reported(_event: String) -> void:
	if not is_inside_tree():
		return                            # this level is just being closed
	await get_tree().process_frame
	if enabled or door.locked:
		return
	enabled = true
	for point in patrol_points:
		point.reparent(patrol)
