# ghost_ai.gd
# The ghost's BRAIN (Milestone 4). Step 1: she wanders the grounds.
# She walks from one patrol point to another, stops at each one for a few
# seconds (standing dead still, head twitching), then picks another.
# Later steps add her senses (sight, hearing), stalking and hunting.
#
# Her body (model + animations) is the child "Body" (ghost.tscn).
# NavigationAgent3D finds a path around trees, logs and buildings using the
# level's navigation mesh (the NavigationRegion3D in the level).
class_name GhostAI
extends CharacterBody3D

enum State { IDLE, WALK }

## A Node3D in the level whose Marker3D children are the places she visits.
@export var patrol_points: Node3D
@export var walk_speed: float = 1.1          # metres per second: slow and creepy
@export var turn_speed: float = 4.0          # how fast she turns to face where she's going
@export var min_pause: float = 3.0           # seconds she stands still at a point
@export var max_pause: float = 8.0

@onready var body: Node3D = $Body
@onready var agent: NavigationAgent3D = $NavigationAgent3D

var state: State = State.IDLE
var pause_left: float = 2.0
var last_point: Node3D = null
var stuck_time: float = 0.0   # how long she's been walking without getting anywhere
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")


func _ready() -> void:
	add_to_group("ghost")
	body.play("idle")


func _physics_process(delta: float) -> void:
	# Fall onto the ground if she's in the air.
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0

	match state:
		State.IDLE:
			velocity.x = 0.0
			velocity.z = 0.0
			pause_left -= delta
			if pause_left <= 0.0:
				go_to_next_point()
		State.WALK:
			if agent.is_navigation_finished():
				stand_still()
			else:
				var next := agent.get_next_path_position()
				var direction := next - global_position
				direction.y = 0.0
				direction = direction.normalized()
				velocity.x = direction.x * walk_speed
				velocity.z = direction.z * walk_speed
				face(direction, delta)
	var before := global_position
	move_and_slide()
	# Safety net: if something blocks her for 2 seconds, give up on that
	# point and pick another, so she never stands walking into a stump.
	if state == State.WALK and before.distance_to(global_position) < walk_speed * delta * 0.25:
		stuck_time += delta
		if stuck_time > 2.0:
			stuck_time = 0.0
			go_to_next_point()
	else:
		stuck_time = 0.0


# Pick a random patrol point (not the one she's standing at) and walk there.
func go_to_next_point() -> void:
	if patrol_points == null or patrol_points.get_child_count() == 0:
		pause_left = 5.0
		return
	var choices := patrol_points.get_children().filter(func(p): return p != last_point)
	var target: Node3D = choices.pick_random()
	last_point = target
	agent.target_position = target.global_position
	state = State.WALK
	body.play("walk", 0.4)


func stand_still() -> void:
	state = State.IDLE
	pause_left = randf_range(min_pause, max_pause)
	body.play("idle", 0.5)


# Smoothly turn her to look along "direction".
# Her model faces +Z, so we aim +Z (not Godot's usual -Z) at the direction.
func face(direction: Vector3, delta: float) -> void:
	if direction.length() < 0.01:
		return
	var target_yaw := atan2(direction.x, direction.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, min(1.0, turn_speed * delta))
