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
# Step 4: the CATCH. During a hunt, once she's within a few metres and can
# see you, she BLINKS: vanishes and appears right in your face, screams and
# attacks. The screen flashes red, goes black, and the chapter restarts.
# Mid-chase she may also blink AHEAD of you, cutting you off (Hetansh's
# choice, 17 Dec: "mix" = you can still escape, but she's unpredictable).
# Step 7: "BEHIND YOU". Now and then, while she isn't hunting, she appears
# a few steps behind you and just stands there. You'll hear her humming
# right behind your back... and the moment you turn and see her, she's
# gone, back to where she was. (It doesn't start a hunt: it's a scare.)
# Her glowing eyes and dark mist are in ghost_presence.gd.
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
	BLINK,        # vanished for a moment, about to reappear ahead of you
	CATCH,        # she has you
	LURK,         # standing right behind you (a scare, not an attack)
}
## Sent when a hunt begins (ghost_sounds.gd plays the sting).
signal hunt_started
## She gave up and is walking away (guide_voice.gd).
signal hunt_ended
## Sent when she appears behind you, and when she drifts over to your area
## (only the playtest log listens to these).
signal lurk_started
signal visit_started

# Her general mood, decided by the tension.
enum Mood { DORMANT, STALKING, HUNTING }

## A Node3D in the level whose Marker3D children are the places she visits.
@export var patrol_points: Node3D
@export var walk_speed: float = 1.1          # metres per second: slow and creepy
@export var turn_speed: float = 4.0          # how fast she turns to face where she's going
@export var min_pause: float = 3.0           # seconds she stands still at a point
@export var max_pause: float = 8.0
@export var first_wait: float = 2.0          # seconds before she starts wandering at all
## The same on Easy (0 = no difference). Until it's over she doesn't drift over
## to you either. She can still hear a loud noise.
@export var first_wait_easy: float = 0.0
@export var investigate_speed: float = 1.7    # a bit faster when she's curious
@export var stare_time: float = 0.6           # seconds she stares before coming for you
@export var look_around_time: float = 6.0     # seconds she searches where the sound was

@export_group("Tension & hunting")
## Tension she gains per second while she can see you.
@export var tension_per_second_seen: float = 35.0   # ~3 s of being seen from afar starts a hunt
## Tension she gains each time she hears you.
@export var tension_per_noise: float = 8.0
## Tension she loses per second while nothing is happening.
@export var tension_fade: float = 5.0              # break line of sight and she calms down
## At or above this tension she's STALKING.
@export var stalk_tension: float = 35.0
## If she sees you closer than this, the hunt starts immediately.
@export var instant_hunt_range: float = 5.0
## Your head start: when a hunt begins she screams and stands staring for this
## many seconds before she runs. Run or hide! (Hetansh, 27 Dec: 4 seconds was
## too easy, with a hiding spot in nearly every room.)
@export var head_start: float = 3.0
## The same inside the mansion, where a hiding spot is only a few steps away.
@export var head_start_indoors: float = 1.5
## ...but when she catches you in the same small room, almost on top of you,
## 1.5 seconds isn't enough to reach the door. So up close (4 m or less) you
## get this long instead. From 9 m away it's the normal head start again.
@export var head_start_close: float = 2.5
## On Easy you get this much more, inside (Hetansh, 30 Dec: 3 seconds on Easy).
@export var head_start_easy_extra: float = 1.5
## If true, reaching 100 tension starts a hunt. (Off = only timers and
## scripted events can start one, e.g. for a calmer first chapter.)
@export var sight_starts_hunt: bool = true
@export var stalk_speed: float = 1.4
@export var hunt_speed: float = 3.6           # faster than your walk (2.5), slower than your sprint (4.5)
@export var search_speed: float = 2.0
## Seconds she keeps searching after losing you before she gives up: a random
## time between these two, so you can never count along. (Normal; Easy is
## shorter and Hard goes up to 35, see apply_difficulty.)
@export var search_time_min: float = 14.0
@export var search_time_max: float = 28.0
## After a hunt she can't start another one from tension for this long.
@export var hunt_cooldown: float = 25.0
## Later chapters are harder (Hetansh, 31 Dec): with this on she comes sooner and
## more often, runs faster and searches longer. A little on Easy, clearly more on
## Normal, a lot on Hard. See make_tougher().
@export var tougher: bool = false

@export_group("Catch & blink")
## During a hunt, if she can see you this close, she vanishes and
## reappears right in your face for the kill.
@export var kill_range: float = 9.0
## How long she's gone (invisible) during a blink, in seconds.
@export var blink_time: float = 0.3
## How far in front of your eyes she appears for the kill.
@export var face_distance: float = 0.85
## Seconds into a chase before her first blink ahead of you.
@export var first_blink_delay: float = 5.0
## After that, chance per second (0-1) that she blinks ahead of you again.
@export var blink_chance: float = 0.25
## She only blinks when you're between these distances...
@export var blink_min_distance: float = 12.0
@export var blink_max_distance: float = 22.0
## ...and at least this many seconds apart.
@export var blink_cooldown: float = 6.0
## How far ahead of you she reappears.
@export var blink_ahead: float = 14.0        # far enough that you can still turn and run

