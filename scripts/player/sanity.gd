# sanity.gd
# The player's SANITY (Milestone 4, step 5). A child node of the Player.
#
# Sanity (0-100) drops when:
#   - the ghost is near you (the closer, the faster),
#   - you can SEE her on your screen,
#   - you stand in the dark with your flashlight off,
#   - she is hunting you.
# It slowly comes back after a few calm seconds (she's far away, your
# light is on, or you're tucked in a hiding spot with her nowhere near).
#
# As it drops: a heartbeat starts and speeds up, the screen wobbles and
# darkens at the edges, and whispers creep in. At ZERO she senses your
# fear and comes hunting for you.
extends Node

signal sanity_changed(value: float, max_value: float)

@export var max_sanity: float = 100.0
## Within this distance (metres) of her, sanity drains.
@export var near_range: float = 15.0
## Inside the mansion, when she's in another room, only this close counts. (31 Dec:
## in the basement she is nearly always within 15 m, two rooms away, so your
## sanity never came back.)
@export var near_range_walls: float = 5.0
## Drain per second right next to her (fades to almost nothing at near_range).
@export var near_drain: float = 5.0
## Drain per second while she's visible on your screen (and within see_range).
@export var see_drain: float = 4.0
@export var see_range: float = 25.0
## Drain per second in the dark with your flashlight off.
@export var dark_drain: float = 0.6
## Extra drain per second while she hunts you.
@export var hunt_drain: float = 1.0
## Sanity regained per second once you've been calm for calm_delay seconds.
@export var recover_rate: float = 2.5
@export var calm_delay: float = 3.0
## After she senses your fear at zero, sanity comes back to this.
@export var after_fear_sanity: float = 30.0
## Drain is multiplied by this while you're hidden (holding your breath).
@export var hidden_drain_factor: float = 0.4
## Seconds after a "fear" hunt before your fear can call her again.
@export var fear_cooldown: float = 60.0
## Seconds of peace after ANY hunt, before your fear can call her back.
## Hiding costs a lot of sanity, so without this she came back the moment you
## stepped out, even though you had just escaped her.
@export var fear_rest_after_hunt: float = 30.0

const HEARTBEAT := preload("res://assets/audio/sfx/heartbeat.ogg")
const EFFECT_SHADER := preload("res://assets/shaders/sanity_effect.gdshader")

var sanity: float = 100.0
var calm_time: float = 0.0
var fear_cooldown_left: float = 0.0
var beat_timer: float = 0.0
var pulse: float = 0.0
var player: CharacterBody3D
var heartbeat: AudioStreamPlayer
var effect: ShaderMaterial
var effect_rect: ColorRect


func _ready() -> void:
	player = get_parent()
	sanity = max_sanity
	# Sounds that play "in your head" (not from a place in the world).
	heartbeat = AudioStreamPlayer.new()
	heartbeat.stream = HEARTBEAT
	heartbeat.bus = "SFX"
	add_child(heartbeat)
	make_screen_effect()
	sanity_changed.emit(sanity, max_sanity)


# A full-screen rectangle that redraws the picture through our shader.
func make_screen_effect() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -1   # on top of the 3D world, but under the HUD
	add_child(layer)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	effect = ShaderMaterial.new()
	effect.shader = EFFECT_SHADER
	rect.material = effect
	layer.add_child(rect)
	rect.visible = false   # switched on only when sanity is low (saves work)
	effect_rect = rect


