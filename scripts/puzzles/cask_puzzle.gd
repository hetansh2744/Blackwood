# cask_puzzle.gd
# THE HOLLOW CASK, the first puzzle of Chapter 4. Twelve small casks with chalk
# numbers. The cellar book says which ones were emptied long ago, so the rest
# should be full. Knock on them and listen: a full cask gives a dull thud, an
# empty one rings. One that SHOULD be full rings too, and that's where the
# valve wheel is. Then knock its peg out (you need the mallet).
#
# The wrong peg: wine pours out all over the floor, and she hears it.
#
# Which cask it is, is chosen by chance every time the chapter starts. So
# after being caught you have to listen again.
extends Node3D

const FULL := [preload("res://assets/audio/sfx/puzzles/cask_full_1.ogg"), preload("res://assets/audio/sfx/puzzles/cask_full_2.ogg")]
const HOLLOW := [preload("res://assets/audio/sfx/puzzles/cask_hollow_1.ogg"), preload("res://assets/audio/sfx/puzzles/cask_hollow_2.ogg")]
const PEG_OUT := preload("res://assets/audio/sfx/puzzles/peg_out.ogg")
const POUR := preload("res://assets/audio/sfx/puzzles/wine_pour.ogg")
const IRON_DROP := preload("res://assets/audio/sfx/puzzles/iron_drop.ogg")
const PALE_WOOD := preload("res://assets/materials/world/old_wood.tres")
const WINE := preload("res://assets/materials/ritual/blood_pool.tres")
const CHALK_FONT := preload("res://assets/fonts/LaBelleAurore.ttf")

## The middle of each cask's front lid. Cask 1 is the first one. They all look
## towards +X.
@export var fronts: PackedVector3Array = []
## The casks the cellar book calls empty (their chalk numbers).
@export var empty_in_the_book: Array[int] = [2, 4, 5, 6, 9, 11]
@export var wheel: Node3D
@export var book: Node3D
@export var tool_id: String = "mallet"
@export var knock_noise: float = 6.0
@export var pour_noise: float = 26.0

var hollow: int = 0                       # the chalk number of the special one
var faces: Array[PuzzlePart] = []         # knock here
var pegs: Array[PuzzlePart] = []          # and knock this out
var knocked: Array[int] = []
var solved := false
var told := false                         # the guide only has to say it once


func _ready() -> void:
	for i in fronts.size():
		build_cask(i)
	# Opened in this save? Then we remember which one it was.
	for number in range(1, fronts.size() + 1):
		if GameState.is_done(save_id(number)):
			hollow = number
			solved = true
	if solved:
		put_wheel_down()
		for peg in pegs:
			peg.set_usable(false)
		return
	hollow = should_be_full().pick_random()
	HiddenItem.set_reachable(wheel, false)
	GameState.event_reported.connect(_on_event_reported)
	update_hints()


func _on_event_reported(_event: String) -> void:
	if is_inside_tree():
		update_hints()


func save_id(number: int) -> String:
	return "%s:%d" % [get_path(), number]


func should_be_full() -> Array:
	return range(1, fronts.size() + 1).filter(func(number): return not number in empty_in_the_book)


# On Explore and Easy the arrow leads you: first the book, then the casks that
# should be full, one by one, and once you've heard the hollow one, its peg.
func update_hints() -> void:
	var help: Array[String] = ["picked:valve_wheel"]
	var none: Array[String] = []
	var has_read := GameState.has_read(book.note_id)
	book.helps_with = none if has_read or solved else help
	for i in faces.size():
		var number := i + 1
		var worth_a_try := has_read and not solved and not hollow in knocked \
				and number in should_be_full() and not number in knocked
		faces[i].hints = help if worth_a_try else none
		pegs[i].hints = help if not solved and number == hollow and hollow in knocked and GameState.has_item(tool_id) else none
	check_found_it()


func sounds_hollow(number: int) -> bool:
	return number == hollow or number in empty_in_the_book


func knock(number: int) -> void:
	var part := faces[number - 1]
	WorldSound.play(part, (HOLLOW if sounds_hollow(number) else FULL).pick_random(), 2.0)
	get_tree().call_group("ghost", "hear_noise", part.global_position, knock_noise)
	if not number in knocked:
		knocked.append(number)
	say_what_it_means(number)
	update_hints()


# Hearing the difference is one thing, knowing what to do with it is another.
# So the text says what each sound MEANS. On Hard there is no text at all, and
# on Normal only for the hollow ones: is this the odd one, or a known empty one?
func say_what_it_means(number: int) -> void:
	if solved or GameState.by_difficulty(false, false, false, true):
		return
	var words := GameState.by_difficulty(true, true, false, false) as bool
	var text := ""
	if not GameState.has_read(book.note_id):
		text = "Which ones should be full? The book on the table by the stairs might say."
		if words:
			text = "Cask %d sounds %s. %s" % [number, "hollow" if sounds_hollow(number) else "full", text]
	elif number == hollow:
		text = "Cask %d is hollow, but the book says it's full. Something else is in there! " % number
		text += "Knock out the peg." if GameState.has_item(tool_id) else "You need a mallet to knock out the peg."
	elif number in empty_in_the_book:
		text = "Cask %d is hollow, but the book says it was emptied long ago. Not this one." % number
	elif words:
		text = "Cask %d is full, just like the book says." % number
	if text != "":
		get_tree().call_group("hud", "show_message", text, 4.5)