@export_group("Behind you")
## Seconds between "behind you" appearances (a random time in this range).
@export var lurk_min_wait: float = 120.0
@export var lurk_max_wait: float = 300.0     # wide range = you can't learn the rhythm
## After the scare she can't start a hunt for this many seconds.
@export var lurk_truce: float = 8.0
## How far behind you she appears.
@export var lurk_distance: float = 3.5
## If you don't turn round in this many seconds, she leaves anyway.
@export var lurk_time: float = 9.0

@export_group("Never far away")
# The grounds are big and she wanders at random, so she could miss a player
# completely (it happened to our first playtester, 22 Dec). If she hasn't been
# near you for a while, she drifts over to your part of the grounds. She
# doesn't know exactly where you are: she still has to see or hear you.
## Seconds without her near you before she drifts over (Normal).
@export var lonely_time: float = 50.0
## The same on Easy, in seconds (0 = 1.3 times the normal one).
@export var lonely_time_easy: float = 0.0
## "Near you" means closer than this (metres).
@export var near_distance: float = 18.0
## With "tougher" on she only counts as near you when she's THIS close. (31 Dec:
## Hetansh did the whole boiler puzzle on Easy without seeing her. She was
## 10 m away behind two walls, and that counted as a visit.)
@export var near_distance_tougher: float = 6.5
## She heads for a spot about this far from you.
@export var visit_distance: float = 9.0

@export_group("Fair teleports")
# She sometimes moves unseen. It would be unfair if she popped up next to you
# and hunted you on the spot (Hetansh, 27 Dec), so every place she appears is
# checked by is_fair_spot(). The only exceptions are the "behind you" scare,
# which can't hurt you, and the kill itself, after a hunt's warning.
## Outside she never appears closer to you than this (metres)...
@export var teleport_distance: float = 15.0
## ...and inside never closer than this, always with a wall between you.
@export var teleport_distance_indoors: float = 10.0
## After she has moved, she can't start a hunt for this many seconds.
@export var teleport_truce: float = 8.0

@export_group("Indoors")
## Tick this in a level inside the mansion. She opens doors (and closes them
## behind her), doesn't blink ahead of you, and because rooms are small, all
## her distances (how far she hears, how close she kills...) shrink.
@export var indoors: bool = false
## How much they shrink: 0.6 = to 60%.
@export var indoor_scale: float = 0.6
## The farthest she can see you inside: flashlight on / off (metres). Easy
## (9 / 4) and Normal (9 / 5) are already shorter, so this is for Hard.
@export var indoor_max_sight: float = 11.0
@export var indoor_max_sight_dark: float = 6.5
@export_group("")

const KILL_SCREAM := preload("res://assets/audio/sfx/ghost/kill_scream.ogg")
const LURK_WHISPER := preload("res://assets/audio/sfx/whispers/whisper_3.ogg")
const HUNT_SHRIEK := preload("res://assets/audio/sfx/ghost/hunt_shriek.ogg")
const CaughtOverlay := preload("res://scripts/ui/caught_overlay.gd")

@onready var body: Node3D = $Body
@onready var agent: NavigationAgent3D = $NavigationAgent3D
@onready var senses: Node3D = $Senses
@onready var debug_label: Label3D = $DebugLabel

var state: State = State.IDLE
var tension: float = 0.0
var cooldown_left: float = 0.0
var progress_from := Vector3.ZERO     # where she last made real progress...
var progress_time: float = 0.0        # ...and for how long she has not
var pause_left: float = 2.0
var last_point: Node3D = null
var step_away := Vector3.ZERO      # off a corner she's caught on
var step_away_left: float = 0.0   # seconds
var stuck_time: float = 0.0   # how long she's been walking without getting anywhere
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var target_position: Vector3 = Vector3.ZERO   # where she last saw or heard you
var state_time: float = 0.0   # seconds spent in the current state
var hunt_head_start: float = 0.0   # your head start in this hunt
var search_left: float = 0.0  # seconds of searching left in this hunt
var blink_cooldown_left: float = 0.0
var voice: AudioStreamPlayer3D   # her shrieks come from where she is
var attacking: bool = false
var blink_to_kill: bool = false   # true = this blink ends in your face
var lurk_wait_left: float = 60.0  # countdown to her next "behind you"
var lurk_return_position: Vector3 = Vector3.ZERO
var lurk_seen_time: float = 0.0
var hunt_reason: String = ""      # why the last hunt began (for the test log)
var lonely_seconds: float = 0.0   # how long since she was last near you
var opened_doors: Array[Node3D] = []   # doors she opened and still has to close


