# item_pickup.gd
# A key or key item lying in the world. Look at it and press E to put it in
# your inventory. Set item_id and item_name in the Inspector for each one,
# e.g. item_id = "shed_key", item_name = "Shed Key".
extends Interactable

@export var item_id: String = "test_key"
@export var item_name: String = "Old Brass Key"
## The event reported for objectives when picked up. Empty = "picked:<item_id>".
## (The 3 fuses have item_id fuse_1/2/3 but all report "picked:fuse".)
@export var objective_event: String = ""


func _ready() -> void:
	# Already picked up in this save? Then it shouldn't be lying here.
	if GameState.is_done(save_id()):
		queue_free()


func hint_events() -> Array[String]:
	return [objective_event if objective_event != "" else "picked:" + item_id]


func get_prompt() -> String:
	return "Pick up " + item_name


func interact(_player: Node) -> void:
	GameState.add_item(item_id, item_name)
	GameState.mark_done(save_id())
	get_tree().call_group("hud", "show_message", "Picked up: " + item_name)
	GameState.report(objective_event if objective_event != "" else "picked:" + item_id)
	queue_free()
