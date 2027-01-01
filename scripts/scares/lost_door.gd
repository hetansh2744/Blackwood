# lost_door.gd
# The nursery door that stands alone in the attic, with no wall around it.
# While you're in the room, something knocks on it from the other side. The
# light under the door goes out for as long as it knocks: it's standing there.
extends Node3D

const KNOCKS := preload("res://assets/audio/sfx/scares/three_knocks.ogg")
const RATTLE := preload("res://assets/audio/sfx/objects/door_locked.ogg")

@export var half_size := Vector2(6.8, 5.8)       # the room around the door, in metres
@export var room_middle := Vector2(0, 0.6)       # from the door to the middle of the room
@export var first_wait: float = 7.0              # seconds after you come in
@export var min_gap: float = 18.0
@export var max_gap: float = 34.0

var wait: float = 7.0
var was_inside: bool = false
var times: int = 0

@onready var knobs: Array[Node] = find_children("Knob*", "MeshInstance3D", false)
@onready var lights: Array[Node] = find_children("Seam*", "OmniLight3D", false)


func _ready() -> void:
	for lamp: OmniLight3D in lights:
		lamp.set_meta("normal", lamp.light_energy)


func _process(delta: float) -> void:
	var player: Node3D = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var away := to_local(player.global_position)
	var inside := absf(away.x - room_middle.x) < half_size.x and absf(away.z - room_middle.y) < half_size.y
	if inside and not was_inside:
		wait = first_wait if times == 0 else randf_range(min_gap, max_gap) * 0.5
	was_inside = inside
	if not inside:
		return
	wait -= delta
	if wait <= 0.0:
		wait = randf_range(min_gap, max_gap)
		knock()


func knock() -> void:
	times += 1
	set_light(0.0)
	await get_tree().create_timer(0.5).timeout
	WorldSound.play(self, KNOCKS, 2.0, 0.8)
	await get_tree().create_timer(1.9).timeout
	# Every second time it tries the knob as well.
	if times % 2 == 0:
		WorldSound.play(self, RATTLE, 0.0, 0.75)
		shake_knobs()
		await get_tree().create_timer(1.3).timeout
	set_light(1.0)


func set_light(part: float) -> void:
	var tween := create_tween().set_parallel()
	for lamp: OmniLight3D in lights:
		tween.tween_property(lamp, "light_energy", lamp.get_meta("normal") * part, 0.35)


func shake_knobs() -> void:
	for knob: Node3D in knobs:
		var tween := create_tween()
		for turn: float in [0.5, -0.4, 0.6, -0.5, 0.3, 0.0]:
			tween.tween_property(knob, "rotation:z", turn, 0.11)