func _ready() -> void:
	add_to_group("ghost")
	body.play("idle")
	# Signals: the senses node "calls out", and these functions answer.
	senses.player_seen.connect(_on_player_seen)
	senses.noise_heard.connect(_on_noise_heard)
	voice = AudioStreamPlayer3D.new()
	voice.position.y = 1.6
	voice.unit_size = 8.0     # loud: carries across the grounds
	voice.max_db = 6.0
	voice.bus = "World"
	add_child(voice)
	if tougher:
		# (Normal was 0.7 until 31 Dec: a visit every half minute from the very
		# start left no time to read a note. Now the first one is after a minute.)
		first_wait *= GameState.by_difficulty(1.0, 1.0, 1.7, 0.4)
	pause_left = first_wait
	if tougher and GameState.difficulty == GameState.Difficulty.NORMAL:
		pause_left += 15.0 * mini(GameState.times_caught, 3)
	if first_wait_easy > 0.0 and GameState.by_difficulty(true, true, false, false):
		pause_left = first_wait_easy
		# Every time she caught you in this chapter, you get a minute more
		# before she comes, up to three. You're only playing it again, after all.
		# (With "tougher" on it's only 15 seconds more each time.)
		pause_left += (15.0 if tougher else 60.0) * mini(GameState.times_caught, 3)
	lurk_wait_left = randf_range(lurk_min_wait, lurk_max_wait)
	apply_difficulty()
	if tougher:
		make_tougher()
	if first_wait_easy > 0.0 and GameState.by_difficulty(true, true, false, false):
		# No visit before her waiting time is over. With "tougher" on, that is
		# also the moment she comes: the first visit is no longer a matter of luck.
		lonely_seconds = lonely_time - pause_left if tougher else -pause_left
	elif tougher and GameState.difficulty == GameState.Difficulty.NORMAL:
		lonely_seconds = lonely_time - pause_left
	if indoors:
		move_indoors()
	if GameState.difficulty == GameState.Difficulty.EASY:
		# Reach a hiding place on Easy and you're safe, even if she saw you get
		# in, unless she's right on your heels. (In the 30 Dec playtest she
		# pulled the player out again and again.)
		senses.saw_hide_range = 2.5


# Tune her for the difficulty chosen on New Game (see game_state.gd).
func apply_difficulty() -> void:
	if GameState.difficulty == GameState.Difficulty.EXPLORE:
		# No ghost at all. call_deferred() waits until the level has
		# finished loading before switching her off.
		set_switched_off.call_deferred(true, false)
		return
	var speed: float = GameState.by_difficulty(1.0, 0.8, 1.0, 1.15)
	walk_speed *= speed
	investigate_speed *= speed
	stalk_speed *= speed
	hunt_speed *= speed
	search_speed *= speed
	kill_range = GameState.by_difficulty(kill_range, 6.0, kill_range, 11.0)
	instant_hunt_range = GameState.by_difficulty(instant_hunt_range, 4.0, instant_hunt_range, 7.0)
	# How far she can see you (Hetansh, 22 Dec): flashlight on / off.
	senses.sight_range_flashlight = GameState.by_difficulty(9.0, 9.0, 9.0, 16.0)
	senses.sight_range_dark = GameState.by_difficulty(5.0, 4.0, 5.0, 9.0)
	search_time_min = GameState.by_difficulty(search_time_min, 12.0, search_time_min, search_time_min)
	search_time_max = GameState.by_difficulty(search_time_max, 20.0, search_time_max, 35.0)
	blink_chance *= GameState.by_difficulty(1.0, 0.5, 1.0, 1.5)
	lonely_time *= GameState.by_difficulty(1.0, 1.3, 1.0, 0.7)
	if GameState.difficulty == GameState.Difficulty.EASY:
		hunt_cooldown *= 1.8                  # more rest after a hunt
		if lonely_time_easy > 0.0:
			lonely_time = lonely_time_easy
	first_blink_delay = GameState.by_difficulty(first_blink_delay, first_blink_delay, first_blink_delay, 3.0)


# On top of the difficulty. The four numbers are Explore, Easy, Normal, Hard.
# (Explore has no ghost, so its number does nothing.)
# Your sprint is 4.5 m/s: even on Hard you can just outrun her, while your
# stamina lasts.
func make_tougher() -> void:
	hunt_speed = GameState.by_difficulty(hunt_speed, 3.1, 4.0, 4.4)
	search_time_min = GameState.by_difficulty(search_time_min, 13.0, 16.0, 18.0)
	search_time_max = GameState.by_difficulty(search_time_max, 23.0, 32.0, 42.0)
	hunt_cooldown = GameState.by_difficulty(hunt_cooldown, 35.0, 18.0, 10.0)
	lonely_time = GameState.by_difficulty(lonely_time, lonely_time, 45.0, 16.0)
	# How far she sees in here, flashlight on / off. Normal is shorter since
	# 31 Dec (it was 9 and 5): from the start of the corridor she could see
	# Hetansh at cask 7, halfway down the Wine Cellar.
	indoor_max_sight = GameState.by_difficulty(7.0, 7.0, 7.0, 11.0)
	indoor_max_sight_dark = GameState.by_difficulty(4.0, 4.0, 4.0, 6.5)
	# She grabs you from this close at the end of a hunt (it was 5.4 m on
	# Normal and felt like being caught from across the room).
	# Divided by indoor_scale, because move_indoors() multiplies by it.
	kill_range = GameState.by_difficulty(3.0, 3.0, 3.2, 5.0) / indoor_scale


