# bookcase_door.gd
# A bookcase that is really a door. It rolls out of the wall when something
# happens, e.g. when the portraits in the Gallery hang right.
#
# This node stands where the bookcase stands (back against the wall, facing
# +Z). It comes forward first, then slides to its left (-X), in front of the
# bookcase next to it.
extends Node3D

const CASE_SCRIPT := preload("res://scripts/environment/bookcase.gd")
const RUMBLE := preload("res://assets/audio/sfx/puzzles/stone_push.ogg")
const CREAK := preload("res://assets/audio/sfx/objects/door_open.ogg")
const DEPTH := 0.43

@export var width: float = 0.94
@export var height: float = 2.8
@export var shelves: int = 6
@export var opens_on: String = "portraits_right"
@export var forward: float = 0.52
@export var aside: float = 1.02
## How far away she hears it.
@export var noise_range: float = 30.0

## The hint system reads these two, just like on an Interactable.
var enabled: bool = true
var hint_area: String = "One bookcase in the Study doesn't stand against a wall any more."
var mover := Node3D.new()


func _ready() -> void:
	add_to_group("hint_target")
	add_child(mover)
	var case := Node3D.new()
	case.set_script(CASE_SCRIPT)
	case.width = width
	case.height = height
	case.shelves = shelves
	mover.add_child(case)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(width, height, DEPTH)
	shape.position = Vector3(0, height / 2, DEPTH / 2)
	body.add_child(shape)
	mover.add_child(body)
	if GameState.event_count(opens_on) > 0:
		mover.position = Vector3(-aside, 0, forward)
	else:
		GameState.event_reported.connect(_on_event_reported)
	# She may walk through it: it must never pin her in a corner.
	await get_tree().process_frame
	var ghost := get_tree().get_first_node_in_group("ghost")
	if ghost != null:
		ghost.add_collision_exception_with(body)


func hint_events() -> Array[String]:
	return ["reached:BasementStairs"]


func _on_event_reported(event: String) -> void:
	if event != opens_on:
		return
	GameState.event_reported.disconnect(_on_event_reported)
	WorldSound.play(self, RUMBLE, 3.0, 0.75)
	WorldSound.play(self, CREAK, 0.0, 0.6)
	get_tree().call_group("ghost", "hear_noise", global_position, noise_range)
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(mover, "position:z", forward, 1.3)
	tween.tween_property(mover, "position:x", -aside, 2.2)
