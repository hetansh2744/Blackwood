# ghost_senses.gd
# The ghost's EYES and EARS (Milestone 4, step 2). This node sits at her
# eye height inside GhostAI. It only notices things and reports them;
# GhostAI decides what to do about it.
#
#   SIGHT:   she sees you if you are in front of her (inside her view cone),
#            close enough, and nothing solid is in the way. Your flashlight
#            makes you visible from much farther away; crouching makes you
#            harder to spot. Very close, she senses you even from behind.
#   HEARING: sprinting is loud, walking is quiet, crouching is almost
#            silent. Doors make noise too (door.gd calls hear_noise()).
#            Water makes every step louder, so walk round the puddles.
#   GLASS:   she can see you through glass and between fence bars.
#   HIDING:  inside a hiding spot you are invisible to her, unless she
#            was looking at you when you got in.
#
# New concept: a RAYCAST QUERY. We ask the physics engine "if I shoot an
# invisible line from her eyes to the player's eyes, what does it hit
# first?". If the first thing it hits is the player, nothing blocks her view.
extends Node3D

const Footsteps := preload("res://scripts/player/footsteps.gd")

## She can see this far (metres) when your flashlight is off.
## (These are the Normal values; ghost_ai.gd changes them for other difficulties.
## Hetansh, 22 Dec: 9 m with the flashlight on, 16 m on Hard.)
@export var sight_range_dark: float = 5.0
## ...and this far when your flashlight is on (a light in the dark is easy to spot).
@export var sight_range_flashlight: float = 9.0
## Crouching multiplies the sight range by this (0.6 = 40% shorter).
@export var crouch_sight_factor: float = 0.6
## How wide her view is, in degrees (180 would be everything in front of her).
@export var view_angle: float = 120.0
## Closer than this she notices you even behind her back.
@export var sense_radius: float = 2.0
## She only "saw you get in" a hiding spot if she was this close (metres).
@export var saw_hide_range: float = 15.0
## If she saw you hide, she can only find you again within this distance.
@export var hidden_find_range: float = 9.0
## How far each kind of footstep can be heard (metres).
@export var sprint_noise: float = 15.0
@export var walk_noise: float = 5.0
@export var crouch_noise: float = 1.2
## In water (puddles too) every step splashes: this many times as far.
@export var splash_factor: float = 2.2

## Emitted while she can see the player (about 10 times per second).
signal player_seen(player_position: Vector3)
## Emitted when she hears something. "position" is where the sound came from.
signal noise_heard(noise_position: Vector3)

var player: CharacterBody3D = null
var can_see_player: bool = false
var time_since_seen: float = 999.0     # seconds since she last saw the player
var saw_player_hide: bool = false      # true if she watched you get into a hiding spot
var check_timer: float = 0.0
var hear_cooldown: float = 0.0         # so footsteps don't spam her


func _physics_process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as CharacterBody3D
		if player != null:
			player.hiding_changed.connect(_on_player_hiding_changed)
		return

	time_since_seen += delta
	hear_cooldown -= delta
	# Checking 10 times a second is plenty, and cheaper than every frame.
	check_timer -= delta
	if check_timer <= 0.0:
		check_timer = 0.1
		can_see_player = check_sight()
		if can_see_player:
			time_since_seen = 0.0
			player_seen.emit(player.global_position)
		listen_to_footsteps()


