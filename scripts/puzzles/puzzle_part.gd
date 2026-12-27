# puzzle_part.gd
# One small usable part of a bigger puzzle: a clock hand, a bell, a lid.
# It does nothing by itself. It only tells the puzzle "I was used", with a
# signal, and the puzzle decides what happens.
class_name PuzzlePart
extends Interactable

## Sent when the player presses E on this part.
signal used

## The objective events this part helps with, filled in by the puzzle.
var hints: Array[String] = []


# Makes a part with a box-shaped "press here" area. "static" means you can
# call it without having a part yet: PuzzlePart.make("Pull", Vector3(...)).
static func make(prompt: String, size: Vector3) -> PuzzlePart:
	# Interactable can sit on any kind of body, so we make a StaticBody3D (a
	# solid thing that never moves) and put this script on it.
	var body := StaticBody3D.new()
	body.set_script(load("res://scripts/puzzles/puzzle_part.gd"))
	var part := body as Node as PuzzlePart
	part.prompt_text = prompt
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	part.add_child(shape)
	return part


func hint_events() -> Array[String]:
	return hints


func interact(_player: Node) -> void:
	used.emit()


# Off = the player's look goes straight through it.
func set_usable(on: bool) -> void:
	enabled = on
	set_collision_layer_value(1, on)
