# hiding_spot.gd
# A place to hide from the ghost: a wardrobe, a locker, under a bed...
# Press E to get in, E again to get out.
#
# The scene needs two Marker3D children:
#   HidePoint - where your EYES go while hidden, facing the way you look out
#   ExitPoint - where you stand when you come out (on the floor, outside)
#
# A Marker3D is an invisible point in the scene, handy for marking positions.
extends Interactable

@export var hide_prompt: String = "Hide in wardrobe"
# How far you can turn your head while hidden (degrees left/right, up/down).
@export var look_yaw_limit: float = 35.0
@export var look_pitch_limit: float = 20.0
# How bright the room gets while you're hidden here (your eyes "adjust").
# The normal room is 0.03 (3%). Change this if it's too hard to see out.
@export var hidden_brightness: float = 0.10

@onready var hide_point: Marker3D = $HidePoint
@onready var exit_point: Marker3D = $ExitPoint


func get_prompt() -> String:
	return hide_prompt


func interact(player: Node) -> void:
	player.enter_hiding(self)
