# lullaby_piano.gd
# EDMUND'S LULLABY. Seven keys of the grand piano have a paper letter (A to
# G), from Edmund's lessons. Three torn pages, one in each east room, have
# three letters each. The candle drawn on every page burns down, which tells
# you the order of the pages.
#
# Play the nine notes in a row. One wrong note, and you start again. She hears
# every note, and she knows this song: when it's finished, she comes. A small
# drawer under the keys slides open, with the Study key in it.
#
# This node stands in the same place as the piano; the keyboard faces +Z.
extends Node3D

const NOTE := preload("res://assets/audio/sfx/puzzles/piano_note.ogg")       # the note A
const WRONG := preload("res://assets/audio/sfx/scares/piano_slam.ogg")
const SONG := preload("res://assets/audio/sfx/scares/piano_lullaby.ogg")
const SLIDE := preload("res://assets/audio/sfx/scares/creak.ogg")
const WOOD := preload("res://assets/materials/interior/dark_oak.tres")
const BRASS := preload("res://assets/materials/interior/brass_old.tres")

const LETTERS := "ABCDEFG"
## How many half steps each letter is above the A.
const HALF_STEPS: Array[int] = [0, 2, 3, 5, 7, 8, 10]
const GAP := 0.088                 # metres between two letters
const DRAWER_OUT := 0.24

@export var right_notes: String = "ACEDCBCAE"
@export var contents: Node3D               # the key in the drawer
@export var pages_needed: int = 3
@export var note_noise: float = 9.0        # how far she hears one note
@export var wrong_noise: float = 18.0
@export var song_noise: float = 60.0       # she hears this anywhere

var parts: Array[PuzzlePart] = []
var keys: Array[MeshInstance3D] = []
var progress := 0                          # how many notes in a row were right
var solved := false
var drawer := Node3D.new()


func _ready() -> void:
	for i in LETTERS.length():
		build_key(i)
	build_drawer()
	solved = GameState.is_done(save_id())
	if solved:
		drawer.position.z = DRAWER_OUT
	else:
		HiddenItem.set_reachable(contents, false)
	GameState.event_reported.connect(func(_event): update_hints())
	update_hints()


func save_id() -> String:
	return str(get_path())


# The hints lead to the piano once you have all the pages.
func update_hints() -> void:
	for part in parts:
		part.hints.clear()
		if not solved and GameState.event_count("picked:music_page") >= pages_needed:
			part.hints.append("lullaby_played")


func press(i: int) -> void:
	# pitch 2^(half steps / 12): twelve half steps higher is exactly twice as fast.
	WorldSound.play(parts[i], NOTE, 2.0, pow(2.0, HALF_STEPS[i] / 12.0))
	var dip := create_tween()
	dip.tween_property(keys[i], "position:y", keys[i].position.y - 0.009, 0.05)
	dip.tween_property(keys[i], "position:y", 0.7225, 0.25)
	if solved:
		return
	get_tree().call_group("ghost", "hear_noise", global_position, note_noise)
	if LETTERS[i] == right_notes[progress]:
		progress += 1
		if progress == right_notes.length():
			finish()
		return
	# Wrong. (If it's the first note of the song, it counts as a new start.)
	var had := progress
	progress = 1 if LETTERS[i] == right_notes[0] else 0
	if had >= 3:
		WorldSound.play(self, WRONG, -4.0, 1.1)
		get_tree().call_group("ghost", "hear_noise", global_position, wrong_noise)
		get_tree().call_group("hud", "show_message", "A wrong note. The strings growl, and go quiet. From the beginning.", 4.0)


func finish() -> void:
	solved = true
	GameState.mark_done(save_id())
	await get_tree().create_timer(1.3).timeout
	WorldSound.play(self, SONG, 6.0)
	get_tree().call_group("hud", "show_message", "The piano plays on without you. She knows that song. Hide!", 6.0)
	WorldSound.play(drawer, SLIDE, -2.0, 1.4)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(drawer, "position:z", DRAWER_OUT, 1.4)
	await tween.finished
	HiddenItem.set_reachable(contents, true)
	GameState.report("lullaby_played")
	# A few seconds to take the key and find a place to hide.
	await get_tree().create_timer(4.0).timeout
	get_tree().call_group("ghost", "hear_noise", global_position, song_noise)


# --- Building it ---

func build_key(i: int) -> void:
	var x := (i - 3) * GAP
	var part := PuzzlePart.make("Play the note " + LETTERS[i], Vector3(GAP - 0.004, 0.26, 0.24))
	part.name = "Key" + LETTERS[i]
	part.position = Vector3(x, 0.82, -0.08)
	part.hint_area = "Some keys of the piano have letters on them."
	add_child(part)
	part.used.connect(press.bind(i))
	parts.append(part)
	var ivory := StandardMaterial3D.new()
	ivory.albedo_color = Color(0.5, 0.45, 0.34)
	ivory.roughness = 0.4
	keys.append(DiaryBook.box(self, Vector3(0.0235, 0.009, 0.152), Vector3(x, 0.7225, -0.1), ivory))
	# The paper letter on the board behind the keys.
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color(0.55, 0.49, 0.36)
	var tag := DiaryBook.box(self, Vector3(0.055, 0.065, 0.002), Vector3(x, 0.815, -0.177), paper)
	tag.rotation.z = [0.05, -0.04, 0.02, -0.07, 0.03, 0.06, -0.03][i]
	var letter := Label3D.new()
	letter.text = LETTERS[i]
	letter.font_size = 96
	letter.pixel_size = 0.0005
	letter.outline_size = 0
	letter.shaded = true
	letter.modulate = Color(0.05, 0.03, 0.03)
	letter.position = Vector3(x, 0.812, -0.175)
	add_child(letter)


# A flat drawer under the right end of the keyboard. Shut, you only see wood.
func build_drawer() -> void:
	add_child(drawer)
	var black := StandardMaterial3D.new()      # the same black as the piano, so you don't notice it
	black.albedo_color = Color(0.012, 0.011, 0.012)
	black.roughness = 0.28
	var middle := Vector3(0.56, 0.575, -0.13)
	DiaryBook.box(drawer, Vector3(0.26, 0.008, 0.26), middle + Vector3(0, -0.036, 0), WOOD)
	DiaryBook.box(drawer, Vector3(0.27, 0.08, 0.012), middle + Vector3(0, 0, 0.13), black)
	for side in [-1.0, 1.0]:
		DiaryBook.box(drawer, Vector3(0.01, 0.07, 0.26), middle + Vector3(side * 0.13, -0.003, 0), WOOD)
	DiaryBook.box(drawer, Vector3(0.018, 0.012, 0.014), middle + Vector3(0, 0, 0.142), BRASS)
