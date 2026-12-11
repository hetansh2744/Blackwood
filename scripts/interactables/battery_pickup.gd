# battery_pickup.gd
# A flashlight battery lying on the floor. Walk into it to pick it up.
# (In Milestone 3 this becomes "look at it and press E".)
#
# New concept: an Area3D detects when bodies enter its shape, without
# blocking them. "body_entered" is the signal it sends.
extends Area3D

@export var charge: float = 100.0  # a spare battery: refills the flashlight completely


# Sent when any battery is picked up, so the HUD counter can update.
signal picked_up


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	# The HUD counts everything in this group to show "Batteries 0/1".
	add_to_group("battery_pickup")


func _process(delta: float) -> void:
	# Slowly spin so it catches the player's eye in the flashlight.
	rotate_y(1.5 * delta)


func _on_body_entered(body: Node3D) -> void:
	if not body.is_in_group("player"):
		return
	var flashlight = body.get_node_or_null("Flashlight")
	if flashlight and flashlight.add_battery(charge):
		print("Picked up a spare battery!")
		picked_up.emit()
		queue_free()  # remove the battery from the world