func move_indoors() -> void:
	head_start = head_start_indoors
	if GameState.difficulty == GameState.Difficulty.EASY:
		head_start += head_start_easy_extra
		head_start_close += head_start_easy_extra
	kill_range *= indoor_scale
	instant_hunt_range *= indoor_scale
	near_distance *= indoor_scale
	visit_distance *= indoor_scale
	# On Hard she sees 16 m outside, which is every corner of every room in here.
	# Inside, no difficulty gets more than this:
	senses.sight_range_flashlight = minf(senses.sight_range_flashlight, indoor_max_sight)
	senses.sight_range_dark = minf(senses.sight_range_dark, indoor_max_sight_dark)
	senses.sprint_noise *= indoor_scale
	senses.walk_noise *= indoor_scale
	senses.crouch_noise *= indoor_scale
	senses.saw_hide_range *= indoor_scale
	senses.hidden_find_range *= indoor_scale
	agent.path_desired_distance = 0.35   # follow the path closely round corners
	# An open door leaf never blocks her (she'd get stuck on it).
	for door in get_tree().get_nodes_in_group("doors"):
		add_collision_exception_with(door)


# Her mood, worked out from what she's doing and how tense she is.
func get_mood() -> Mood:
	if state in [State.SCREAM, State.CHASE, State.SEARCH, State.BLINK, State.CATCH]:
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
	update_loneliness(delta)
	state_time += delta
	match state:
		State.LURK:
			update_lurk(delta)
			update_debug_label()
			return
		State.IDLE:
			if try_lurk(delta):
				return
			stop_moving()
			pause_left -= delta
			if pause_left <= 0.0:
				go_to_next_point()
		State.WALK:
			if try_lurk(delta):
				return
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
			if state_time > 2.0:
				body.play("idle", 0.4)   # the scream is over: she just stares at you
			if state_time > hunt_head_start:   # your head start is over: she bolts
				change_state(State.CHASE)
				agent.target_position = target_position
				body.play("run", 0.2)
		State.CHASE:
			if try_catch_or_blink(delta):
				return
			# Only re-plan the path when you've moved a bit (planning is work).
			if agent.target_position.distance_to(target_position) > 0.5:
				agent.target_position = target_position
			# (state_time > 0.5: give the new path a moment to be worked out.)
			var lost_you: bool = senses.time_since_seen > 1.0 and state_time > 0.5
			if lost_you and (agent.is_navigation_finished() or not agent.is_target_reachable()):
				# She reached the last place she saw you (or can't get there),
				# and you're gone: search the area instead.
				start_search()
			elif lost_you and senses.time_since_seen > 6.0 and state_time > 6.0:
				start_search()   # chasing a memory for too long: start searching
			elif not agent.is_navigation_finished():
				walk_along_path(hunt_speed, delta)
			else:
				stop_moving()
				face(target_position - global_position, delta)
		State.BLINK:
			if state_time > blink_time:
				var player := get_tree().get_first_node_in_group("player") as Node3D
				if blink_to_kill and player != null:
					body.visible = true
					catch_player(player)
				else:
					reappear_ahead()
		State.CATCH:
			# The kill plays out by itself: shriek in your face, then attack.
			if state_time > 0.9 and not attacking:
				attacking = true
				body.play("attack", 0.1, 1.3)
			# Keep your eyes locked on her face as she moves.
			var player := get_tree().get_first_node_in_group("player")
			if player != null:
				player.caught_look_point = get_head_position()
			return
		State.SEARCH:
			search_left -= delta
			if search_left <= 0.0:
				end_hunt()
			elif agent.is_navigation_finished():
				search_next_spot()
			else:
				walk_along_path(search_speed, delta)
	update_debug_label()

	if indoors:
		use_doors()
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
	# The same for shuffling on the spot: less than half a metre in 5 seconds.
	if not moving or global_position.distance_to(progress_from) > 0.5:
		progress_from = global_position
		progress_time = 0.0
	else:
		progress_time += delta
		if progress_time > 5.0:
			progress_time = 0.0
			unstick()


# --- Tension ---

func update_tension(delta: float) -> void:
	cooldown_left -= delta
	if state == State.LURK:
		return   # seeing you while lurking doesn't make her angry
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
		start_hunt("she saw you" if senses.time_since_seen < 1.0 else "noise")


## Your sanity ran out. On Hard that starts a hunt at once. On Easy and Normal
## she only comes over to where you are: she still has to SEE you. (31 Dec:
## Hetansh was hunted by the casks while she was rooms away.)
func feel_fear() -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null or is_switched_off() or get_mood() == Mood.HUNTING or state == State.LURK:
		return
	if GameState.by_difficulty(false, false, false, true):
		start_hunt("your fear")
		return
	tension = maxf(tension, 85.0)
	target_position = player.global_position
	investigate(target_position)


# --- Hunting ---

## Start a hunt: she screams, then runs at where she thinks you are.
## Called when tension maxes out, by the debug key H, and (Milestone 5) when
## a timed task runs out of time.
## "why" is only for the test log (user://playtest_log.txt).
func start_hunt(why: String = "event") -> void:
	if is_switched_off() or get_mood() == Mood.HUNTING:
		return
	tension = 100.0
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player != null:
		hunt_reason = "%s, from %.1f m away" % [why, global_position.distance_to(player.global_position)]
		# She always knows ROUGHLY where you are when a hunt starts. If you're
		# hidden (and she didn't see you get in), only roughly: she heads for
		# a spot a few metres off and has to search.
		target_position = player.global_position
		if player.is_hidden and not senses.saw_player_hide:
			var angle := randf() * TAU
			target_position += Vector3(cos(angle), 0.0, sin(angle)) * randf_range(4.0, 7.0)
	hunt_head_start = head_start
	if indoors and player != null:
		var closeness := clampf(inverse_lerp(9.0, 4.0, global_position.distance_to(player.global_position)), 0.0, 1.0)
		hunt_head_start = lerpf(head_start, head_start_close, closeness)
	change_state(State.SCREAM)
	body.play("scream", 0.2)
	play_voice(HUNT_SHRIEK)
	hunt_started.emit()


