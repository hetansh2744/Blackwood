# player.gd
# The first-person player: walking, mouse/controller look, sprint with
# stamina, crouch, head-bob, using things (E), examining, reading and hiding.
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

@export_group("Sprint & Stamina")
@export var sprint_speed: float = 4.5
@export var max_stamina: float = 100.0
@export var stamina_drain: float = 20.0       # per second while sprinting (5 s of sprint)
@export var stamina_regen: float = 15.0       # per second while not sprinting
@export var regen_delay: float = 2.5          # seconds of rest before stamina comes back
@export var recover_threshold: float = 30.0   # after running out, wait until this much is back

@export_group("Crouch")
@export var crouch_speed: float = 1.3
@export var stand_height: float = 1.8         # body (capsule) height when standing
@export var crouch_height: float = 1.0        # body height when crouched
@export var stand_eye_height: float = 1.6     # camera height when standing
@export var crouch_eye_height: float = 0.85   # camera height when crouched
@export var crouch_transition_speed: float = 8.0  # how fast the camera moves down/up

@export_group("Head-bob & Controller")
@export var bob_frequency: float = 1.8        # steps per second while walking
@export var bob_amount: float = 0.03          # metres up/down (keep it subtle!)
@export var controller_look_speed: float = 2.5  # radians per second at full stick

# Sent when what we're looking at changes: the prompt text, or "" for nothing.
signal interaction_prompt_changed(text: String)

# Sent when examining an object starts/ends, so the HUD can show its text.
signal examine_started(item_name: String, description: String)
signal examine_ended
# Sent when a note is opened/closed, so the HUD can show the paper.
signal note_opened(title: String, body: String)
signal note_closed
# Sent when you get into / out of a hiding spot (HUD hint, and the ghost later).
signal hiding_changed(is_hidden: bool)

# Sent whenever stamina changes, so a HUD bar can show it later (step 5).
# Fired once per step while walking (footsteps.gd plays the sound).
signal footstep

signal stamina_changed(value: float, max_value: float)

# The Head turns up/down; the whole body turns left/right.
@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var body_shape: CollisionShape3D = $CollisionShape3D
# A RayCast3D is an invisible line that reports if it touches something.
# This one points up from the head to check if there's room to stand up.
@onready var ceiling_check: RayCast3D = $CeilingCheck
# A ray pointing straight out of the camera: whatever it hits is what
# the player is looking at (within arm's reach).
@onready var interact_ray: RayCast3D = $Head/Camera3D/InteractRay

var look_target: Interactable = null   # the usable thing we're looking at
# While examining, the object being looked at closely (null otherwise).
var examining: Node3D = null
var reading: bool = false   # true while a note is open
# The hiding spot we're in, or null. is_hidden is what the ghost will check.
var hiding_spot: Node3D = null
var is_hidden: bool = false
var hide_yaw: float = 0.0   # the direction we face inside the hiding spot
# "Eyes getting used to the dark": while hidden, the room's ambient light is
# slowly turned up a little, then put back when we come out.
var normal_ambient: float = 0.0
var eye_tween: Tween = null
@onready var flashlight: Node3D = $Flashlight
@onready var examine_holder: Node3D = $Head/Camera3D/ExamineHolder
# Small light that shows up the object you're examining. Only on while examining.
@onready var examine_light: OmniLight3D = $Head/Camera3D/ExamineHolder/ExamineLight
var last_prompt: String = ""

var stamina: float = 100.0
var is_exhausted: bool = false   # true after stamina hits 0, until it recovers
var rest_timer: float = 0.0      # counts how long since we last sprinted
var is_crouching: bool = false
var is_sprinting: bool = false
var sprint_toggled: bool = false  # controller: click L3 once to keep sprinting
var bob_time: float = 0.0        # keeps track of where we are in the bob "wave"

# Gravity strength from Project Settings (9.8 by default).
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")


# Camera shake (used by scares): how strong, and how long is left.
var shake_strength: float = 0.0
var shake_time_left: float = 0.0
var is_caught: bool = false            # the ghost has us: no more control
var caught_look_point: Vector3 = Vector3.ZERO   # her face; our eyes are forced onto it


func _ready() -> void:
	# Hide the mouse and lock it to the window so it can turn the camera.
	capture_mouse()
	stamina = max_stamina
	# Groups are tags. Other scripts can find the player with
	# get_tree().get_first_node_in_group("player").
	add_to_group("player")
	# Don't let the look-ray hit our own body.
	interact_ray.add_exception(self)


