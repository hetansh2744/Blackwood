# crest_seal.gd
# The iron gate across the Central Staircase. It has three hollows, one for
# each crest hidden in the East Wing. For now it only tells you that; putting
# the crests in comes with the Chapter 2 puzzles.
extends Interactable

const LOCKED_SOUND := preload("res://assets/audio/sfx/objects/door_locked.ogg")

@export_multiline var locked_message: String = "Three hollows in the iron, each a different shape. Something fits in them."


func hint_events() -> Array[String]:
	return ["tried_locked:" + name]


func get_prompt() -> String:
	return "Examine the sealed gate"


func interact(_player: Node) -> void:
	WorldSound.play(self, LOCKED_SOUND, -8.0, 0.8)
	get_tree().call_group("hud", "show_message", locked_message, 4.0)
	GameState.report("tried_locked:" + name)
