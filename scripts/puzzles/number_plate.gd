# number_plate.gd
# A small brass plate with a number cut into it: a clue for a locked box.
# Reading one shows the number, writes it in the journal (Notes page), and
# counts for the "find the numbers" objective.
extends Interactable

@export var number: int = 0
## Where it is, for the message and the journal, e.g. "by the gate".
@export var place: String = "by the gate"
## The event reported for objectives, once per plate.
@export var clue_event: String = "clue:box_code"

## Lets the hint system make it glint like a pickup (see hints.gd).
var item_id: String = "number_plate"


func _ready() -> void:
	$Number.text = str(number)


func hint_events() -> Array[String]:
	# Once you've read it, stop pointing here.
	if GameState.is_done(save_id()):
		return []
	return [clue_event]


func get_prompt() -> String:
	return "Read the brass plate"


func interact(_player: Node) -> void:
	get_tree().call_group("hud", "show_message", "A number is cut into the brass: %d" % number)
	if GameState.is_done(save_id()):
		return
	GameState.mark_done(save_id())
	GameState.read_note("plate_" + place, "Brass plate " + place, "A single number, cut deep into the brass:\n\n        %d" % number)
	GameState.report(clue_event)