# Returns true if she can see the player right now.
func check_sight() -> bool:
	if player.is_hidden:
		# Hidden players are invisible... unless she watched them get in,
		# and then only once she's near the hiding spot, in the same room.
		return saw_player_hide and global_position.distance_to(player.global_position) < hidden_find_range and is_watching_spot()

	var eyes := global_position
	var target: Vector3 = player.camera.global_position
	var to_player := target - eyes
	var distance := to_player.length()

	# 1. Close enough?
	var sight_range := sight_range_flashlight if player.flashlight.is_on else sight_range_dark
	if player.is_crouching:
		sight_range *= crouch_sight_factor
	if distance > sight_range:
		return false

	# 2. In front of her? (Skipped when you're right next to her.)
	if distance > sense_radius:
		# Her model faces +Z, so +Z (basis.z) is "forward" for her.
		var forward := global_transform.basis.z
		forward.y = 0.0
		var flat := Vector3(to_player.x, 0.0, to_player.z)
		if forward.angle_to(flat) > deg_to_rad(view_angle * 0.5):
			return false

	# 3. Nothing in the way? Shoot a ray from her eyes to the player's eyes.
	# Things in the "see_through" group (glass, iron fence bars) don't block
	# her view, so if the ray hits one we shoot again, ignoring it.
	var query := PhysicsRayQueryParameters3D.create(eyes, target)
	query.collision_mask = 1   # walls, trees, furniture and the player
	for attempt in 4:
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty():
			return false
		if hit.collider == player:
			return true
		if not hit.collider.is_in_group("see_through"):
			return false   # a wall or tree is in the way
		query.exclude = query.exclude + [hit.rid]
	return false


# Footsteps: the faster you move, the farther the sound carries.
func listen_to_footsteps() -> void:
	if hear_cooldown > 0.0 or player.is_hidden or not player.is_on_floor():
		return
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	if speed < 0.5:
		return   # standing still is silent
	var loudness := walk_noise
	if player.is_sprinting:
		loudness = sprint_noise
	elif player.is_crouching:
		loudness = crouch_noise
	if Footsteps.surface_under(player) == "water":
		loudness *= splash_factor
	if hear_noise(player.global_position, loudness):
		hear_cooldown = 0.5   # one footstep "report" every half second is enough


# Anything that makes a sound calls this (footsteps here, doors in door.gd
# through GhostAI.hear_noise). "loudness" = how many metres it carries.
# Returns true if she heard it.
func hear_noise(noise_position: Vector3, loudness: float) -> bool:
	if global_position.distance_to(noise_position) > loudness:
		return false
	noise_heard.emit(noise_position)
	return true


func _on_player_hiding_changed(is_hidden: bool) -> void:
	# She only knows where you hid if she was looking at you at that very
	# moment, close by and in the same room (and not just doing her "behind
	# you" scare). (Fix 28 Dec, Hetansh was caught while hidden: a glimpse half
	# a second earlier used to count, even from the next room, and then she
	# could grab you straight through the wall.)
	var ghost := get_parent()
	var close := global_position.distance_to(player.global_position) < saw_hide_range
	var lurking: bool = ghost.state == ghost.State.LURK
	# Hiding during your head start (while she screams) always works: it's your chance.
	var screaming: bool = ghost.state == ghost.State.SCREAM
	# On Easy and Normal it only counts while she's already chasing you. If she was
	# just looking at you, not hunting yet, your hiding place is safe. (31 Dec:
	# Hetansh hid at the altar before the hunt began, and she still knew where.)
	var chasing: bool = ghost.state == ghost.State.CHASE or GameState.by_difficulty(false, false, false, true)
	saw_player_hide = is_hidden and can_see_player and close and chasing and not lurking and not screaming and is_watching_spot()
	if is_hidden and not saw_player_hide:
		can_see_player = false   # out of sight from this moment on


# Is she in the same room as your hiding spot, with nothing between her eyes
# and the open floor in front of it?
func is_watching_spot() -> bool:
	var front: Vector3 = player.hiding_spot.exit_point.global_position
	# Inside the mansion: which room is she in, and which room are you in?
	var house := get_tree().get_first_node_in_group("route_finder")
	if house != null and house.room_at(global_position) != house.room_at(front + Vector3(0, 1.0, 0)):
		return false
	var query := PhysicsRayQueryParameters3D.create(global_position, front + Vector3(0, 1.3, 0))
	query.collision_mask = 1
	query.exclude = [player.get_rid()]
	for attempt in 4:
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty():
			return true
		if not hit.collider.is_in_group("see_through"):
			return false
		query.exclude = query.exclude + [hit.rid]
	return false


## She lost track of you (a hunt ended): forget that she saw you hide.
## (Fix 22 Dec: before, she remembered it forever, so walking past your
## hiding spot minutes later she "spotted" you and killed you.)
func forget_hiding() -> void:
	saw_player_hide = false
