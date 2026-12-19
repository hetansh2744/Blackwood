# objective_area.gd
# An invisible zone that reports "reached:<this node's name>" the first
# time the player walks into it, e.g. reached:MansionEntrance.
# Give it a CollisionShape3D child to set its size.
extends Area3D


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node) -> void:
	var event := "reached:" + name
	if body.is_in_group("player") and GameState.event_count(event) == 0:
		GameState.report(event)
