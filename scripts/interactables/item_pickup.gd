# item_pickup.gd
# A key or key item lying in the world. Look at it and press E to put it in
# your inventory. Set item_id and item_name in the Inspector for each one,
# e.g. item_id = "shed_key", item_name = "Shed Key".
extends Interactable

@export var item_id: String = "test_key"
@export var item_name: String = "Old Brass Key"


func get_prompt() -> String:
	return "Pick up " + item_name


func interact(_player: Node) -> void:
	GameState.add_item(item_id, item_name)
	get_tree().call_group("hud", "show_message", "Picked up: " + item_name)
	queue_free()
