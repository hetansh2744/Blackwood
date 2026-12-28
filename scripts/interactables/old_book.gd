# old_book.gd
# An ordinary book lying around. You can look at it, but it's only a book.
# (Hetansh, 28 Dec: books on the floor look like you should be able to use them.)
extends Interactable

@export var message: String = "Water has ruined the pages."


func get_prompt() -> String:
	return "Look at the old book"


func interact(_player: Node) -> void:
	WorldSound.play(self, preload("res://assets/audio/sfx/objects/paper.ogg"), -12.0)
	get_tree().call_group("hud", "show_message", message, 3.5)
