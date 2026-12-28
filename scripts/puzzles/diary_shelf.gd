# diary_shelf.gd
# The bookcase that isn't one. One of its shelves has four empty places. Put
# Augusta's four diaries there in the order of her life, and the whole case
# rolls back into the wall: a secret alcove, and a hiding place from then on.
#
# Press E on a place to put a diary there; press again to swap it for another.
# When the fourth goes in, the shelf checks them. Wrong order = they are all
# pushed out with a crash, and she hears it.
#
# The case faces +Z. It slides back (-Z) and then to the left (-X).
extends Node3D

const CASE_SCRIPT := preload("res://scripts/environment/bookcase.gd")
const BRASS := preload("res://assets/materials/interior/brass_old.tres")
const PLACE_SOUND := preload("res://assets/audio/sfx/objects/door_close.ogg")
const CRASH := preload("res://assets/audio/sfx/scares/picture_crash.ogg")
const STONE := preload("res://assets/audio/sfx/puzzles/stone_push.ogg")

const SHELF := 3                       # which shelf has the four places
const PLACES := 4
# The order you go through them when you press E again and again. It's mixed up
# on purpose: pressing E once on each place must not solve it.
const BAG_ORDER: Array[String] = ["cap", "candle", "ring", "cradle"]
const GAP := 0.29                      # metres between two places
const BACK := 0.62                     # how far it slides back...
const ASIDE := 1.45                    # ...and how far to the side

@export var right_order: Array[String] = ["ring", "cradle", "cap", "candle"]
@export var contents: Node3D           # the key in the alcove
@export var hide_spot: Node3D          # the bench in the alcove
@export var noise_range: float = 14.0

var mover := Node3D.new()              # everything that slides
var parts: Array[PuzzlePart] = []
var placed: Array[String] = ["", "", "", ""]
var books: Array[Node3D] = [null, null, null, null]
var is_open := false
var busy := false
var tween: Tween


func _ready() -> void:
	add_child(mover)
	build()
	if GameState.is_done(save_id()):
		is_open = true
		mover.position = open_position()
		for i in PLACES:
			show_book(i, right_order[i])
			parts[i].set_usable(false)
	else:
		HiddenItem.set_reachable(contents, false)
		HiddenItem.set_reachable(hide_spot, false)
		GameState.inventory_changed.connect(update_prompts)
		update_prompts()
	await get_tree().process_frame
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		player.hiding_changed.connect(_on_hiding_changed.bind(player))


func save_id() -> String:
	return str(get_path())


func open_position() -> Vector3:
	return Vector3(-ASIDE, 0, -BACK)


# --- Putting the diaries in ---

# The diaries you carry that are not on the shelf yet. (They stay in your bag
# until the puzzle is solved, so a saved game can never lose one.)
func diaries_left() -> Array[String]:
	var left: Array[String] = []
	for kind in BAG_ORDER:
		if GameState.has_item("diary_" + kind) and not kind in placed:
			left.append(kind)
	return left


func use_place(i: int) -> void:
	if busy or is_open:
		return
	var left := diaries_left()
	if placed[i] == "" and left.is_empty():
		get_tree().call_group("hud", "show_message", "Four empty places. The dust is the shape of small books.", 4.0)
		return
	# Take the next one after the diary that is here now, so pressing again
	# and again goes through all of them.
	var now := BAG_ORDER.find(placed[i])
	var next := ""
	for step in range(1, BAG_ORDER.size() + 1):
		var kind := BAG_ORDER[(now + step) % BAG_ORDER.size()]
		if kind in left:
			next = kind
			break
	show_book(i, next)                 # "" = just take it off again
	WorldSound.play(parts[i], PLACE_SOUND, -12.0, 1.8)
	update_prompts()
	if not "" in placed:
		check()


func show_book(i: int, kind: String) -> void:
	placed[i] = kind
	if books[i] != null:
		books[i].queue_free()
		books[i] = null
	if kind != "":
		books[i] = DiaryBook.build(kind)
		books[i].position = place_position(i) + Vector3(0, DiaryBook.SIZE.y / 2, 0)
		mover.add_child(books[i])


