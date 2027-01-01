# sheet_watchers.gd
# The sheets standing around the attic's Ritual Room. They look like people,
# but there is nothing under them, only cloth.
#
# When you come in, they all face the door in the middle. Once you've been near
# that door, they turn to face YOU, but only the ones you're not looking at.
# You never see one move. You only notice that they did.
#
# Put the sheets below this node. They look along their own +Z.
extends Node3D

@export var door: Node3D                   # the door that stands on its own
@export var starts_within: float = 4.5     # metres from the door

var awake: bool = false


func _physics_process(_delta: float) -> void:
	var player: Node3D = get_tree().get_first_node_in_group("player")
	if player == null or not is_visible_in_tree():
		return
	if not awake:
		awake = player.global_position.distance_to(door.global_position) < starts_within
		return
	# Too far away: you've left the room, so leave them as they are.
	if player.global_position.distance_to(door.global_position) > 9.0:
		return
	var camera := get_viewport().get_camera_3d()
	for sheet: Node3D in get_children():
		if can_be_seen(camera, sheet):
			continue
		var to_player := player.global_position - sheet.global_position
		sheet.global_rotation.y = atan2(to_player.x, to_player.z)


# Is any part of this sheet on your screen? We look at its feet, its middle and
# its head, a little to the left and right too.
func can_be_seen(camera: Camera3D, sheet: Node3D) -> bool:
	var side := camera.global_transform.basis.x * 0.45
	for height: float in [0.1, 0.9, 1.75]:
		var point := sheet.global_position + Vector3.UP * height
		for shift: Vector3 in [-side, Vector3.ZERO, side]:
			if camera.is_position_in_frustum(point + shift):
				return true
	return false
