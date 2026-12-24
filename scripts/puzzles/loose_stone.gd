# loose_stone.gd
# A stone in the fountain wall that sits a little loose. Push it while the
# statue faces the right way and it slides out like a drawer, with something
# inside. Push it at the wrong time and it only knocks (she may hear that).
extends Interactable

const PUSH := preload("res://assets/audio/sfx/puzzles/stone_push.ogg")

@export var wheel: Node3D                  # the statue_wheel.gd that must be right
@export var contents: Node3D               # the pickup inside, placed where the drawer ends up
@export var clue_note: Node3D              # the note that explains the puzzle (can be empty)
@export var slide_distance: float = 0.27   # metres
@export var noise_range: float = 8.0
@export_multiline var stuck_message: String = "It moves a little, then stops. Maybe the statue has to face another way."

var is_open: bool = false
var sound := AudioStreamPlayer3D.new()


func _ready() -> void:
	sound.stream = PUSH
	sound.bus = "World"
	add_child(sound)
	if GameState.is_done(save_id()):
		is_open = true
		slide_out()
		set_open_state()
		wheel.set_solved()
	else:
		HiddenItem.set_reachable(contents, false)
		wheel.helps_with = contents.hint_events()
		if clue_note != null:
			clue_note.helps_with = contents.hint_events()


func get_prompt() -> String:
	return "Push the loose stone"


func interact(_player: Node) -> void:
	if is_open:
		return
	sound.play()
	if not wheel.is_right():
		get_tree().call_group("ghost", "hear_noise", global_position, noise_range)
		get_tree().call_group("hud", "show_message", stuck_message)
		return
	is_open = true
	GameState.mark_done(save_id())
	get_tree().call_group("hud", "show_message", "Something clicks, and the stone slides out.")
	wheel.enabled = false
	contents.visible = true
	var tween := create_tween()
	tween.tween_method(set_slide, 0.0, 1.0, 1.4).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(set_open_state)


# 0 = pushed in, 1 = all the way out. Only the drawer moves, not the body.
func set_slide(amount: float) -> void:
	$Drawer.position.z = slide_distance * amount


func slide_out() -> void:
	set_slide(1.0)


func set_open_state() -> void:
	enabled = false
	set_collision_layer_value(1, false)   # so your look reaches the thing inside
	wheel.helps_with.clear()
	if clue_note != null:
		clue_note.helps_with.clear()
	HiddenItem.set_reachable(contents, true)
