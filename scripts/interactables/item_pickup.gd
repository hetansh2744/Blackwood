# item_pickup.gd
# A key or key item lying in the world. Look at it and press E to put it in
# your inventory. Set item_id and item_name in the Inspector for each one,
# e.g. item_id = "shed_key", item_name = "Shed Key".
extends Interactable

const KEY_SOUND := preload("res://assets/audio/sfx/objects/keys.ogg")
const CLICK_SOUND := preload("res://assets/audio/sfx/objects/flashlight_click.ogg")   # a small clink for fuses and the like

@export var item_id: String = "test_key"
@export var item_name: String = "Old Brass Key"
## The event reported for objectives when picked up. Empty = "picked:<item_id>".
## (The 3 fuses have item_id fuse_1/2/3 but all report "picked:fuse".)
@export var objective_event: String = ""
## Another event this helps with, so the hints point here then too, e.g. the
## clock key helps with "picked:crest". Usually empty.
@export var also_helps: String = ""


func _ready() -> void:
	# Already picked up in this save? Then it shouldn't be lying here.
	if GameState.is_done(save_id()):
		queue_free()


func hint_events() -> Array[String]:
	var events: Array[String] = [objective_event if objective_event != "" else "picked:" + item_id]
	if also_helps != "":
		events.append(also_helps)
	return events


func get_prompt() -> String:
	return "Pick up " + item_name


func interact(_player: Node) -> void:
	if "key" in item_id:
		WorldSound.play(self, KEY_SOUND, -6.0)
	else:
		WorldSound.play(self, CLICK_SOUND, -8.0, 0.7)
	GameState.add_item(item_id, item_name)
	GameState.mark_done(save_id())
	get_tree().call_group("hud", "show_message", "Picked up: " + item_name)
	GameState.report(objective_event if objective_event != "" else "picked:" + item_id)
	queue_free()
