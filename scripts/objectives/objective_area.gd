# objective_area.gd
# An invisible zone that reports "reached:<this node's name>" the first
# time the player walks into it, e.g. reached:MansionEntrance.
# Give it a CollisionShape3D child to set its size.
#
# required_event: if set, the zone only counts once that event has happened
# (e.g. "opened:FrontDoor"), so standing on the porch in front of a closed
# door doesn't count, but standing there when the door opens does.
extends Area3D

@export var required_event: String = ""


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	if required_event != "":
		GameState.event_reported.connect(_on_event_reported)


func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		try_report()


# The required event just happened: is the player already standing here?
func _on_event_reported(event: String) -> void:
	if event != required_event:
		return
	for body in get_overlapping_bodies():
		if body.is_in_group("player"):
			try_report()


func try_report() -> void:
	var event := "reached:" + name
	if GameState.event_count(event) > 0:
		return
	if required_event != "" and GameState.event_count(required_event) == 0:
		return
	GameState.report(event)
