# letter_drawer.gd
# The middle drawer of the desk in the Study. Four letter wheels hold it shut.
# Set the word, then press E on the drawer itself. The word is hidden in the
# letters her husband sent from the war.
#
# Put this node at the front of the desk. The drawer slides out along +Z.
extends Interactable

const LetterWheel := preload("res://scripts/puzzles/letter_wheel.gd")
const RATTLE := preload("res://assets/audio/sfx/objects/door_locked.ogg")
const OPEN := preload("res://assets/audio/sfx/objects/door_open.ogg")
const WOOD := preload("res://assets/materials/interior/dark_oak.tres")
const BRASS := preload("res://assets/materials/interior/brass_old.tres")
const SIZE := Vector3(0.92, 0.17, 0.34)     # width, height, depth
const SLIDE_OUT := 0.3

@export var word: String = "DAWN"
@export var contents: Node3D                # the note in the drawer
@export var clue_notes: Array[Node] = []
@export var noise_range: float = 9.0

var wheels: Array[Node] = []
var is_open := false


func _ready() -> void:
	build()
	if GameState.is_done(save_id()):
		is_open = true
		position += global_transform.basis.z * SLIDE_OUT
		close_wheels()
		return
	HiddenItem.set_reachable(contents, false)
	for note in clue_notes:
		if not GameState.has_read(note.note_id):
			note.helps_with.assign(["unlocked:" + name])


# The hints point at the letters first, and here once you have read them all.
func hint_events() -> Array[String]:
	if is_open:
		return []
	for note in clue_notes:
		if not GameState.has_read(note.note_id):
			return []
	return ["unlocked:" + name]


func get_prompt() -> String:
	return "Pull the drawer"


func interact(_player: Node) -> void:
	if is_open:
		return
	var set_word := ""
	for wheel in wheels:
		set_word += wheel.letter()
	if set_word == word:
		open()
	else:
		WorldSound.play(self, RATTLE, -5.0, 1.2)
		get_tree().call_group("ghost", "hear_noise", global_position, noise_range)
		get_tree().call_group("hud", "show_message", "Locked. Four letters hold it shut.")


func open() -> void:
	is_open = true
	GameState.mark_done(save_id())
	WorldSound.play(self, OPEN, -3.0, 1.4)
	close_wheels()
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "global_position", global_position + global_transform.basis.z * SLIDE_OUT, 0.9)
	await tween.finished
	HiddenItem.set_reachable(contents, true)
	GameState.report("unlocked:" + name)


# Nothing on the drawer can be used any more, and your look goes through it
# to what lies inside.
func close_wheels() -> void:
	enabled = false
	set_collision_layer_value(1, false)
	for i in wheels.size():
		wheels[i].enabled = false
		wheels[i].set_collision_layer_value(1, false)
		wheels[i].number = LetterWheel.LETTERS.find(word[i])
		wheels[i].show_number()


func build() -> void:
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(SIZE.x, SIZE.y, 0.03)
	add_child(shape)
	# Front, bottom, back and two sides: an open box.
	DiaryBook.box(self, Vector3(SIZE.x, SIZE.y, 0.025), Vector3.ZERO, WOOD)
	DiaryBook.box(self, Vector3(SIZE.x - 0.04, 0.012, SIZE.z), Vector3(0, -SIZE.y / 2 + 0.02, -SIZE.z / 2), WOOD)
	for side in [-1.0, 1.0]:
		DiaryBook.box(self, Vector3(0.015, SIZE.y * 0.7, SIZE.z), Vector3(side * (SIZE.x / 2 - 0.03), -0.015, -SIZE.z / 2), WOOD)
		DiaryBook.box(self, Vector3(0.09, 0.025, 0.03), Vector3(side * 0.33, 0, 0.025), BRASS)
	DiaryBook.box(self, Vector3(0.44, 0.125, 0.008), Vector3(0, 0, 0.014), BRASS)
	var places := ["first", "second", "third", "fourth"]
	for i in 4:
		var wheel := StaticBody3D.new()
		wheel.set_script(LetterWheel)
		wheel.name = "Wheel%d" % (i + 1)
		wheel.place_name = places[i]
		wheel.number = [5, 3, 6, 2][i]
		wheel.position = Vector3((i - 1.5) * 0.1, 0, 0.026)
		add_child(wheel)
		wheels.append(wheel)
