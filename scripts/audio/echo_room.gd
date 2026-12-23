# echo_room.gd
# Put this on an Area3D that fills a room. While the player is inside, every
# sound in the world gets that room's echo (room_sound.gd on the Player does
# the actual work). Each room can sound different.
extends Area3D

@export_range(0.0, 1.0) var echo_amount: float = 0.2   # how loud the echo is
@export_range(0.0, 1.0) var room_size: float = 0.4     # bigger = longer echo
@export_range(0.0, 1.0) var softness: float = 0.5      # wood and cloth soak up echo, stone and glass don't


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		body.get_node("RoomSound").enter_room(self)


func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		body.get_node("RoomSound").leave_room(self)