## Forget everything: no tension, no hiding place she remembers. For puzzles
## that bring her back after a scripted scene.
func calm_down() -> void:
	senses.forget_hiding()
	senses.can_see_player = false
	tension = 0.0
	cooldown_left = 0.0
	stand_still()


func start_search() -> void:
	change_state(State.SEARCH)
	search_left = randf_range(search_time_min, search_time_max)
	body.play("walk", 0.3)
	search_next_spot()


# Pick a random reachable spot up to 8 m from where she last saw you.
func search_next_spot() -> void:
	var offset := Vector3(randf_range(-8.0, 8.0), 0.0, randf_range(-8.0, 8.0))
	var map := agent.get_navigation_map()
	agent.target_position = NavigationServer3D.map_get_closest_point(map, target_position + offset)


# She gives up. Tension drops to "stalking", so she stays close for a while.
# She gives up and drifts away to the far side of the grounds, calm again.
# (Bug fix 19 Dec: she used to stay "stalking" right next to your hiding
# spot, and hunt again and again.)
func end_hunt() -> void:
	senses.forget_hiding()
	tension = stalk_tension * 0.5
	cooldown_left = hunt_cooldown
	go_to_far_point()
	hunt_ended.emit()


# --- Catch and blink ---

# Called every frame while chasing. Returns true if she caught you.
func try_catch_or_blink(delta: float) -> bool:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return false
	var distance := global_position.distance_to(player.global_position)
	# (state_time > 0.6: after she appears you get a split second to react.)
	if senses.can_see_player and distance < kill_range and state_time > 0.6:
		start_blink(true)   # gone... and then she's in your face
		return true
	# Mid-chase blink: she vanishes and reappears ahead of you. The first one
	# comes soon after the chase starts, then more at random.
	blink_cooldown_left -= delta
	if not indoors and blink_cooldown_left <= 0.0 and not player.is_hidden and distance > blink_min_distance and distance < blink_max_distance:
		if state_time > first_blink_delay or randf() < blink_chance * delta:
			start_blink(false)
	return false


func catch_player(player: Node3D) -> void:
	change_state(State.CATCH)
	stop_moving()
	$CollisionShape3D.disabled = true   # so she doesn't shove you around
	# Appear right in front of your eyes (on your side of any hiding spot).
	player.get_caught(global_position)  # first: drag you out if you're hidden
	var forward: Vector3 = -player.global_transform.basis.z
	forward.y = 0.0
	forward = forward.normalized()
	global_position = player.global_position + forward * face_distance
	var to_player: Vector3 = player.global_position - global_position
	rotation.y = atan2(to_player.x, to_player.z)
	# Lock your view onto her face.
	player.get_caught(get_head_position())
	attacking = false
	body.play("scream", 0.05, 1.3)   # mouth stretching open, right in your face
	play_voice(KILL_SCREAM)
	# A faint cold light on her face, so you SEE her even with no flashlight.
	var face_light := OmniLight3D.new()
	face_light.light_color = Color(0.7, 0.8, 1.0)
	face_light.light_energy = 0.6
	face_light.omni_range = 2.0
	add_child(face_light)
	face_light.global_position = global_position + to_player.normalized() * 0.6 + Vector3(0, 1.4, 0)
	if player.has_method("shake"):
		player.shake(0.05, 1.6)
	# The overlay does the red flash, the fade to black and the restart.
	get_tree().current_scene.add_child(CaughtOverlay.new())


# Where her head is right now (it moves with her animations).
func get_head_position() -> Vector3:
	var skeleton := body.get_node_or_null("Model/Armature/GeneralSkeleton") as Skeleton3D
	if skeleton == null:
		return global_position + Vector3(0, 1.65, 0)
	var head := skeleton.find_bone("Head")
	return skeleton.global_transform * skeleton.get_bone_global_pose(head).origin


# She vanishes...
func start_blink(for_kill: bool) -> void:
	blink_to_kill = for_kill
	change_state(State.BLINK)
	stop_moving()
	body.visible = false
	blink_cooldown_left = blink_cooldown
	# A jolt of the view as she vanishes, so you notice she's GONE.
	var player := get_tree().get_first_node_in_group("player")
	if player != null and player.has_method("shake"):
		player.shake(0.02, 0.25)


# ...and appears a few metres ahead of you, facing you.
func reappear_ahead() -> void:
	var player := get_tree().get_first_node_in_group("player") as CharacterBody3D
	if player != null:
		# "Ahead" = the way you're running, or the way you're looking if you stand still.
		var ahead := Vector3(player.velocity.x, 0.0, player.velocity.z)
		if ahead.length() < 0.5:
			ahead = -player.global_transform.basis.z
			ahead.y = 0.0
		var wanted := player.global_position + ahead.normalized() * blink_ahead
		var spot := NavigationServer3D.map_get_closest_point(agent.get_navigation_map(), wanted)
		# A fence or wall can push that spot back towards you. Then she just
		# reappears where she vanished instead of right on top of you.
		if spot.distance_to(player.global_position) > blink_ahead * 0.75:
			global_position = spot
			global_position.y = player.global_position.y
		var to_player := player.global_position - global_position
		rotation.y = atan2(to_player.x, to_player.z)
		target_position = player.global_position
	body.visible = true
	play_voice(HUNT_SHRIEK)
	change_state(State.CHASE)
	body.play("run", 0.1)


