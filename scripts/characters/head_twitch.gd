# head_twitch.gd
# The creepy head-snap from Hetansh's reference video: every few seconds
# her head jerks sideways at an unnatural angle, holds, then snaps back.
#
# New concept: a SkeletonModifier3D runs AFTER the animation has posed the
# skeleton, so it can bend a bone on top of whatever animation is playing.
# It must be a child of the Skeleton3D.
extends SkeletonModifier3D

@export var bone_name: String = "Head"
@export var min_wait: float = 2.5           # seconds between twitches
@export var max_wait: float = 6.0
@export var max_angle_degrees: float = 55.0  # how far the head snaps

var timer: float = 3.0
var hold: float = 0.0
var target := Quaternion.IDENTITY
var current := Quaternion.IDENTITY


func _process(delta: float) -> void:
	timer -= delta
	if timer <= 0.0:
		# Pick a new twisted angle: mostly a sideways tilt, a little turn.
		var tilt := deg_to_rad(randf_range(-max_angle_degrees, max_angle_degrees))
		var turn := deg_to_rad(randf_range(-25.0, 25.0))
		target = Quaternion(Vector3.FORWARD, tilt) * Quaternion(Vector3.UP, turn)
		hold = randf_range(0.3, 1.2)
		timer = randf_range(min_wait, max_wait)
	if hold > 0.0:
		hold -= delta
		current = current.slerp(target, min(1.0, delta * 30.0))   # fast snap
	else:
		current = current.slerp(Quaternion.IDENTITY, min(1.0, delta * 6.0))  # slower return


func _process_modification() -> void:
	var skeleton := get_skeleton()
	if skeleton == null:
		return
	var bone := skeleton.find_bone(bone_name)
	if bone < 0:
		return
	var pose := skeleton.get_bone_pose_rotation(bone)
	skeleton.set_bone_pose_rotation(bone, pose * current)
