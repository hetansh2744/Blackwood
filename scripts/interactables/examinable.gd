# examinable.gd
# An object you can pick up and look at closely: turn it with the mouse
# (or right stick) to find clues, e.g. a date scratched on the back of a
# photograph. Press E again to put it back (or keep it, if take_after_examine).
#
# The object needs a child node called "Model" holding its visible parts.
# Build the Model so its front faces +Z (towards the player when examined).
extends Interactable

@export var item_name: String = "Old Photograph"
@export_multiline var description: String = "A faded family photograph."
@export var examine_scale: float = 2.5    # how big it looks in your hands

@export_group("Keep it?")
@export var take_after_examine: bool = false  # true = goes into the inventory
@export var item_id: String = ""


func get_prompt() -> String:
	return "Examine " + item_name


func interact(player: Node) -> void:
	player.start_examine(self)


# True if you keep it afterwards (the HUD shows "E to keep it").
func keeps_it() -> bool:
	return take_after_examine


# Called by the player when they finish examining.
func on_examine_closed(_player: Node) -> void:
	if take_after_examine and item_id != "":
		GameState.add_item(item_id, item_name)
		get_tree().call_group("hud", "show_message", "Picked up: " + item_name)
		queue_free()
