# stingers.gd
# A "stinger" is a short burst of music that marks one moment:
#   - first sight:    the ghost comes into view after you haven't seen her
#                     for a while
#   - close call:     she walks right past your hiding spot, and then a
#                     soft falling tune (a "sigh") once she moves away
#   - objective done: two soft bell notes
# (The hunt has its own sting in ghost_sounds.gd.)
# They're kept rare on purpose: a scare you hear every minute stops working.
extends Node

const FIRST_SIGHT := preload("res://assets/audio/sfx/stingers/first_sight.ogg")
const CLOSE_CALL := preload("res://assets/audio/sfx/stingers/close_call.ogg")
const RELIEF := preload("res://assets/audio/sfx/stingers/close_call_relief.ogg")
const OBJECTIVE_DONE := preload("res://assets/audio/sfx/stingers/objective_done.ogg")

@export_group("First sight")
@export var first_sight_db: float = -6.0
## She must have been out of view this long (seconds) before it plays again.
@export var unseen_time: float = 60.0
## Any further away and she's lost in the dark: you wouldn't really notice her.
@export var sight_distance: float = 14.0

@export_group("Close call")
@export var close_call_db: float = -4.0
@export var close_distance: float = 4.0    # metres from your hiding spot
@export var relief_db: float = -7.0
@export var relief_distance: float = 7.0   # she's this far away again: phew
@export var reset_distance: float = 9.0    # she must go this far before it can play again

@export_group("Objective done")
@export var objective_db: float = -12.0

var scare_player: AudioStreamPlayer      # first sight + close call
var objective_player: AudioStreamPlayer
var time_unseen: float = 0.0
var close_call_ready: bool = true
var relief_waiting: bool = false   # she came close; the "sigh" plays when she leaves
var last_objective: Objective = null


func _ready() -> void:
	scare_player = make_player()
	objective_player = make_player()
	time_unseen = unseen_time   # the very first look at her counts
	# Wait one frame so the ObjectiveTracker has set itself up.
	await get_tree().process_frame
	var tracker := get_tree().get_first_node_in_group("objectives")
	if tracker:
		last_objective = tracker.get_current_objective()
		tracker.objective_changed.connect(_on_objective_changed.bind(tracker))


func make_player() -> AudioStreamPlayer:
	var new_player := AudioStreamPlayer.new()
	new_player.bus = "SFX"
	add_child(new_player)
	return new_player


func play_sound(speaker: AudioStreamPlayer, sound: AudioStream, volume_db: float) -> void:
	speaker.stream = sound
	speaker.volume_db = volume_db
	speaker.play()


# _physics_process, because "can I see her?" asks the physics engine.
func _physics_process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player")
	var ghost := get_tree().get_first_node_in_group("ghost") as GhostAI
	if player == null or ghost == null or ghost.is_switched_off():
		return
	check_first_sight(player, ghost, delta)
	check_close_call(player, ghost)


func check_first_sight(player: Node3D, ghost: GhostAI, delta: float) -> void:
	var sanity := player.get_node("Sanity")
	var distance := player.global_position.distance_to(ghost.global_position)
	# The sanity script already works out whether she's on your screen with
	# nothing in the way, so we ask it.
	var in_view: bool = ghost.body.is_visible_in_tree() \
			and distance < sight_distance and sanity.can_see(ghost)
	if not in_view:
		time_unseen += delta
		return
	# Hunts and the "right behind you" scare already have their own sounds.
	var has_own_sound := ghost.get_mood() == GhostAI.Mood.HUNTING or ghost.state == GhostAI.State.LURK
	if time_unseen >= unseen_time and not player.is_hidden and not has_own_sound:
		play_sound(scare_player, FIRST_SIGHT, first_sight_db)
	time_unseen = 0.0


func check_close_call(player: Node3D, ghost: GhostAI) -> void:
	var distance := player.global_position.distance_to(ghost.global_position)
	if distance > reset_distance:
		close_call_ready = true
	if player.is_hidden and close_call_ready and distance < close_distance \
			and ghost.body.is_visible_in_tree() and ghost.state != GhostAI.State.CATCH:
		close_call_ready = false
		relief_waiting = true
		play_sound(scare_player, CLOSE_CALL, close_call_db)

	# Left the hiding spot, or she grabbed you? Then there's nothing to sigh about.
	if not player.is_hidden or ghost.state == GhostAI.State.CATCH:
		relief_waiting = false
	elif relief_waiting and distance > relief_distance and ghost.body.is_visible_in_tree():
		relief_waiting = false
		play_sound(scare_player, RELIEF, relief_db)


# The text also changes for "fuses (1/3)", so compare the objective itself.
func _on_objective_changed(_text: String, tracker: Node) -> void:
	var current: Objective = tracker.get_current_objective()
	if current != last_objective:
		last_objective = current
		play_sound(objective_player, OBJECTIVE_DONE, objective_db)
