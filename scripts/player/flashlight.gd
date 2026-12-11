# flashlight.gd
# The player's flashlight: a cool-white SpotLight3D with real-time shadows.
# Press F (or Y on a controller) to switch it on/off.
#
# The light follows the camera with a tiny delay, so it sways a little
# when you turn, like a torch held in your hand. Battery comes in step 5.
extends Node3D

# Sent when the light is switched on or off (for sounds/HUD later).
signal toggled(is_on: bool)

@export var follow_speed: float = 14.0   # higher = follows the camera more tightly
@export var hand_offset: Vector3 = Vector3(0.2, -0.2, -0.1)  # right, down, forward of the eye

@onready var light: SpotLight3D = $SpotLight3D

# The camera we follow. The Player scene sets this up through the path below.
@export var follow_target: Node3D

var is_on: bool = true


func _ready() -> void:
	# top_level = true means this node ignores its parent's movement, so we
	# can move it ourselves with a slight lag (the "sway").
	top_level = true
	light.visible = is_on
	if follow_target:
		global_transform = follow_target.global_transform


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("flashlight"):
		set_on(not is_on)


func set_on(value: bool) -> void:
	is_on = value
	light.visible = is_on
	toggled.emit(is_on)


func _process(delta: float) -> void:
	if follow_target == null:
		return
	var target := follow_target.global_transform
	# Position: stick to the hand position right away (no lag, or it would
	# drift away from the player when walking).
	global_position = target.origin + target.basis * hand_offset
	# Rotation: slerp ("spherical lerp") turns smoothly towards the camera's
	# direction, a bit behind it, which gives the hand-held sway.
	var weight: float = clamp(follow_speed * delta, 0.0, 1.0)
	global_basis = global_basis.slerp(target.basis.orthonormalized(), weight).orthonormalized()
