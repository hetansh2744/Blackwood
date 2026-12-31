# battery_pickup.gd
# A spare flashlight battery. Look at it and press E to pick it up.
# It refills the flashlight completely.
extends Interactable

const CLICK_SOUND := preload("res://assets/audio/sfx/objects/flashlight_click.ogg")

# Sent when this battery is picked up, so the HUD counter can update.
signal picked_up

@export var charge: float = 100.0  # a spare battery: refills the flashlight completely


func _ready() -> void:
	prompt_text = "Pick up spare battery"
	# The HUD counts everything in this group to show "Spare batteries 0/1".
	add_to_group("battery_pickup")
	# Already picked up in this save? Then hide it and switch it off.
	# (We keep the node, so the HUD can still count it as "found".)
	if GameState.is_done(save_id()):
		visible = false
		enabled = false
		collision_layer = 0        # the look-ray can't see it any more
		set_process(false)         # stop spinning


func _process(delta: float) -> void:
	# Slowly spin so it catches the player's eye in the flashlight.
	rotate_y(1.5 * delta)


func interact(player: Node) -> void:
	var flashlight = player.get_node_or_null("Flashlight")
	if flashlight == null:
		return
	if flashlight.add_battery(charge):
		# call_group() calls a function on every node in a group. The HUD is
		# in the "hud" group, so this shows a short message on screen.
		get_tree().call_group("hud", "show_message", "Picked up a spare battery.")
		WorldSound.play(self, CLICK_SOUND, -6.0, 0.8)
		GameState.mark_done(save_id())
		picked_up.emit()
		queue_free()  # remove the battery from the world
	else:
		get_tree().call_group("hud", "show_message", "Your flashlight is still nearly full, and you can't carry a spare. Remember where this is.")