func play_voice(sound: AudioStream, volume_db: float = 0.0) -> void:
	voice.stream = sound
	voice.volume_db = volume_db
	voice.play()


# --- Moving ---

# Follow the NavigationAgent's path at the given speed.
func walk_along_path(speed: float, delta: float) -> void:
	var next := agent.get_next_path_position()
	var direction := next - global_position
	direction.y = 0.0
	direction = direction.normalized()
	if indoors:
		direction = (direction + pull_to_doorway()).normalized()
	# Caught on a corner (a railing, a door frame)? Then for a moment she also
	# steps away from it. get_wall_normal() points straight away from a wall.
	if stuck_time > 0.15 and is_on_wall():
		step_away = get_wall_normal() * Vector3(1, 0, 1)
		step_away_left = 0.3
	if step_away_left > 0.0:
		step_away_left -= delta
		direction = (direction * 0.6 + step_away).normalized()
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	face(direction, delta)


# In a doorway she is pulled towards the middle of it. Without this she could
# cut the corner too sharply and get wedged against the door frame.
func pull_to_doorway() -> Vector3:
	for door in get_tree().get_nodes_in_group("doors"):
		if door.locked:
			continue
		var to_middle: Vector3 = door.doorway() - global_position
		if absf(to_middle.y) > 1.0 or Vector2(to_middle.x, to_middle.z).length() > 0.75:
			continue
		# "sideways" runs along the closed door, from one post to the other.
		var sideways := Vector3(sin(door.closed_rotation), 0, cos(door.closed_rotation))
		var off_centre := to_middle.dot(sideways)
		# Only when she stands IN the doorway, not when she walks past it.
		var through := Vector2(to_middle.x, to_middle.z) - Vector2(sideways.x, sideways.z) * off_centre
		if through.length() < 0.4:
			return sideways * off_centre * 5.0
	return Vector3.ZERO


# Indoors: open a closed door just before she walks through it, and (unless
# she's hunting) close it again once she's through. Listen for it!
func use_doors() -> void:
	var hunting := get_mood() == Mood.HUNTING
	if Vector2(velocity.x, velocity.z).length() > 0.3:
		# The next bit of her path: from where she is to the next two corners.
		var path := agent.get_current_navigation_path()
		var from := global_position
		for i in range(agent.get_current_navigation_path_index(), mini(agent.get_current_navigation_path_index() + 2, path.size())):
			for door in get_tree().get_nodes_in_group("doors"):
				if door.is_open or door.locked:
					continue
				var doorway: Vector3 = door.doorway()
				var on_path := Geometry3D.get_closest_point_to_segment(doorway, from, path[i])
				if on_path.distance_to(doorway) < 0.45 and global_position.distance_to(doorway) < (2.2 if hunting else 1.3):
					door.ghost_opens(global_position, hunting)
					opened_doors.append(door)
			from = path[i]
	var player := get_tree().get_first_node_in_group("player") as Node3D
	for door in opened_doors.duplicate():
		if not door.is_open or hunting:
			opened_doors.erase(door)      # you closed it, or she left it hanging open
		elif global_position.distance_to(door.doorway()) > 1.5 and (player == null or player.global_position.distance_to(door.doorway()) > 1.4):
			door.ghost_closes()
			opened_doors.erase(door)


func stop_moving() -> void:
	velocity.x = 0.0
	velocity.z = 0.0


func change_state(new_state: State) -> void:
	state = new_state
	state_time = 0.0


# Blocked for too long: choose another destination.
func unstick() -> void:
	match state:
		State.CHASE:
			start_search()   # can't reach where you were: search nearby instead
		State.SEARCH:
			search_next_spot()
		_:
			go_to_next_point()


# --- What she does when her senses report something ---

func _on_player_seen(player_position: Vector3) -> void:
	if state == State.LURK:
		return   # lurking is only a scare: she ignores you
	target_position = player_position
	match state:
		State.SCREAM, State.CHASE, State.BLINK, State.CATCH:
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
	if state == State.LURK:
		return
	# Noise makes her come and look, but on Easy and Normal it can't start a hunt
	# by itself: she has to SEE you for that. (Before 31 Dec, nine seconds of
	# running was enough, even two rooms away.)
	var most: float = GameState.by_difficulty(85.0, 85.0, 85.0, 100.0)
	tension = maxf(tension, minf(tension + tension_per_noise, most))
	match state:
		State.WATCH, State.SCREAM, State.CHASE, State.BLINK, State.CATCH:
			return   # she's already focused on you
		State.SEARCH:
			target_position = noise_position   # search around the noise instead
			search_next_spot()
		_:
			target_position = noise_position
			investigate(noise_position)