func update_prompts() -> void:
	for i in PLACES:
		if placed[i] != "":
			parts[i].prompt_text = "Change the diary with " + DiaryBook.NAMES[placed[i]]
		elif diaries_left().is_empty():
			parts[i].prompt_text = "Look at the empty place"
		else:
			parts[i].prompt_text = "Put a diary here"
		parts[i].hints.assign(["alcove_open"])


func check() -> void:
	busy = true
	await get_tree().create_timer(0.7).timeout
	if placed == right_order:
		open_up()
		return
	# Wrong: the shelf throws them out.
	WorldSound.play(mover, CRASH, -4.0, 1.25)
	get_tree().call_group("player", "shake", 0.03, 0.4)
	get_tree().call_group("ghost", "hear_noise", global_position, noise_range)
	for i in PLACES:
		show_book(i, "")
	get_tree().call_group("hud", "show_message", "Something behind the shelf pushes the books back out. That is not how she lived it.", 4.5)
	update_prompts()
	busy = false


func open_up() -> void:
	is_open = true
	GameState.mark_done(save_id())
	for kind in right_order:
		GameState.remove_item("diary_" + kind)
	for part in parts:
		part.set_usable(false)
	WorldSound.play(mover, STONE, 0.0, 0.8)
	get_tree().call_group("player", "shake", 0.012, 2.0)
	get_tree().call_group("hud", "show_message", "The whole bookcase moves.", 4.0)
	tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(mover, "position:z", -BACK, 1.6)
	tween.tween_property(mover, "position:x", -ASIDE, 2.2)
	await tween.finished
	busy = false
	HiddenItem.set_reachable(contents, true)
	HiddenItem.set_reachable(hide_spot, true)
	GameState.report("alcove_open")


# Hiding in the alcove: the case slides almost shut, leaving a gap to look out.
func _on_hiding_changed(is_hidden: bool, player: Node) -> void:
	if not is_open or busy:
		return
	var in_here: bool = is_hidden and player.hiding_spot == hide_spot
	var goal := -0.34 if in_here else -ASIDE
	if is_equal_approx(mover.position.x, goal):
		return
	if tween:
		tween.kill()
	WorldSound.play(mover, STONE, -14.0, 1.4)
	tween = create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(mover, "position:x", goal, 0.7 if in_here else 0.35)


# --- Building it ---

func shelf_y() -> float:
	return 0.12 + SHELF * (3.0 - 0.32) / 7.0


func place_position(i: int) -> Vector3:
	return Vector3((i - (PLACES - 1) / 2.0) * GAP, shelf_y(), 0.27)


func build() -> void:
	var case := Node3D.new()
	case.set_script(CASE_SCRIPT)
	case.empty_shelf = SHELF
	mover.add_child(case)
	# Solid, so nobody walks through it. It moves along with the case.
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(1.4, 3.0, 0.42)
	shape.position = Vector3(0, 1.5, 0.21)
	body.add_child(shape)
	mover.add_child(body)
	for i in PLACES:
		var where := place_position(i)
		var part := PuzzlePart.make("Put a diary here", Vector3(GAP - 0.02, 0.34, 0.1))
		part.name = "Place%d" % (i + 1)
		part.position = Vector3(where.x, where.y + 0.17, 0.41)
		part.hint_area = "One shelf in the library has four empty places, and no dust on them."
		mover.add_child(part)
		part.used.connect(use_place.bind(i))
		parts.append(part)
		DiaryBook.box(mover, Vector3(0.09, 0.022, 0.004), Vector3(where.x, shelf_y() - 0.013, 0.395), BRASS)
	write("In the order I lived them", Vector3(0, shelf_y() - 0.075, 0.33), 0.0011)


func write(text: String, where: Vector3, size: float) -> void:
	# A paper strip with her handwriting, glued under the shelf.
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color(0.5, 0.44, 0.32)
	DiaryBook.box(mover, Vector3(0.62, 0.075, 0.003), where + Vector3(0, 0, 0.078), paper)
	var label := Label3D.new()
	label.text = text
	label.font = preload("res://assets/fonts/LaBelleAurore.ttf")
	label.font_size = 64
	label.pixel_size = size * 0.75
	label.outline_size = 0
	label.modulate = Color(0.05, 0.035, 0.03)
	label.shaded = true
	label.position = where + Vector3(0, 0, 0.081)
	mover.add_child(label)