# You have read the book AND heard the odd one: then the guide says what next.
func check_found_it() -> void:
	if solved or told or not hollow in knocked or not GameState.has_read(book.note_id):
		return
	told = true
	GameState.report("hollow_found")


func knock_peg_out(number: int) -> void:
	if solved:
		return
	var peg := pegs[number - 1]
	if not GameState.has_item(tool_id):
		var where := " Is there a workbench down here?"
		get_tree().call_group("hud", "show_message", "The peg is hammered in tight. You need something heavy, like a mallet." + GameState.by_difficulty(where, where, where, ""), 4.5)
		return
	peg.set_usable(false)
	peg.get_node("Peg").visible = false
	WorldSound.play(peg, PEG_OUT, 0.0)
	if number == hollow:
		open_the_hollow_one(number)
	elif number in empty_in_the_book:
		get_tree().call_group("ghost", "hear_noise", peg.global_position, 12.0)
		get_tree().call_group("hud", "show_message", "Nothing but dust. The book says this one was emptied long ago. Find one that should be FULL, but sounds hollow.", 5.5)
	else:
		pour(peg)
		get_tree().call_group("ghost", "hear_noise", peg.global_position, pour_noise)
		get_tree().call_group("hud", "show_message", "It was full. She must have heard that.", 3.5)


func open_the_hollow_one(number: int) -> void:
	solved = true
	GameState.mark_done(save_id(number))
	for peg in pegs:
		peg.set_usable(false)
	get_tree().call_group("ghost", "hear_noise", global_position, 10.0)
	await get_tree().create_timer(0.45).timeout
	put_wheel_down()
	if is_instance_valid(wheel):
		WorldSound.play(wheel, IRON_DROP, 0.0)
	get_tree().call_group("hud", "show_message", "No wine. Something iron slides out onto the floor.", 4.0)
	GameState.report("cask_open")


# The wheel lies on the floor in front of the hollow cask.
func put_wheel_down() -> void:
	if not is_instance_valid(wheel):
		return
	wheel.global_position = to_global(fronts[hollow - 1]) * Vector3(1, 0, 1) + Vector3(0.38, 0.03, 0.05)
	HiddenItem.set_reachable(wheel, true)


# --- Building it ---

func build_cask(i: int) -> void:
	var number := i + 1
	var face := PuzzlePart.make("Knock on cask %d" % number, Vector3(0.64, 0.5, 0.1))
	face.name = "Cask%d" % number
	face.hint_area = "The casks along the west side of the wine cellar have numbers. The book on the table knows them."
	add_child(face)
	face.position = fronts[i] + Vector3(0, 0.12, 0)
	face.rotation.y = PI / 2                  # its front looks towards +X
	face.used.connect(knock.bind(number))
	faces.append(face)
	var chalk := Label3D.new()
	chalk.text = str(number)
	chalk.font = CHALK_FONT
	chalk.font_size = 96
	chalk.pixel_size = 0.0022
	chalk.modulate = Color(0.72, 0.7, 0.64, 0.85)
	chalk.outline_size = 0
	chalk.shaded = true                       # dark when no light falls on it
	chalk.position = Vector3(0, 0.02, 0.004)
	face.add_child(chalk)

	var part := PuzzlePart.make("Knock out the peg of cask %d" % number, Vector3(0.24, 0.24, 0.16))
	part.name = "Peg%d" % number
	part.hint_area = "One of the casks rang like a bell, and the book says it's full."
	add_child(part)
	part.position = fronts[i] + Vector3(0.03, -0.28, 0)
	part.rotation.y = PI / 2
	part.used.connect(knock_peg_out.bind(number))
	pegs.append(part)
	var wood := CylinderMesh.new()
	wood.top_radius = 0.03
	wood.bottom_radius = 0.022
	wood.height = 0.1
	wood.radial_segments = 10
	var peg := DiaryBook.add(part, wood, Vector3(0, 0, 0.01), PALE_WOOD)
	peg.name = "Peg"
	peg.rotation.x = PI / 2


# Wine shoots out in a thin stream, and a dark red puddle grows on the floor.
func pour(peg: Node3D) -> void:
	WorldSound.play(peg, POUR, 2.0)
	var stream := CylinderMesh.new()
	stream.top_radius = 0.012
	stream.bottom_radius = 0.02
	stream.height = 0.36
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.16, 0.01, 0.015)
	red.roughness = 0.1
	var jet := DiaryBook.add(peg, stream, Vector3(0, -0.16, 0.13), red)
	jet.rotation.x = -0.5
	var flat := PlaneMesh.new()
	flat.size = Vector2(1.5, 1.3)
	var puddle := DiaryBook.add(self, flat, to_local(peg.global_position * Vector3(1, 0, 1)) + Vector3(0.5, 0.009, 0), WINE)
	puddle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	puddle.rotation.y = randf_range(-0.5, 0.5)
	puddle.scale = Vector3(0.1, 1, 0.1)
	var tween := create_tween()
	tween.tween_property(puddle, "scale", Vector3.ONE, 5.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(jet, "scale", Vector3(0.2, 1, 0.2), 4.0)
	tween.tween_callback(jet.queue_free)
