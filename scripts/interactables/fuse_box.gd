# fuse_box.gd
# The Fuse Box in the Caretaker's Shed: Chapter 1's puzzle (design doc:
# opening the panel starts a 90-120 second timer).
# For now it is only a placeholder you can look at. The real puzzle
# (find the fuses, beat the timer) comes with the chapter/objective
# system in Milestone 5.
extends Interactable

@export_multiline var placeholder_message: String = "An old fuse box. The panel is rusted shut."


func interact(_player: Node) -> void:
	get_tree().call_group("hud", "show_message", placeholder_message)