func capture_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if is_caught:
		return   # no escaping now
	# While examining, the mouse turns the object instead of the camera,
	# and E puts it back.
	# While hiding: E gets out; the mouse can only look around a little.
	if hiding_spot != null:
		if event.is_action_pressed("interact"):
			exit_hiding()
		elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			var sensitivity: float = Settings.mouse_sensitivity
			look(-event.relative.x * sensitivity, -event.relative.y * sensitivity)
			clamp_hidden_look()
		return

	# While reading, only E (close) does anything.
	if reading:
		if event.is_action_pressed("interact"):
			reading = false
			note_closed.emit()
		return

	if examining != null:
		if event is InputEventMouseMotion:
			turn_examined(event.relative * 0.01)
		if event.is_action_pressed("interact"):
			end_examine()
		return

	# Mouse movement turns the camera (only while the mouse is captured).
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		# Settings.mouse_sensitivity is read every time, so changes in the
		# Settings menu apply instantly.
		var sensitivity: float = Settings.mouse_sensitivity
		look(-event.relative.x * sensitivity, -event.relative.y * sensitivity)

	# Press E (or A) to use whatever we're looking at.
	if event.is_action_pressed("interact") and look_target != null:
		look_target.interact(self)

	# Clicking the game window grabs the mouse again (needed in browsers,
	# which only allow it after a click).
	if event is InputEventMouseButton and event.pressed and not get_tree().paused:
		capture_mouse()


# Turn the view: yaw = left/right (whole body), pitch = up/down (head only).
func look(yaw: float, pitch: float) -> void:
	rotate_y(yaw)
	head.rotate_x(pitch)
	var limit := deg_to_rad(max_look_up_down)
	head.rotation.x = clamp(head.rotation.x, -limit, limit)


func _physics_process(delta: float) -> void:
	# Caught by the ghost: we can't move, and our view is dragged onto her face.
	if is_caught:
		var to_face := caught_look_point - camera.global_position
		var flat := Vector2(to_face.x, to_face.z).length()
		rotation.y = lerp_angle(rotation.y, atan2(-to_face.x, -to_face.z), minf(1.0, 14.0 * delta))
		head.rotation.x = lerp_angle(head.rotation.x, atan2(to_face.y, flat), minf(1.0, 14.0 * delta))
		return

	# While hiding we don't move at all (no gravity either: our body's
	# collision is switched off so we fit inside the furniture).
	if hiding_spot != null:
		var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down")
		look(-stick.x * controller_look_speed * delta, -stick.y * controller_look_speed * delta)
		clamp_hidden_look()
		return

	# Stand still while reading a note.
	if reading:
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		return

	# Stand still while examining something (right stick turns the object).
	if examining != null:
		velocity.x = 0.0
		velocity.z = 0.0
		if not is_on_floor():
			velocity.y -= gravity * delta
		move_and_slide()
		var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down")
		turn_examined(stick * 3.0 * delta)
		return

	# _physics_process runs at a fixed rate (60 times a second), which keeps
	# movement smooth and the same speed on every computer.

	# Fall when not standing on something.
	if not is_on_floor():
		velocity.y -= gravity * delta

	# Read WASD / left stick as a 2D direction: x = left/right, y = forward/back.
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	# Turn it into a 3D direction relative to where the player is facing.
	var direction := (transform.basis * Vector3(input.x, 0, input.y)).normalized()

	update_crouch(delta)
	update_sprint(delta, input.length() > 0.1)

	# Pick the speed for what we're doing right now.
	var speed := walk_speed
	if is_crouching:
		speed = crouch_speed
	elif is_sprinting:
		speed = sprint_speed

	# Smoothly speed up / slow down instead of starting and stopping instantly.
	var target := direction * speed
	velocity.x = move_toward(velocity.x, target.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, target.z, acceleration * delta)

	move_and_slide()

	update_controller_look(delta)
	update_head_bob(delta)
	update_look_target()


# Check what the look-ray hits. If it's an enabled Interactable, remember it
# and tell the HUD which prompt to show.
func update_look_target() -> void:
	look_target = null
	var hit = interact_ray.get_collider()
	if hit is Interactable and hit.enabled:
		look_target = hit
	else:
		look_target = low_hiding_place()

	var prompt: String = look_target.get_prompt() if look_target else ""
	if prompt != last_prompt:
		last_prompt = prompt
		interaction_prompt_changed.emit(prompt)


# Low cupboards, beds and desks are below your eyes. In a panic nobody looks
# down first, so we also feel straight ahead and lower, for hiding places only.
# (31 Dec: the playtesters kept missing the prompt during hunts.)
func low_hiding_place() -> Interactable:
	var forward := -global_basis.z
	for down: float in [0.36, 0.7]:           # about 20 and 35 degrees down
		var direction := (forward + Vector3.DOWN * down).normalized()
		var query := PhysicsRayQueryParameters3D.create(camera.global_position,
			camera.global_position + direction * interact_ray.target_position.length(), interact_ray.collision_mask)
		query.exclude = [get_rid()]
		var found := get_world_3d().direct_space_state.intersect_ray(query)
		if not found.is_empty() and found.collider is Interactable and found.collider.enabled and found.collider.has_node("HidePoint"):
			return found.collider
	return null