# Walk over to a spot to see what's there.
# A sound can come from inside a wall (the bell of the little lift), so she goes
# to the nearest spot she can actually stand on. (Bug fix 31 Dec: she kept
# walking against that wall for minutes, and you couldn't leave the cupboard.)
func investigate(where: Vector3) -> void:
	where = NavigationServer3D.map_get_closest_point(agent.get_navigation_map(), where)
	agent.target_position = where
	if state != State.INVESTIGATE:
		change_state(State.INVESTIGATE)
		body.play("walk", 0.3)


## Doors and other noisy things call this (through the "ghost" group).
## "loudness" = how many metres away the sound can be heard.
func hear_noise(noise_position: Vector3, loudness: float) -> void:
	if is_switched_off():
		return
	senses.hear_noise(noise_position, loudness)


# --- "Behind you" ---

# Counts down while she wanders; when it's time, she appears behind you.
# Returns true if she just did.
func try_lurk(delta: float) -> bool:
	lurk_wait_left -= delta
	if lurk_wait_left > 0.0 or get_mood() == Mood.HUNTING:
		return false
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null or player.is_hidden or player.is_caught:
		return false
	return start_lurk(player)


## Appear behind the player now. (Debug key J calls this too.)
func start_lurk(player: Node3D = null) -> bool:
	if player == null:
		player = get_tree().get_first_node_in_group("player") as Node3D
	if player == null or is_switched_off() or get_mood() == Mood.HUNTING:
		return false
	lurk_wait_left = randf_range(lurk_min_wait, lurk_max_wait)
	var behind: Vector3 = player.global_transform.basis.z   # the player looks along -Z, so +Z is behind
	behind.y = 0.0
	var wanted: Vector3 = player.global_position + behind.normalized() * lurk_distance
	var spot := NavigationServer3D.map_get_closest_point(agent.get_navigation_map(), wanted)
	if spot.distance_to(wanted) > 1.5 or wall_between(player.global_position, spot):
		lurk_wait_left = 5.0
		return false   # no room behind you (a wall?): try again in a moment
	lurk_return_position = global_position
	spot.y = player.global_position.y   # stand on the ground you're standing on
	global_position = spot
	var to_player: Vector3 = player.global_position - global_position
	rotation.y = atan2(to_player.x, to_player.z)
	stop_moving()
	lurk_seen_time = 0.0
	change_state(State.LURK)
	body.play("idle", 0.0)
	# A whisper right behind you, so you feel you have to turn round.
	play_voice(LURK_WHISPER, -8.0)   # quiet: she's right behind you
	lurk_started.emit()
	return true


# --- Fair teleports ---

## Is this a fair place for her to appear? Far enough from you, beyond where
## she could see you, and inside: behind a wall and a real walk away.
func is_fair_spot(player: Node3D, spot: Vector3) -> bool:
	var distance := spot.distance_to(player.global_position)
	if not indoors:
		return distance >= maxf(teleport_distance, senses.sight_range_flashlight + 2.0)
	if distance < teleport_distance_indoors or not wall_between(player.global_position, spot):
		return false
	# Just behind a wall can still be one step away through a door: measure the walk.
	var path := NavigationServer3D.map_get_path(agent.get_navigation_map(), spot, player.global_position, true)
	var walk := 0.0
	for i in range(1, path.size()):
		walk += path[i].distance_to(path[i - 1])
	return walk >= teleport_distance_indoors * 1.3


# A fair place to go back to after the "behind you" scare: where she was
# before, or else one of her patrol points.
func fair_return_spot(player: Node3D) -> Vector3:
	if player == null or is_fair_spot(player, lurk_return_position):
		return lurk_return_position
	var points := patrol_points.get_children() if patrol_points != null else []
	points.shuffle()
	for point in points:
		if is_fair_spot(player, point.global_position):
			return point.global_position
	# (Hardly ever: nowhere is fair. Then take the farthest one.)
	var best := lurk_return_position
	for point in points:
		if point.global_position.distance_to(player.global_position) > best.distance_to(player.global_position):
			best = point.global_position
	return best


# Is there a way to walk from here to there? The map gives the best path it
# can; if there's no way through, that path stops too early.
func can_walk(from: Vector3, to: Vector3) -> bool:
	var map := agent.get_navigation_map()
	var goal := NavigationServer3D.map_get_closest_point(map, to)
	var path := NavigationServer3D.map_get_path(map, from, goal, true)
	return path.size() > 0 and path[-1].distance_to(goal) < 0.5


# Is there a wall (or closed door) between these two places?
func wall_between(from: Vector3, to: Vector3) -> bool:
	var up := Vector3(0, 1.2, 0)
	var query := PhysicsRayQueryParameters3D.create(from + up, to + up, 1)
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		query.exclude = [player.get_rid()]
	return not get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func update_lurk(delta: float) -> void:
	stop_moving()
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return
	face(player.global_position - global_position, delta)
	# Has the player turned round and seen her?
	var sanity := player.get_node_or_null("Sanity")
	if sanity != null and sanity.can_see(self):
		lurk_seen_time += delta
	# A split second after you see her (or if you never turn round), she's gone.
	if lurk_seen_time > 0.35 or state_time > lurk_time:
		end_lurk()


func end_lurk() -> void:
	voice.stop()   # the whisper stops the moment she's gone
	cooldown_left = maxf(cooldown_left, maxf(lurk_truce, teleport_truce))   # a scare, not an ambush
	body.visible = false
	global_position = fair_return_spot(get_tree().get_first_node_in_group("player"))
	stand_still()
	# Reappear back where she was, a moment later.
	get_tree().create_timer(0.5).timeout.connect(func():
		if is_instance_valid(body):
			body.visible = true)


