# ghost_ai.gd
# The ghost's BRAIN (Milestone 4).
# Step 1: she wanders the grounds. She walks from one patrol point to
# another, stops at each one for a few seconds (standing dead still, head
# twitching), then picks another.
# Step 2: her senses (the child "Senses", ghost_senses.gd) tell her when
# she sees or hears you. If she SEES you she stops and stares, then comes
# towards you. If she HEARS you she walks over to where the sound was and
# looks around. If she finds nothing, she goes back to wandering.
# Step 3: TENSION and HUNTING.
#   - Tension (0-100) rises while she sees or hears you and slowly fades.
#   - Her MOOD follows the tension:
#       DORMANT  (low):    wanders anywhere, slowly.
#       STALKING (medium): drifts towards the part of the grounds you're in,
#                          a little faster, as if she can feel you.
#       HUNTING  (full):   screams, then RUNS after you. If she loses you she
#                          searches around the last place she saw you, and
#                          gives up after a while (tension drops back down).
#   - A hunt also starts when start_hunt() is called: the debug key H now,
#     and the timed tasks' "time ran out" in Milestone 5.
# (Catching you comes in step 4.)
#
# Her body (model + animations) is the child "Body" (ghost.tscn).
# NavigationAgent3D finds a path around trees, logs and buildings using the
# level's navigation mesh (the NavigationRegion3D in the level).
class_name GhostAI
extends CharacterBody3D

# What she is doing right now (her "state").
enum State {
	IDLE,         # standing still at a patrol point
	WALK,         # walking to a patrol point
	WATCH,        # she can see you: frozen, staring
	INVESTIGATE,  # walking to where she last saw or heard you
	LOOK_AROUND,  # got there, slowly turning, searching
	SCREAM,       # a hunt is starting: she screams first (your warning!)
	CHASE,        # hunting: running at you / your last known position
	SEARCH,       # hunting, but she lost you: checking spots nearby
}
# Her general mood, decided by the tension.
enum Mood { DORMANT, STALKING, HUNTING }

## A Node3D in the level whose Marker3D children are the places she visits.
@export var patrol_points: Node3D
@export var walk_speed: float = 1.1          # metres per second: slow and creepy
@export var turn_speed: float = 4.0          # how fast she turns to face where she's going
@export var min_pause: float = 3.0           # seconds she stands still at a point
@export var max_pause: float = 8.0
@export var investigate_speed: float = 1.7    # a bit faster when she's curious
@export var stare_time: float = 0.6           # seconds she stares before coming for you
@export var look_around_time: float = 6.0     # seconds she searches where the sound was

@export_group("Tension & hunting")
## Tension she gains per second while she can see you.
@export var tension_per_second_seen: float = 50.0
## Tension she gains each time she hears you.
@export var tension_per_noise: float = 8.0
## Tension she loses per second while nothing is happening.
@export var tension_fade: float = 2.0
## At or above this tension she's STALKING.
@export var stalk_tension: float = 35.0
## If she sees you closer than this, the hunt starts immediately.
@export var instant_hunt_range: float = 7.0
## Seconds of screaming before she runs (her warning to you).
@export var scream_time: float = 0.8
## If true, reaching 100 tension starts a hunt. (Off = only timers and
## scripted events can start one, e.g. for a calmer first chapter.)
@export var sight_starts_hunt: bool = true
@export var stalk_speed: float = 1.4
@export var hunt_speed: float = 3.6           # faster than your walk (2.5), slower than your sprint (4.5)
@export var search_speed: float = 2.0
## Seconds she keeps searching after losing you before she gives up.
@export var search_time: float = 20.0
## After a hunt she can't start another one from tension for this long.
@export var hunt_cooldown: float = 25.0

@onready var body: Node3D = $Body
@onready var agent: NavigationAgent3D = $NavigationAgent3D
@onready var senses: Node3D = $Senses
@onready var debug_label: Label3D = $DebugLabel

var state: State = State.IDLE
var tension: float = 0.0
var cooldown_left: float = 0.0
var pause_left: float = 2.0
var last_point: Node3D = null
var stuck_time: float = 0.0   # how long she's been walking without getting anywhere
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var target_position: Vector3 = Vector3.ZERO   # where she last saw or heard you
var state_time: float = 0.0   # seconds spent in the current state
var search_left: float = 0.0  # seconds of searching left in this hunt


func _ready() -> void:
	add_to_group("ghost")
	body.play("idle")
	# Signals: the senses node "calls out", and these functions answer.
	senses.player_seen.connect(_on_player_seen)
	senses.noise_heard.connect(_on_noise_heard)


# Her mood, worked out from what she's doing and how tense she is.
func get_mood() -> Mood:
	if state == State.SCREAM or state == State.CHASE or state == State.SEARCH:
		return Mood.HUNTING
	if tension >= stalk_tension:
		return Mood.STALKING
	return Mood.DORMANT


