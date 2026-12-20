# gate_slam_scare.gd
# The first scare of the game. You walk in through the open South Iron Gate;
# a few steps later it creaks, then SLAMS shut behind you and stays locked.
# Put this zone across the driveway a little inside the gate.
extends ScareZone

@export var hinge_left: Node3D          # the left gate leaf's hinge
@export var hinge_right: Node3D         # the right gate leaf's hinge
@export var blocker: CollisionShape3D   # invisible wall that closes the gateway
@export var open_angle: float = 100.0   # degrees the leaves stand open
@export var creak_sound: AudioStream = preload("res://assets/audio/sfx/scares/creak.ogg")
@export var slam_sound: AudioStream = preload("res://assets/audio/sfx/scares/gate_slam.ogg")


func _ready() -> void:
	# Start with the gate standing open and the gateway passable.
	hinge_left.rotation.y = deg_to_rad(open_angle)
	hinge_right.rotation.y = -deg_to_rad(open_angle)
	blocker.disabled = true
	super._ready()   # runs ScareZone's _ready (which may call already_done)


func scare(player: Node) -> void:
	var gate_middle := (hinge_left.global_position + hinge_right.global_position) / 2.0 + Vector3(0, 1.2, 0)
	play_sound_at(creak_sound, gate_middle, -4.0)
	# The leaves drift a little first (creak)...
	var tween := create_tween().set_parallel(true)
	tween.tween_property(hinge_left, "rotation:y", deg_to_rad(open_angle - 15), 0.8)
	tween.tween_property(hinge_right, "rotation:y", -deg_to_rad(open_angle - 15), 0.8)
	tween.chain().tween_interval(0.3)
	# ...then swing shut hard and fast.
	tween.chain().tween_property(hinge_left, "rotation:y", 0.0, 0.22).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(hinge_right, "rotation:y", 0.0, 0.22).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(func():
		play_sound_at(slam_sound, gate_middle, 6.0)
		blocker.disabled = false
		if player.has_method("shake"):
			player.shake(0.05, 0.45)
		get_tree().call_group("hud", "show_message", "The gate slammed shut.")
		GameState.report("scare:gate_slam")   # the player reacts (voice line)
	)


func already_done() -> void:
	hinge_left.rotation.y = 0.0
	hinge_right.rotation.y = 0.0
	blocker.disabled = false
