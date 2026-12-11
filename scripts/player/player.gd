# player.gd
# The first-person player: walking and mouse-look (Milestone 2, step 1).
# Sprint, crouch, head-bob and the flashlight are added in the next steps.
#
# New concept: CharacterBody3D is a physics body that YOU move with code
# (unlike a RigidBody3D, which physics pushes around). move_and_slide()
# moves it and makes it slide along walls instead of going through them.
extends CharacterBody3D

# @export makes a variable show up in the Inspector, so you can tweak it
# in Godot without opening this script.
@export var walk_speed: float = 2.5      # metres per second (slow, careful horror pace)
@export var acceleration: float = 10.0   # how quickly we reach full speed
@export var max_look_up_down: float = 80.0  # degrees, so you can't flip upside down

# The Head turns up/down; the whole body turns left/right.
@onready var head: Node3D = $Head

# Gravity strength from Project Settings (9.8 by default).
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")


func _ready() -> void:
	# Hide the mouse and lock it to the window so it can turn the camera.
	capture_mouse()


func capture_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	# Mouse movement turns the camera (only while the mouse is captured).
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var sensitivity: float = Settings.mouse_sensitivity
		rotate_y(-event.relative.x * sensitivity)       # left/right: turn the body
		head.rotate_x(-event.relative.y * sensitivity)  # up/down: tilt the head
		var limit := deg_to_rad(max_look_up_down)
		head.rotation.x = clamp(head.rotation.x, -limit, limit)

	# Clicking the game window grabs the mouse again (needed in browsers,
	# which only allow it after a click).
	if event is InputEventMouseButton and event.pressed and not get_tree().paused:
		capture_mouse()


func _physics_process(delta: float) -> void:
	# _physics_process runs at a fixed rate (60 times a second), which keeps
	# movement smooth and the same speed on every computer.

	# Fall when not standing on something.
	if not is_on_floor():
		velocity.y -= gravity * delta

	# Read WASD / left stick as a 2D direction: x = left/right, y = forward/back.
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	# Turn it into a 3D direction relative to where the player is facing.
	var direction := (transform.basis * Vector3(input.x, 0, input.y)).normalized()

	# Smoothly speed up / slow down instead of starting and stopping instantly.
	var target := direction * walk_speed
	velocity.x = move_toward(velocity.x, target.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, target.z, acceleration * delta)

	move_and_slide()
