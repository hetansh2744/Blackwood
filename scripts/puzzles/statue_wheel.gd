# statue_wheel.gd
# An iron wheel on the side of the fountain. Each press of E turns the statue
# one eighth of a circle. It grinds loudly, so the ghost can hear it.
# Which way she should face is told by the inscription next to the wheel;
# loose_stone.gd asks this script whether it's right.
extends Interactable

const GRIND := preload("res://assets/audio/sfx/puzzles/stone_turn.ogg")

# What lies in each direction, starting at the gate and going round.
const FACING: Array[String] = [
	"the gate", "the shed", "the east fence", "the dark trees",
	"the mansion", "the dead garden", "the west fence", "the Conservatory",
]

@export var statue: Node3D
## The direction that unlocks the stone (0 = the gate, 4 = the mansion...).
@export var right_direction: int = 0
@export var start_direction: int = 4
@export var turn_time: float = 1.6        # seconds for one turn
@export var noise_range: float = 14.0     # the ghost hears the grinding this far away

## Set by loose_stone.gd: which objective this helps with, for the hints.
var helps_with: Array[String] = []
## Lets the hint system make it glint like a pickup (see hints.gd).
var item_id: String = "statue_wheel"
var direction: int = 0
var is_turning: bool = false
var sound := AudioStreamPlayer3D.new()


func _ready() -> void:
	sound.stream = GRIND
	sound.unit_size = 6.0
	sound.bus = "World"
	add_child(sound)
	direction = start_direction
	statue.rotation.y = angle_of(direction)


func hint_events() -> Array[String]:
	return helps_with


func angle_of(step: int) -> float:
	return step * TAU / FACING.size()     # TAU = a full circle


func get_prompt() -> String:
	if is_turning:
		return "Turning..."
	return "Turn the wheel (the statue faces %s)" % FACING[direction]


func interact(_player: Node) -> void:
	if is_turning:
		return
	is_turning = true
	direction = (direction + 1) % FACING.size()
	sound.pitch_scale = randf_range(0.9, 1.0)
	sound.play()
	get_tree().call_group("ghost", "hear_noise", global_position, noise_range)
	# Turn the statue and the wheel together. "as_relative" = add this much
	# to the angle it has now.
	var tween := create_tween().set_parallel()
	tween.tween_property(statue, "rotation:y", TAU / FACING.size(), turn_time).as_relative().set_trans(Tween.TRANS_SINE)
	tween.tween_property($Wheel, "rotation:z", -PI / 2.0, turn_time).as_relative().set_trans(Tween.TRANS_SINE)
	tween.chain().tween_callback(func(): is_turning = false)


func is_right() -> bool:
	return direction == right_direction and not is_turning


# The puzzle was solved in this save: show it solved.
func set_solved() -> void:
	direction = right_direction
	statue.rotation.y = angle_of(direction)
	enabled = false
