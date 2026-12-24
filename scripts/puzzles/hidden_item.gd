# hidden_item.gd
# A small helper for puzzles that hide a pickup (the locked box, the loose
# stone in the fountain): hides it and puts it out of reach, or brings it back.
#
# "static" functions belong to the script itself, so any script can call
# HiddenItem.set_reachable(...) without making a node for it.
class_name HiddenItem


static func set_reachable(item: Node3D, on: bool) -> void:
	# The player may have taken it already (then it no longer exists).
	if item == null or not is_instance_valid(item):
		return
	item.visible = on
	item.enabled = on
	# Layer 1 is what the player's look-ray sees. No layer = can't be used.
	item.set_collision_layer_value(1, on)