# The right stick turns the view. The sensitivity setting scales it too
# (0.002 is the default, so default sensitivity = normal speed).
func update_controller_look(delta: float) -> void:
	var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if stick.length() < 0.01:
		return
	var turn_amount := controller_look_speed * (Settings.mouse_sensitivity / 0.002) * delta
	look(-stick.x * turn_amount, -stick.y * turn_amount)


# A gentle up/down bob while moving on the ground, like footsteps.
# It uses a sine wave: sin() smoothly goes up and down between -1 and 1.
func update_head_bob(delta: float) -> void:
	var ground_speed := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and ground_speed > 0.2:
		# Faster movement = faster steps.
		var old_step := floori(bob_time / TAU)
		bob_time += delta * bob_frequency * (ground_speed / walk_speed) * TAU
		# One full bob wave = one step. When we start a new wave, a foot lands.
		if floori(bob_time / TAU) != old_step:
			footstep.emit()
		var amount := bob_amount
		if is_crouching:
			amount *= 0.5  # smaller, quieter steps when crouched
		camera.position.y = sin(bob_time) * amount
		camera.position.x = cos(bob_time * 0.5) * amount * 0.5  # tiny side sway
	else:
		# Ease back to the centre when standing still.
		camera.position = camera.position.lerp(Vector3.ZERO, 10.0 * delta)


# Sprint uses stamina. Running out makes you wait until you've caught
# your breath (recover_threshold) before you can sprint again.
func update_sprint(delta: float, is_moving: bool) -> void:
	# Keyboard: hold Shift (or hold LB on a controller).
	# Controller: click the left stick (L3) once; it keeps sprinting until you
	# stop moving, crouch, or run out of breath.
	if Input.is_action_just_pressed("sprint_toggle"):
		sprint_toggled = not sprint_toggled
	if not is_moving or is_crouching or is_exhausted:
		sprint_toggled = false

	var wants_sprint := (Input.is_action_pressed("sprint") or sprint_toggled) and is_moving and not is_crouching
	var was_sprinting := is_sprinting
	is_sprinting = wants_sprint and not is_exhausted
	if is_sprinting and not was_sprinting:
		print("Sprinting... stamina: ", int(stamina))

	if is_sprinting:
		stamina -= stamina_drain * delta
		rest_timer = 0.0
		if stamina <= 0.0:
			stamina = 0.0
			is_exhausted = true
			print("Out of breath!")
	else:
		rest_timer += delta
		if rest_timer >= regen_delay:
			stamina = min(stamina + stamina_regen * delta, max_stamina)
		if is_exhausted and stamina >= recover_threshold:
			is_exhausted = false
			print("Caught your breath.")

	stamina_changed.emit(stamina, max_stamina)


# Crouch while the crouch button is held. If something is above your head,
# you stay crouched until there's room to stand.
func update_crouch(delta: float) -> void:
	var wants_crouch := Input.is_action_pressed("crouch")
	if wants_crouch:
		is_crouching = true
	elif is_crouching and not ceiling_check.is_colliding():
		is_crouching = false

	# Make the body shorter/taller. The capsule's centre must be half its
	# height above the feet, so the bottom stays on the floor.
	var height := crouch_height if is_crouching else stand_height
	var capsule := body_shape.shape as CapsuleShape3D
	capsule.height = height
	body_shape.position.y = height / 2.0

	# Move the camera smoothly towards the right eye height.
	var eye := crouch_eye_height if is_crouching else stand_eye_height
	head.position.y = lerp(head.position.y, eye, crouch_transition_speed * delta)


# --- Examining ---

# Make a copy of the object's Model and hold it in front of the camera.
# The real object is hidden meanwhile, so it looks like we picked it up.
func start_examine(object: Node3D) -> void:
	var model := object.get_node_or_null("Model")
	if model == null:
		return
	examining = object
	var copy: Node3D = model.duplicate()
	examine_holder.add_child(copy)
	copy.transform = Transform3D.IDENTITY
	copy.scale = Vector3.ONE * object.examine_scale
	examine_holder.rotation = Vector3.ZERO
	examine_light.visible = true
	object.visible = false
	look_target = null
	last_prompt = ""
	interaction_prompt_changed.emit("")
	examine_started.emit(object.item_name, object.description)


