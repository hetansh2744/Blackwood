# bat.gd
# One bat: makes the wings flap. Where it flies is decided by the swarm
# (bat_swarm_scare.gd). The model, bat.glb, was sculpted for this game.
#
# The wings are built like an arm: "Wing" turns at the shoulder and "Hand" at
# the wrist. The hand follows a moment later, and that small delay is what
# makes it look like skin pushing air instead of a flapping toy.
extends Node3D

## The skin and fur. The colours themselves are painted onto the model.
const SKIN := preload("res://assets/materials/creatures/bat_skin.tres")

@export var flaps_per_second: float = 9.0

@onready var wing_left: Node3D = $Model.find_child("WingL")
@onready var wing_right: Node3D = $Model.find_child("WingR")
@onready var hand_left: Node3D = $Model.find_child("HandL")
@onready var hand_right: Node3D = $Model.find_child("HandR")

var time: float = randf() * TAU      # so they don't all flap together


func _ready() -> void:
	for part in $Model.find_children("*", "MeshInstance3D"):
		if part.name != "Eyes":
			part.material_override = SKIN


func _process(delta: float) -> void:
	time += delta * flaps_per_second * TAU
	var arm := deg_to_rad(8.0 + 48.0 * sin(time))
	var hand := deg_to_rad(42.0 * sin(time - 1.1))
	wing_right.rotation.z = arm
	wing_left.rotation.z = -arm
	hand_right.rotation.z = hand
	hand_left.rotation.z = -hand