# --- Never far away ---

# Counts how long she's been away from you. When it's been too long and she's
# only wandering, she comes over to your part of the grounds.
func update_loneliness(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	if state == State.LURK or global_position.distance_to(player.global_position) < (near_distance_tougher if tougher else near_distance):
		lonely_seconds = minf(lonely_seconds, 0.0)
		return
	lonely_seconds += delta
	var wandering := state == State.IDLE or state == State.WALK
	if lonely_seconds > lonely_time and wandering and not player.is_hidden and not player.is_caught:
		visit_player(player)


func visit_player(player: Node3D) -> void:
	# Try a few random directions until we find a spot she can walk to.
	var map := agent.get_navigation_map()
	for attempt in 10:
		var angle := randf() * TAU
		var direction := Vector3(cos(angle), 0.0, sin(angle))
		var wanted: Vector3 = player.global_position + direction * visit_distance
		var goal := NavigationServer3D.map_get_closest_point(map, wanted)
		# On the far side of the grounds? Then she skips most of the walk, by
		# appearing out in the dark where you can't see her arrive.
		var far_wanted: Vector3 = player.global_position + direction * near_distance * 1.4
		var start := NavigationServer3D.map_get_closest_point(map, far_wanted)
		if goal.distance_to(wanted) > 2.0 or start.distance_to(far_wanted) > 4.0:
			continue   # that's outside the fence or inside a building
		if indoors and not can_walk(start, player.global_position):
			continue   # that's behind a door you haven't unlocked yet
		if global_position.distance_to(player.global_position) > near_distance * 2.0:
			var looking: Vector3 = -player.global_transform.basis.z
			if looking.dot(direction) > 0.3:
				continue   # you're looking that way: she'd pop up in view
			if not is_fair_spot(player, start):
				continue   # too close to you
			global_position = start
			cooldown_left = maxf(cooldown_left, teleport_truce)
		lonely_seconds = 0.0
		agent.target_position = goal
		change_state(State.WALK)
		body.play("walk", 0.4)
		visit_started.emit()
		return
	lonely_seconds = lonely_time - 3.0   # no good spot: try again in 3 seconds


# Pick a patrol point and walk there. Dormant: any point. Stalking: one of
# the points closest to the player, so she drifts towards you.
func go_to_next_point() -> void:
	if patrol_points == null or patrol_points.get_child_count() == 0:
		pause_left = 5.0
		return
	var choices := patrol_points.get_children().filter(func(p): return p != last_point)
	var player := get_tree().get_first_node_in_group("player") as Node3D
	# (Not while you're hidden: then she doesn't know where you are.)
	if get_mood() == Mood.STALKING and player != null and not player.is_hidden:
		# sort_custom sorts with our own rule: nearest to the player first.
		choices.sort_custom(func(a, b):
			return a.global_position.distance_to(player.global_position) < b.global_position.distance_to(player.global_position))
		choices = choices.slice(0, 3)
	elif tougher and player != null and GameState.by_difficulty(true, true, true, false):
		# A breather: when she's calm she wanders away from you. She comes back
		# with her next visit, or when she hears you. (31 Dec: with the chapel
		# still locked she only has a few rooms, and never left the playtester alone.)
		choices.sort_custom(func(a, b):
			return a.global_position.distance_to(player.global_position) > b.global_position.distance_to(player.global_position))
		choices = choices.slice(0, maxi(3, choices.size() / 2))
	var target: Node3D = choices.pick_random()
	last_point = target
	agent.target_position = target.global_position
	change_state(State.WALK)
	body.play("walk", 0.4)


# Walk to the patrol point farthest from the player.
func go_to_far_point() -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if patrol_points == null or patrol_points.get_child_count() == 0 or player == null:
		stand_still()
		return
	var far: Node3D = patrol_points.get_child(0)
	for point in patrol_points.get_children():
		if point.global_position.distance_to(player.global_position) > far.global_position.distance_to(player.global_position):
			far = point
	last_point = far
	agent.target_position = far.global_position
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


# --- Testing: switch her off completely (debug key X) ---
# (The "Explore" difficulty in Milestone 5 will use this too.)

# True when she's switched off (Explore difficulty, or debug key X).
# Other scripts can still call her functions then, so those check this first.
func is_switched_off() -> bool:
	return process_mode == Node.PROCESS_MODE_DISABLED


func toggle_switched_off() -> void:
	set_switched_off(process_mode != Node.PROCESS_MODE_DISABLED)


func set_switched_off(off: bool, announce: bool = true) -> void:
	# PROCESS_MODE_DISABLED stops all her scripts (and her children's).
	process_mode = Node.PROCESS_MODE_DISABLED if off else Node.PROCESS_MODE_INHERIT
	visible = not off
	$CollisionShape3D.disabled = off
	# Silence her humming and footsteps too.
	for sound in find_children("*", "AudioStreamPlayer3D", true, false):
		sound.stream_paused = off
	if announce:
		get_tree().call_group("hud", "show_message", "Ghost switched OFF (X)" if off else "Ghost switched ON (X)")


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
