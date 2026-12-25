# explore_area.gd
# "Go and look in this room." The first time the player walks in, it reports
# an event, e.g. "explored:east_wing". Put one in each of 7 rooms, and an
# objective that waits for 7 of them becomes "Search the East Wing (3/7)".
#
# It's also something the hint system can point at: on Easy, the arrow leads
# to the nearest room you haven't been in yet (see hints.gd).
extends Area3D

@export var event: String = "explored:east_wing"

## The hint system reads these two, just like on an Interactable.
var enabled: bool = true
var hint_area: String = ""


func _ready() -> void:
	add_to_group("hint_target")
	enabled = not GameState.is_done(save_id())
	body_entered.connect(_on_body_entered)


func save_id() -> String:
	return str(get_path())


func hint_events() -> Array[String]:
	return [event]


func _on_body_entered(body: Node) -> void:
	if enabled and body.is_in_group("player"):
		enabled = false
		GameState.mark_done(save_id())
		GameState.report(event)