func end_examine() -> void:
	for child in examine_holder.get_children():
		if child != examine_light:   # keep the light, remove the copy
			child.queue_free()
	examine_light.visible = false
	var object := examining
	examining = null
	object.visible = true
	examine_ended.emit()
	object.on_examine_closed(self)


# Spin the held object: sideways movement turns it left/right,
# up/down movement tips it forwards/backwards.
func turn_examined(amount: Vector2) -> void:
	examine_holder.rotate(Vector3.UP, amount.x)
	examine_holder.rotate(Vector3.RIGHT, amount.y)


# --- Reading notes ---

func start_reading(title: String, body: String) -> void:
	reading = true
	look_target = null
	last_prompt = ""
	interaction_prompt_changed.emit("")
	note_opened.emit(title, body)


# --- Hiding ---

func enter_hiding(spot: Node3D) -> void:
	hiding_spot = spot
	is_hidden = true
	velocity = Vector3.ZERO
	is_crouching = false
	# Switch off our body's collision so we can fit inside the furniture.
	body_shape.disabled = true
	# The ghost would see a light, so the flashlight goes off.
	flashlight.set_on(false)
	# Put our eyes exactly at the hide point, facing the same way.
	var point: Marker3D = spot.hide_point
	head.position.y = stand_eye_height
	camera.position = Vector3.ZERO
	global_position = point.global_position - Vector3(0, stand_eye_height, 0)
	rotation.y = point.global_rotation.y
	hide_yaw = rotation.y
	head.rotation.x = 0.0
	look_target = null
	last_prompt = ""
	interaction_prompt_changed.emit("")
	hiding_changed.emit(true)
	# Remember how bright the room is now, then fade up to the spot's level.
	var env := get_room_environment()
	if env != null:
		# (If a fade is still running we're mid-change, so keep the old value.)
		if eye_tween == null or not eye_tween.is_running():
			normal_ambient = env.ambient_light_energy
		fade_ambient(env, maxf(normal_ambient, spot.hidden_brightness), 1.5)


func exit_hiding() -> void:
	var point: Marker3D = hiding_spot.exit_point
	global_position = point.global_position
	rotation.y = point.global_rotation.y
	head.rotation.x = 0.0
	body_shape.disabled = false
	hiding_spot = null
	is_hidden = false
	hiding_changed.emit(false)
	# Back to the normal darkness (quickly, like stepping out into the room).
	var env := get_room_environment()
	if env != null:
		fade_ambient(env, normal_ambient, 0.4)


# The Environment holds the room's lighting settings (ambient light, fog...).
# The WorldEnvironment node in the level hands it to the 3D world, so we ask
# the world for it. Returns null if the level has none.
func get_room_environment() -> Environment:
	var world := get_world_3d()
	if world == null:
		return null
	return world.environment


# Smoothly change the ambient light to "target" over "seconds".
func fade_ambient(env: Environment, target: float, seconds: float) -> void:
	if eye_tween != null:
		eye_tween.kill()   # stop a fade that is still running
	eye_tween = create_tween()
	eye_tween.tween_property(env, "ambient_light_energy", target, seconds)


# Keep the view inside the limits set on the hiding spot.
func clamp_hidden_look() -> void:
	var yaw_limit := deg_to_rad(hiding_spot.look_yaw_limit)
	var offset := wrapf(rotation.y - hide_yaw, -PI, PI)
	rotation.y = hide_yaw + clamp(offset, -yaw_limit, yaw_limit)
	var pitch_limit := deg_to_rad(hiding_spot.look_pitch_limit)
	head.rotation.x = clamp(head.rotation.x, -pitch_limit, pitch_limit)


# --- Caught by the ghost ---

# The ghost calls this when she gets you. look_point = her face.
func get_caught(look_point: Vector3) -> void:
	if hiding_spot != null:
		exit_hiding()   # she drags you out of your hiding place
	if examining != null:
		end_examine()
	reading = false
	is_caught = true
	velocity = Vector3.ZERO
	caught_look_point = look_point
	interaction_prompt_changed.emit("")


# --- Camera shake ---

# Shake the view for a moment, e.g. when a gate slams. Camera3D's h_offset
# and v_offset nudge the picture without moving the player or the head-bob.
func shake(strength: float, seconds: float) -> void:
	shake_strength = strength
	shake_time_left = seconds


func _process(delta: float) -> void:
	if shake_time_left > 0.0:
		shake_time_left -= delta
		var s := shake_strength * clampf(shake_time_left * 3.0, 0.0, 1.0)   # fades out
		camera.h_offset = randf_range(-s, s)
		camera.v_offset = randf_range(-s, s)
	elif camera.h_offset != 0.0 or camera.v_offset != 0.0:
		camera.h_offset = 0.0
		camera.v_offset = 0.0
