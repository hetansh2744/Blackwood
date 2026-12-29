# sewn_boy.gd
# The thing Augusta made: a boy-sized figure of sacking and straw, with a wax
# face, her own hair sewn on, and Edmund's old school clothes.
#
# It is built like a puppet. Every part hangs on a Node3D that sits in a joint
# (shoulder, elbow, hip, knee, neck). Turn the joint and everything below it
# moves along. So a "pose" is just a list of how far each joint is turned.
#
# It never moves by itself. The candles in the chapel will change its pose,
# and only while you aren't looking.
extends Node3D

## Degrees (x, y, z) for each joint. Parts not named here stay straight.
const POSES := {
	"sit": {
		"Neck": Vector3(9, 0, 13),
		"ShoulderL": Vector3(-24, 0, 11), "ElbowL": Vector3(-52, 0, -8),
		"ShoulderR": Vector3(-18, 0, -9), "ElbowR": Vector3(-60, 0, 6),
		"HipL": Vector3(-84, 0, 9), "KneeL": Vector3(80, 0, 0),
		"HipR": Vector3(-86, 0, -7), "KneeR": Vector3(88, 0, 0),
	},
	"stand": {
		"Neck": Vector3(4, 0, 24),
		"ShoulderL": Vector3(3, 0, 9), "ElbowL": Vector3(-10, 0, 0),
		"ShoulderR": Vector3(-4, 0, -7), "ElbowR": Vector3(-6, 0, 0),
		"HipL": Vector3(-3, 0, 3), "KneeL": Vector3(7, 0, 0),
		"HipR": Vector3(2, 0, -3), "KneeR": Vector3(3, 0, 0),
	},
	"reach": {
		"Neck": Vector3(-14, 0, -9),
		"ShoulderL": Vector3(-88, 0, 4), "ElbowL": Vector3(-12, 0, 0),
		"ShoulderR": Vector3(-80, 0, -8), "ElbowR": Vector3(-20, 0, 0),
		"HipL": Vector3(-12, 0, 3), "KneeL": Vector3(14, 0, 0),
		"HipR": Vector3(8, 0, -3), "KneeR": Vector3(6, 0, 0),
	},
}

@export_enum("sit", "stand", "reach") var pose: String = "sit"
## The stitches have torn and the mouth hangs open.
@export var mouth_torn: bool = false


func _ready() -> void:
	set_pose(pose)
	tear_mouth(mouth_torn)


func set_pose(new_pose: String) -> void:
	pose = new_pose
	for joint in $Hips.find_children("*", "Node3D", true, false):
		var turn: Vector3 = POSES[pose].get(str(joint.name), Vector3.ZERO)
		if not joint is MeshInstance3D:
			joint.rotation_degrees = turn


## Turns only the head, in degrees: up/down, left/right, tilt.
func turn_head(turn: Vector3) -> void:
	$Hips/Neck.rotation_degrees = turn


func tear_mouth(torn: bool) -> void:
	mouth_torn = torn
	$Hips/Neck/Face.visible = not torn
	$Hips/Neck/Stitches.visible = not torn
	$Hips/Neck/FaceTorn.visible = torn
