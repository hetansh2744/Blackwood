# rolling_ladder.gd
# The library ladder. It hangs on a brass rail and rolls along the shelves.
#   - Stand BESIDE it and press E: you push it away from you. It squeaks,
#     and she can hear that.
#   - Stand IN FRONT of it and press E: you climb, but only where the railing
#     upstairs has a gap.
# While you climb, this script moves the player instead of player.gd.
extends Interactable

const SQUEAK := preload("res://assets/audio/sfx/scares/creak.ogg")
const STEPS: Array[AudioStream] = [
	preload("res://assets/audio/sfx/footsteps/wood_1.ogg"), preload("res://assets/audio/sfx/footsteps/wood_3.ogg"),
	preload("res://assets/audio/sfx/footsteps/wood_5.ogg")]

@export var rail_from: float = -24.6       # how far it can roll (world Z)
@export var rail_to: float = -16.5
@export var gap_z: float = -23.55          # where the railing is open
@export var push_length: float = 1.3       # metres for each push
@export var upstairs_y: float = 3.26       # height of the upper walkway
@export var top_part: Interactable         # press E on this upstairs to climb down
@export var noise_range: float = 11.0

var busy := false                          # rolling, or somebody is on it


func _ready() -> void:
	top_part.used.connect(climb.bind(false))
	# She walks past it. It must never block her way.
	await get_tree().process_frame
	var ghost := get_tree().get_first_node_in_group("ghost")
	if ghost != null:
		ghost.add_collision_exception_with(self)


func at_gap() -> bool:
	return absf(global_position.z - gap_z) < 0.1


# Beside the ladder = pushing, in front of it = climbing.
func is_beside() -> bool:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	return player != null and absf(player.global_position.z - global_position.z) > 0.6


func get_prompt() -> String:
	return "Push the ladder" if is_beside() else "Climb the ladder"


# The arrow leads here when a diary is on the other floor than you are: up
# while there is still one upstairs, down again when you have them all.
func hint_events() -> Array[String]:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return []
	var some_left_upstairs := false
	for diary in get_tree().get_nodes_in_group("diaries"):
		if diary.global_position.y > 2.0 and not diary.is_queued_for_deletion():
			some_left_upstairs = true
	var player_is_upstairs := player.global_position.y > 2.0
	if player_is_upstairs != some_left_upstairs:
		return ["picked:diary", "alcove_open"] if player_is_upstairs else ["picked:diary"]
	return []


func interact(player: Node) -> void:
	if busy:
		return
	if is_beside():
		push(-signf(player.global_position.z - global_position.z))
	elif at_gap():
		climb(true)
	else:
		get_tree().call_group("hud", "show_message", "The railing is in the way up there. It's open further along: the ladder has to go there.", 4.0)


func push(way: float) -> void:
	var goal := clampf(global_position.z + way * push_length, rail_from, rail_to)
	# Close to the gap it clicks into place.
	if absf(goal - gap_z) < push_length * 0.55 and not at_gap():
		goal = gap_z
	if absf(goal - global_position.z) < 0.05:
		get_tree().call_group("hud", "show_message", "It won't go any further.")
		return
	busy = true
	WorldSound.play(self, SQUEAK, -5.0, randf_range(1.5, 1.75))
	get_tree().call_group("ghost", "hear_noise", global_position, noise_range)
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "global_position:z", goal, 1.1)
	await tween.finished
	busy = false
	if at_gap():
		get_tree().call_group("hud", "show_message", "It clicks into place, right under the gap in the railing.", 3.0)


func climb(up: bool) -> void:
	if busy:
		return
	busy = true
	var player: CharacterBody3D = get_tree().get_first_node_in_group("player")
	var z := global_position.z
	var x := global_position.x
	var way: Array[Vector3] = [
		Vector3(x + 0.55, 0.02, z),                 # at the foot
		Vector3(x + 0.12, upstairs_y - 0.1, z),     # at the top
		Vector3(x - 1.05, upstairs_y, z)]           # on the walkway
	if not up:
		way.reverse()
	player.set_physics_process(false)               # we do the moving now (you can still look)
	player.velocity = Vector3.ZERO
	player.interaction_prompt_changed.emit("")
	player.last_prompt = ""
	var walked := 0.0
	for goal in way:
		while player.global_position.distance_to(goal) > 0.02 and not player.is_caught:
			if get_tree().paused:                   # pause menu open: hang on
				await get_tree().physics_frame
				continue
			var step := (1.5 if absf(goal.y - player.global_position.y) > 0.3 else 2.2) * get_physics_process_delta_time()
			player.global_position = player.global_position.move_toward(goal, step)
			walked += step
			if walked > 0.55:                       # a hand on the next rung
				walked = 0.0
				WorldSound.play(self, STEPS.pick_random(), -9.0, randf_range(1.05, 1.25))
			await get_tree().physics_frame
	player.set_physics_process(true)
	busy = false
