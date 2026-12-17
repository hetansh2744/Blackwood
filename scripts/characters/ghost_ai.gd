# ghost_ai.gd
# The ghost's BRAIN (Milestone 4).
# Step 1: she wanders the grounds. She walks from one patrol point to
# another, stops at each one for a few seconds (standing dead still, head
# twitching), then picks another.
# Step 2: her senses (the child "Senses", ghost_senses.gd) tell her when
# she sees or hears you. If she SEES you she stops and stares, then comes
# towards you. If she HEARS you she walks over to where the sound was and
# looks around. If she finds nothing, she goes back to wandering.
# (Real hunting and catching you come in steps 3 and 4.)
#
# Her body (model + animations) is the child "Body" (ghost.tscn).
# NavigationAgent3D finds a path around trees, logs and buildings using the
# level's navigation mesh (the NavigationRegion3D in the level).
class_name GhostAI
extends CharacterBody3D

enum State {
	IDLE,         # standing still at a patrol point
	WALK,         # walking to a patrol point
	WATCH,        # she can see you: frozen, staring
	INVESTIGATE,  # walking to where she last saw or heard you
	LOOK_AROUND,  # got there, slowly turning, searching
}

## A Node3D in the level whose Marker3D children are the places she visits.
@export var patrol_points: Node3D
@export var walk_speed: float = 1.1          # metres per second: slow and creepy
@export var turn_speed: float = 4.0          # how fast she turns to face where she's going
@export var min_pause: float = 3.0           # seconds she stands still at a point
@export var max_pause: float = 8.0
@export var investigate_speed: float = 1.7    # a bit faster when she's curious
@export var stare_time: float = 2.0           # seconds she stares before coming for you
@export var look_around_time: float = 6.0     # seconds she searches where the sound was

@onready var body: Node3D = $Body
@onready var agent: NavigationAgent3D = $NavigationAgent3D
@onready var senses: Node3D = $Senses
@onready var debug_label: Label3D = $DebugLabel

var state: State = State.IDLE
var pause_left: float = 2.0
var last_point: Node3D = null
var stuck_time: float = 0.0   # how long she's been walking without getting anywhere
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var target_position: Vector3 = Vector3.ZERO   # where she last saw or heard you
var state_time: float = 0.0   # seconds spent in the current state


func _ready() -> void:
	add_to_group("ghost")
	body.play("idle")
	# Signals: the senses node "calls out", and these functions answer.
	senses.player_seen.connect(_on_player_seen)
	senses.noise_heard.connect(_on_noise_heard)


func _physics_process(delta: float) -> void:
	# Fall onto the ground if she's in the air.
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0

	state_time += delta
	match state:
		State.IDLE:
			stop_moving()
			pause_left -= delta
			if pause_left <= 0.0:
				go_to_next_point()
		State.WALK:
			if agent.is_navigation_finished():
				stand_still()
			else:
				walk_along_path(walk_speed, delta)
		State.WATCH:
			stop_moving()
			face(target_position - global_position, delta)
			if senses.time_since_seen > 1.0:
				# You slipped out of sight: go and look where you were.
				investigate(target_position)
			elif state_time > stare_time:
				# She's stared long enough. Now she comes for you.
				investigate(target_position)
		State.INVESTIGATE:
			if agent.is_navigation_finished():
				change_state(State.LOOK_AROUND)
				body.play("idle", 0.5)
			else:
				walk_along_path(investigate_speed, delta)
		State.LOOK_AROUND:
			stop_moving()
			rotation.y += 0.6 * delta   # slowly turn, scanning the dark
			if state_time > look_around_time:
				stand_still()   # nothing here; back to wandering
	update_debug_label()
	var before := global_position
	move_and_slide()
	# Safety net: if something blocks her for 2 seconds, give up on that
	# point and pick another, so she never stands walking into a stump.
	var moving := state == State.WALK or state == State.INVESTIGATE
	if moving and before.distance_to(global_position) < walk_speed * delta * 0.25:
		stuck_time += delta
		if stuck_time > 2.0:
			stuck_time = 0.0
			go_to_next_point()
	else:
		stuck_time = 0.0


# Follow the NavigationAgent's path at the given speed.
func walk_along_path(speed: float, delta: float) -> void:
	var next := agent.get_next_path_position()
	var direction := next - global_position
	direction.y = 0.0
	direction = direction.normalized()
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	face(direction, delta)


func stop_moving() -> void:
	velocity.x = 0.0
	velocity.z = 0.0


func change_state(new_state: State) -> void:
	state = new_state
	state_time = 0.0


# --- What she does when her senses report something ---

func _on_player_seen(player_position: Vector3) -> void:
	target_position = player_position
	if state == State.INVESTIGATE:
		agent.target_position = player_position   # keep heading to where you are now
	elif state != State.WATCH:
		change_state(State.WATCH)   # freeze and stare
		body.play("idle", 0.2)


func _on_noise_heard(noise_position: Vector3) -> void:
	if state == State.WATCH:
		return   # she's already looking right at you
	target_position = noise_position
	investigate(noise_position)


# Walk over to a spot to see what's there.
func investigate(where: Vector3) -> void:
	agent.target_position = where
	if state != State.INVESTIGATE:
		change_state(State.INVESTIGATE)
		body.play("walk", 0.3)


## Doors and other noisy things call this (through the "ghost" group).
## "loudness" = how many metres away the sound can be heard.
func hear_noise(noise_position: Vector3, loudness: float) -> void:
	senses.hear_noise(noise_position, loudness)


# Pick a random patrol point (not the one she's standing at) and walk there.
func go_to_next_point() -> void:
	if patrol_points == null or patrol_points.get_child_count() == 0:
		pause_left = 5.0
		return
	var choices := patrol_points.get_children().filter(func(p): return p != last_point)
	var target: Node3D = choices.pick_random()
	last_point = target
	agent.target_position = target.global_position
	change_state(State.WALK)
	body.play("walk", 0.4)


func stand_still() -> void:
	change_state(State.IDLE)
	pause_left = randf_range(min_pause, max_pause)
	body.play("idle", 0.5)


# Smoothly turn her to look along "direction".
# Her model faces +Z, so we aim +Z (not Godot's usual -Z) at the direction.
func face(direction: Vector3, delta: float) -> void:
	if direction.length() < 0.01:
		return
	var target_yaw := atan2(direction.x, direction.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, min(1.0, turn_speed * delta))


# --- Debug view (F4 in debug runs): shows what she's doing above her head ---

func toggle_debug() -> void:
	debug_label.visible = not debug_label.visible


func update_debug_label() -> void:
	if not debug_label.visible:
		return
	var text: String = State.keys()[state]
	if senses.can_see_player:
		text += "\nSEES YOU"
	if senses.saw_player_hide:
		text += "\nsaw you hide"
	debug_label.text = text