func _physics_process(delta: float) -> void:
	if player.is_caught:
		return
	fear_cooldown_left -= delta
	if is_hunted():
		fear_cooldown_left = maxf(fear_cooldown_left, fear_rest_after_hunt)
	var drain := get_drain()
	if player.is_hidden:
		drain *= hidden_drain_factor
	# Difficulty: gentler on Easy, harsher on Hard.
	drain *= GameState.by_difficulty(0.5, 0.6, 1.0, 1.3)
	if drain > 0.0:
		calm_time = 0.0
		sanity -= drain * delta
	else:
		calm_time += delta
		if calm_time > calm_delay:
			# Explore, Easy, Normal, Hard: 100 points in 20, 20, 29 or 40 seconds.
			sanity += recover_rate * GameState.by_difficulty(2.0, 2.0, 1.4, 1.0) * delta
	sanity = clampf(sanity, 0.0, max_sanity)
	if sanity <= 0.0 and not player.is_hidden and fear_cooldown_left <= 0.0:
		# She feels your fear... and comes for you. (Never while you're
		# hidden: hiding is how you escape a hunt, as the design doc says.)
		# (On Easy and Normal she only comes to look: see feel_fear().)
		get_tree().call_group("ghost", "feel_fear")
		sanity = after_fear_sanity
		fear_cooldown_left = fear_cooldown
	sanity_changed.emit(sanity, max_sanity)


func is_hunted() -> bool:
	var ghost := get_tree().get_first_node_in_group("ghost") as GhostAI
	return ghost != null and not ghost.is_switched_off() and ghost.get_mood() == GhostAI.Mood.HUNTING


# Add up everything scaring you right now (per second).
func get_drain() -> float:
	var drain := 0.0
	var ghost := get_tree().get_first_node_in_group("ghost") as GhostAI
	if ghost != null and ghost.body.is_visible_in_tree():   # (not while she's switched off)
		var distance := player.global_position.distance_to(ghost.global_position)
		var walls_help: bool = ghost.indoors and distance > near_range_walls and not same_room(ghost) and not nothing_between(ghost)
		if distance < near_range and not walls_help:
			drain += near_drain * (1.0 - distance / near_range)
		if distance < see_range and can_see(ghost):
			drain += see_drain
		if ghost.get_mood() == GhostAI.Mood.HUNTING:
			drain += hunt_drain
	if not player.flashlight.is_on and not player.is_hidden:
		drain += dark_drain
	return drain


# Is she on your screen, with nothing in the way?
func can_see(ghost: Node3D) -> bool:
	var camera: Camera3D = player.camera
	var her_chest := ghost.global_position + Vector3(0, 1.3, 0)
	return camera.is_position_in_frustum(her_chest) and nothing_between(ghost)


func same_room(ghost: Node3D) -> bool:
	var house := get_tree().get_first_node_in_group("route_finder")
	var up := Vector3(0, 1.0, 0)
	return house != null and house.room_at(player.global_position + up) == house.room_at(ghost.global_position + up)


# Is there open air between your eyes and her?
func nothing_between(ghost: Node3D) -> bool:
	var camera: Camera3D = player.camera
	var her_chest := ghost.global_position + Vector3(0, 1.3, 0)
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, her_chest)
	query.collision_mask = 1          # walls and trees (she's on layer 4, so not hit)
	query.exclude = [player.get_rid()]
	return player.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


# Effects update every drawn frame, so they're smooth.
func _process(delta: float) -> void:
	# fear: 0 while sanity is above 70, rising to 1 at zero sanity.
	var fear := clampf((70.0 - sanity) / 70.0, 0.0, 1.0)

	# Heartbeat: none when calm, a slow 50 bpm at first, up to ~105 bpm.
	# (The sound file is muffled so it's a thump, not a knock, but still
	# audible on laptop speakers, which can't play very deep sounds.)
	if fear > 0.0:
		beat_timer -= delta
		if beat_timer <= 0.0:
			beat_timer = 60.0 / lerpf(50.0, 105.0, fear)
			heartbeat.volume_db = lerpf(-12.0, 0.0, fear)
			heartbeat.play()
			pulse = 1.0
	pulse = maxf(pulse - delta * 5.0, 0.0)

	# (The whispers you hear at low sanity are in scripts/audio/whispers.gd.)

	# Screen effect.
	effect_rect.visible = fear > 0.0
	effect.set_shader_parameter("intensity", fear)
	effect.set_shader_parameter("pulse", pulse)
