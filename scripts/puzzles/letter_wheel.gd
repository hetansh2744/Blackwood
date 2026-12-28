# letter_wheel.gd
# One brass wheel with letters on the drawer in the Study. E turns it to the
# next letter. letter_drawer.gd makes four of these.
extends "res://scripts/puzzles/number_dial.gd"

const LETTERS := "ADEINRTW"       # only these eight, so it doesn't take 26 turns


func _ready() -> void:
	super()
	scale = Vector3.ONE * 1.1


func letter() -> String:
	return LETTERS[number]


func get_prompt() -> String:
	return "Turn the %s letter (now %s)" % [place_name, letter()]


func interact(_player: Node) -> void:
	number = (number + 1) % LETTERS.length()
	click.play()
	show_number()


func show_number() -> void:
	digit.text = letter()