func _physics_process(delta: float) -> void:
	# Fall onto the ground if she's in the air.
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0

	update_tension(delta)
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
				var speed := stalk_speed if get_mood() == Mood.STALKING else walk_speed
				walk_along_path(speed, delta)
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
		State.SCREAM:
			stop_moving()
			face(target_position - global_position, delta * 3.0)   # snap round to face you
			if state_time > scream_time:   # a short shriek, then she bolts
				change_state(State.CHASE)
				agent.target_position = target_position
				body.play("run", 0.2)
		State.CHASE:
			# Only re-plan the path when you've moved a bit (planning is work).
			if agent.target_position.distance_to(target_position) > 0.5:
				agent.target_position = target_position
			if senses.time_since_seen > 1.0 and agent.is_navigation_finished():
				# She reached the last place she saw you, and you're gone.
				start_search()
			elif not agent.is_navigation_finished():
				walk_along_path(hunt_speed, delta)
			else:
				stop_moving()
				face(target_position - global_position, delta)
		State.SEARCH:
			search_left -= delta
			if search_left <= 0.0:
				end_hunt()
			elif agent.is_navigation_finished():
				search_next_spot()
			else:
				walk_along_path(search_speed, delta)
	update_debug_label()

	var before := global_position
	move_and_slide()
	# Safety net: if something blocks her for 2 seconds, pick somewhere
	# else to go, so she never stands walking into a stump.
	var moving := state in [State.WALK, State.INVESTIGATE, State.CHASE, State.SEARCH]
	if moving and before.distance_to(global_position) < walk_speed * delta * 0.25:
		stuck_time += delta
		if stuck_time > 2.0:
			stuck_time = 0.0
			unstick()
	else:
		stuck_time = 0.0


# --- Tension ---

func update_tension(delta: float) -> void:
	cooldown_left -= delta
	if senses.can_see_player:
		tension += tension_per_second_seen * delta
		# Too close: no slow build-up, she comes for you right now.
		var player := get_tree().get_first_node_in_group("player") as Node3D
		if player != null and global_position.distance_to(player.global_position) < instant_hunt_range:
			tension = 100.0
	elif get_mood() != Mood.HUNTING:
		tension -= tension_fade * delta
	tension = clampf(tension, 0.0, 100.0)
	# Full tension: the hunt is on (unless one just ended).
	if tension >= 100.0 and sight_starts_hunt and cooldown_left <= 0.0 and get_mood() != Mood.HUNTING:
		start_hunt()


# --- Hunting ---

## Start a hunt: she screams, then runs at where she thinks you are.
## Called when tension maxes out, by the debug key H, and (Milestone 5) when
## a timed task runs out of time.
func start_hunt() -> void:
	if get_mood() == Mood.HUNTING:
		return
	tension = 100.0
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player != null:
		# She always knows roughly where you are when a hunt starts.
		target_position = player.global_position
	change_state(State.SCREAM)
	body.play("scream", 0.2)


func start_search() -> void:
	change_state(State.SEARCH)
	search_left = search_time
	body.play("walk", 0.3)
	search_next_spot()


# Pick a random reachable spot up to 8 m from where she last saw you.
func search_next_spot() -> void:
	var offset := Vector3(randf_range(-8.0, 8.0), 0.0, randf_range(-8.0, 8.0))
	var map := agent.get_navigation_map()
	agent.target_position = NavigationServer3D.map_get_closest_point(map, target_position + offset)


# She gives up. Tension drops to "stalking", so she stays close for a while.
func end_hunt() -> void:
	tension = stalk_tension + 15.0
	cooldown_left = hunt_cooldown
	stand_still()


# --- Moving ---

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


# Blocked for too long: choose another destination.
func unstick() -> void:
	match state:
		State.CHASE, State.SEARCH:
			search_next_spot()
		_:
			go_to_next_point()


# --- What she does when her senses report something ---

func _on_player_seen(player_position: Vector3) -> void:
	target_position = player_position
	match state:
		State.SCREAM, State.CHASE:
			pass   # already coming for you; target_position keeps her on you
		State.SEARCH:
			# Found you again!
			change_state(State.CHASE)
			body.play("run", 0.2)
		State.INVESTIGATE:
			agent.target_position = player_position   # keep heading to where you are now
		State.WATCH:
			pass
		_:
			change_state(State.WATCH)   # freeze and stare
			body.play("idle", 0.2)


func _on_noise_heard(noise_position: Vector3) -> void:
	tension = minf(tension + tension_per_noise, 100.0)
	match state:
		State.WATCH, State.SCREAM, State.CHASE:
			return   # she's already focused on you
		State.SEARCH:
			target_position = noise_position   # search around the noise instead
			search_next_spot()
		_:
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


# Pick a patrol point and walk there. Dormant: any point. Stalking: one of
# the points closest to the player, so she drifts towards you.
func go_to_next_point() -> void:
	if patrol_points == null or patrol_points.get_child_count() == 0:
		pause_left = 5.0
		return
	var choices := patrol_points.get_children().filter(func(p): return p != last_point)
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if get_mood() == Mood.STALKING and player != null:
		# sort_custom sorts with our own rule: nearest to the player first.
		choices.sort_custom(func(a, b):
			return a.global_position.distance_to(player.global_position) < b.global_position.distance_to(player.global_position))
		choices = choices.slice(0, 3)
	var target: Node3D = choices.pick_random()
	last_point = target
	agent.target_position = target.global_position
	change_state(State.WALK)
	body.play("walk", 0.4)


func stand_still() -> void:
	change_state(State.IDLE)
	pause_left = randf_range(min_pause, max_pause)
	if get_mood() == Mood.STALKING:
		pause_left *= 0.5   # restless when she's stalking
	body.play("idle", 0.5)


# Smoothly turn her to look along "direction".
# Her model faces +Z, so we aim +Z (not Godot's usual -Z) at the direction.
func face(direction: Vector3, delta: float) -> void:
	direction.y = 0.0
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
	var text: String = "%s / %s\ntension %d" % [Mood.keys()[get_mood()], State.keys()[state], tension]
	if senses.can_see_player:
		text += "\nSEES YOU"
	if senses.saw_player_hide:
		text += "\nsaw you hide"
	debug_label.text = text
