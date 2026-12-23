# lock_box.gd
# A small wooden box with three number wheels. Set the right code, then
# press E on the box itself to try the latch. Right: the lid swings open and
# whatever is inside can be taken. Wrong: it rattles, and the ghost can hear.
#
# The thing inside is a normal pickup placed in the level. Point "contents"
# at it: it stays hidden and out of reach until the box is open.
# The clues are brass plates with a number on them (number_plate.gd).
extends Interactable

const NumberDial := preload("res://scripts/puzzles/number_dial.gd")
const LATCH := preload("res://assets/audio/sfx/ui/watch_tick.ogg")
const CREAK := preload("res://assets/audio/sfx/scares/creak.ogg")
const WOOD := preload("res://assets/materials/world/old_wood.tres")

@export var code: Array[int] = [4, 7, 2]
@export var contents: Node3D
## What you're told when the latch won't open.
@export_multiline var locked_message: String = "Locked. Three number wheels hold the latch."
@export var noise_range: float = 8.0       # a wrong try rattles: she hears it this far away

const SIZE := Vector3(0.44, 0.2, 0.28)     # width, height, depth in metres
const PLANK := 0.02                        # how thick the wood is

var dials: Array[Node] = []
var lid := Node3D.new()                    # sits on the hinge, so turning it opens the lid
var is_open: bool = false
var sound := AudioStreamPlayer3D.new()


func _ready() -> void:
	build_box()
	build_dials()
	sound.bus = "World"
	add_child(sound)
	if GameState.is_done(save_id()):
		# Already opened in this save.
		is_open = true
		enabled = false
		lid.rotation.x = deg_to_rad(-105)
		remove_dials()
	else:
		set_contents_reachable(false)


func hint_events() -> Array[String]:
	if is_open:
		return []
	# While the key is still inside, the arrow should lead to the box.
	var events: Array[String] = ["tried_locked:" + name]
	if contents != null and is_instance_valid(contents):
		events.append_array(contents.hint_events())
	return events


func get_prompt() -> String:
	return "Try the latch"


func interact(_player: Node) -> void:
	if is_open:
		return
	if is_code_right():
		open()
	else:
		sound.stream = LATCH
		sound.pitch_scale = 0.4
		sound.play()
		get_tree().call_group("ghost", "hear_noise", global_position, noise_range)
		get_tree().call_group("hud", "show_message", locked_message)
		GameState.report("tried_locked:" + name)


func is_code_right() -> bool:
	for i in dials.size():
		if dials[i].number != code[i]:
			return false
	return true


func open() -> void:
	is_open = true
	enabled = false
	GameState.mark_done(save_id())
	GameState.report("unlocked:" + name)
	sound.stream = CREAK
	sound.pitch_scale = 1.3
	sound.play()
	remove_dials()
	# A tween changes a value smoothly over time: here, the lid's angle.
	var tween := create_tween()
	tween.tween_property(lid, "rotation:x", deg_to_rad(-105), 1.2).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(set_contents_reachable.bind(true))
	set_contents_visible(true)


# The wheels stay where they are, but can't be turned any more.
func remove_dials() -> void:
	for dial in dials:
		dial.enabled = false


func set_contents_visible(on: bool) -> void:
	if contents != null and is_instance_valid(contents):
		contents.visible = on


func set_contents_reachable(on: bool) -> void:
	set_contents_visible(on)
	if contents != null and is_instance_valid(contents):
		contents.enabled = on
		# Layer 1 is what the player's look-ray sees. No layer = can't be seen.
		contents.set_collision_layer_value(1, on)


# --- Building it from simple boxes ---

func build_box() -> void:
	var shape := CollisionShape3D.new()
	var solid := BoxShape3D.new()
	solid.size = SIZE
	shape.shape = solid
	shape.position.y = SIZE.y / 2.0
	add_child(shape)
	var half := SIZE / 2.0
	# Bottom and four sides: hollow, so you can see the key inside.
	add_plank(self, Vector3(SIZE.x, PLANK, SIZE.z), Vector3(0, PLANK / 2.0, 0))
	add_plank(self, Vector3(SIZE.x, SIZE.y, PLANK), Vector3(0, half.y, half.z - PLANK / 2.0))
	add_plank(self, Vector3(SIZE.x, SIZE.y, PLANK), Vector3(0, half.y, -half.z + PLANK / 2.0))
	for side in [-1.0, 1.0]:
		add_plank(self, Vector3(PLANK, SIZE.y, SIZE.z), Vector3(side * (half.x - PLANK / 2.0), half.y, 0))
	# The lid hangs on its back edge.
	lid.position = Vector3(0, SIZE.y, -half.z)
	add_child(lid)
	add_plank(lid, Vector3(SIZE.x + 0.02, PLANK, SIZE.z + 0.02), Vector3(0, PLANK / 2.0, half.z))


func add_plank(parent: Node3D, size: Vector3, where: Vector3) -> void:
	var plank := MeshInstance3D.new()
	plank.mesh = BoxMesh.new()
	plank.mesh.size = size
	plank.material_override = WOOD
	plank.position = where
	parent.add_child(plank)


func build_dials() -> void:
	var names := ["first", "second", "third"]
	for i in 3:
		var dial := StaticBody3D.new()
		dial.set_script(NumberDial)
		dial.place_name = names[i]
		dial.position = Vector3((i - 1) * 0.1, SIZE.y / 2.0, SIZE.z / 2.0 + 0.01)
		add_child(dial)
		dials.append(dial)
