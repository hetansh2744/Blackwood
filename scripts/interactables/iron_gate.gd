# iron_gate.gd
# The iron gate at the top of the stairs on the east side. It works like a
# door (it extends door.gd), but once you unlock it, it swings open against
# the wall and stays there. The gate is built here in code.
#
# The origin is the hinge; the bars run along +Z, like on a door.
extends "res://scripts/interactables/door.gd"

const IRON := preload("res://assets/materials/interior/black_iron.tres")
const BRASS := preload("res://assets/materials/interior/brass_old.tres")

@export var width: float = 1.95
@export var height: float = 2.5


func _ready() -> void:
	build()
	super()
	if not locked:                     # unlocked in this save: already open
		rotation.y = closed_rotation - PI / 2
		stay_open()


func get_prompt() -> String:
	return "Unlock the iron gate" if key_id != "" and GameState.has_item(key_id) else "Look at the iron gate"


func try_unlock() -> void:
	super()
	if locked:
		return
	stay_open()
	WorldSound.play(self, OPEN_SOUND, 2.0, 0.6)
	swing_to(closed_rotation - PI / 2, 1.6)      # heavy, slow, and she hears it


# From now on it isn't a door any more, only a gate standing open.
func stay_open() -> void:
	is_open = true
	enabled = false
	set_collision_layer_value(1, false)
	remove_from_group("doors")


func doorway() -> Vector3:
	return global_position + Vector3(sin(closed_rotation), 0, cos(closed_rotation)) * width / 2.0


func build() -> void:
	var bars := 13
	for i in bars:
		var z := width * (i + 0.5) / bars
		DiaryBook.box(self, Vector3(0.026, height, 0.026), Vector3(0, height / 2, z), IRON)
		DiaryBook.box(self, Vector3(0.05, 0.08, 0.05), Vector3(0, height + 0.02, z), IRON).rotation.x = PI / 4
	for y in [0.3, 1.1, height - 0.2]:
		DiaryBook.box(self, Vector3(0.045, 0.05, width), Vector3(0, y, width / 2), IRON)
	# The lock, and a small plate with writing on both sides.
	DiaryBook.box(self, Vector3(0.07, 0.22, 0.14), Vector3(0, 1.1, width - 0.16), BRASS)
	DiaryBook.box(self, Vector3(0.05, 0.2, 0.5), Vector3(0, 1.45, width / 2), BRASS)
	for side in [-1.0, 1.0]:
		var words := Label3D.new()
		words.text = "THE BOY'S ROOMS\nNot after dark"
		words.font_size = 48
		words.pixel_size = 0.0011
		words.outline_size = 0
		words.shaded = true
		words.modulate = Color(0.03, 0.02, 0.01)
		words.position = Vector3(side * 0.027, 1.45, width / 2)
		words.rotation.y = side * PI / 2
		add_child(words)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(0.08, height, width)
	shape.position = Vector3(0, height / 2, width / 2)
	add_child(shape)
