# flower_lock.gd
# The fireplace in Augusta's bedroom. Three stone plates above the fire each
# show a flower. Press E on a plate to turn it to the next flower, then pull
# the brass handle on the left. Right flowers: a stone block slides out of the
# right side, with the key to the iron gate on it. Wrong: soot crashes down the chimney,
# and she hears it.
#
# Two notes tell you which flowers and in which order.
# The fireplace faces +Z. This node sits on the floor, in the middle of it.
extends Node3D

const FLOWERS: Array[String] = ["rose", "bluebell", "lily", "ivy", "daisy"]
const TURN := preload("res://assets/audio/sfx/puzzles/stone_turn.ogg")
const SLIDE := preload("res://assets/audio/sfx/puzzles/stone_push.ogg")
const HANDLE := preload("res://assets/audio/sfx/objects/door_locked.ogg")
const CRASH := preload("res://assets/audio/sfx/scares/picture_crash.ogg")
const STONE := preload("res://assets/materials/world/castle_stone.tres")
const BRASS := preload("res://assets/materials/interior/brass_old.tres")

const FRONT := 0.5                # how far the stone sticks out of the wall
const SLIDE_OUT := 0.3            # how far the block comes out

## From left to right, when you stand in front of the fire.
@export var right_flowers: Array[String] = ["rose", "lily", "daisy"]
@export var contents: Node3D              # the key on the block
@export var clue_notes: Array[Node] = []
@export var noise_range: float = 16.0

var shown: Array[int] = [3, 1, 0]         # which flower each plate shows now
var plates: Array[PuzzlePart] = []
var pictures: Array[Node3D] = [null, null, null]
var handle: PuzzlePart
var block := Node3D.new()
var is_open := false
var busy := false


func _ready() -> void:
	build()
	if GameState.is_done(save_id()):
		is_open = true
		block.position.z = SLIDE_OUT
		for i in 3:
			shown[i] = FLOWERS.find(right_flowers[i])
	else:
		HiddenItem.set_reachable(contents, false)
		# The notes lead here, so the hints point at them first.
		for note in clue_notes:
			if not GameState.has_read(note.note_id):
				note.helps_with.assign(contents.hint_events())
				note.was_read.connect(update_hints)
	for i in 3:
		show_flower(i)
	update_hints()


func save_id() -> String:
	return str(get_path())


# Point at the plates only after both notes are read.
func update_hints() -> void:
	var ready_to_solve := not is_open
	for note in clue_notes:
		if not GameState.has_read(note.note_id):
			ready_to_solve = false
	for part in plates + [handle]:
		part.hints.clear()
		if ready_to_solve:
			part.hints.assign(["picked:gate_key"])


func turn_plate(i: int) -> void:
	if busy or is_open:
		return
	busy = true
	shown[i] = (shown[i] + 1) % FLOWERS.size()
	WorldSound.play(plates[i], TURN, -8.0, 1.5)
	# Turn it edge-on, swap the flower while you can't see it, turn it back.
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(pictures[i], "rotation:y", PI / 2, 0.18)
	await tween.finished
	show_flower(i)
	pictures[i].rotation.y = -PI / 2
	tween = create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(pictures[i], "rotation:y", 0.0, 0.18)
	await tween.finished
	busy = false


func pull_handle() -> void:
	if busy or is_open:
		return
	busy = true
	WorldSound.play(handle, HANDLE, -2.0, 0.8)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(handle, "rotation:x", 0.7, 0.25)
	tween.tween_property(handle, "rotation:x", 0.0, 0.5)
	await tween.finished
	for i in 3:
		if FLOWERS[shown[i]] != right_flowers[i]:
			drop_soot()
			busy = false
			return
	open_up()


func drop_soot() -> void:
	WorldSound.play(self, CRASH, -2.0, 0.6)
	soot_cloud()
	get_tree().call_group("player", "shake", 0.03, 0.5)
	get_tree().call_group("ghost", "hear_noise", global_position, noise_range)
	get_tree().call_group("hud", "show_message", "Soot crashes down the chimney. Those are not her flowers.", 4.0)


func open_up() -> void:
	is_open = true
	GameState.mark_done(save_id())
	update_hints()
	for part in plates + [handle]:
		part.set_usable(false)
	WorldSound.play(self, SLIDE, 0.0, 1.1)
	get_tree().call_group("hud", "show_message", "A stone slides out beside the fire.", 4.0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(block, "position:z", SLIDE_OUT, 1.8)
	await tween.finished
	HiddenItem.set_reachable(contents, true)
	busy = false


# --- Building it ---

func build() -> void:
	for i in 3:
		var part := PuzzlePart.make("Turn the flower", Vector3(0.36, 0.36, 0.08))
		part.name = "Flower%d" % (i + 1)
		part.position = Vector3((i - 1) * 0.56, 1.555, FRONT + 0.03)
		part.hint_area = "Three stone flowers above the fire in her bedroom can be turned."
		add_child(part)
		part.used.connect(turn_plate.bind(i))
		plates.append(part)
		# A square frame round the plate, so you see it's separate from the wall.
		for side in [-1.0, 1.0]:
			DiaryBook.box(self, Vector3(0.02, 0.37, 0.05), part.position + Vector3(side * 0.175, 0, -0.01), BRASS)
			DiaryBook.box(self, Vector3(0.37, 0.02, 0.05), part.position + Vector3(0, side * 0.175, -0.01), BRASS)
	# The handle on the left: a brass bar that tips down when you pull it.
	handle = PuzzlePart.make("Pull the brass handle", Vector3(0.16, 0.3, 0.14))
	handle.name = "Handle"
	handle.position = Vector3(-0.95, 1.1, FRONT + 0.06)
	add_child(handle)
	handle.used.connect(pull_handle)
	DiaryBook.box(handle, Vector3(0.1, 0.24, 0.02), Vector3(0, 0, -0.05), BRASS)
	DiaryBook.box(handle, Vector3(0.03, 0.16, 0.03), Vector3(0, -0.02, 0.04), BRASS)
	DiaryBook.box(handle, Vector3(0.03, 0.03, 0.1), Vector3(0, 0.05, 0.0), BRASS)
	# The secret block on the right. Closed, it's just another stone.
	add_child(block)
	block.position.z = 0.0
	DiaryBook.box(block, Vector3(0.3, 0.2, SLIDE_OUT + 0.02), Vector3(0.95, 1.0, FRONT + 0.01 - SLIDE_OUT / 2), STONE)


func show_flower(i: int) -> void:
	if pictures[i] != null:
		pictures[i].queue_free()
	var plate := Node3D.new()
	DiaryBook.box(plate, Vector3(0.32, 0.32, 0.03), Vector3.ZERO, STONE)
	var flower := StoneFlower.build(FLOWERS[shown[i]])
	flower.position.z = 0.017
	plate.add_child(flower)
	plates[i].add_child(plate)
	pictures[i] = plate
	plates[i].prompt_text = "Turn the flower (now: %s)" % FLOWERS[shown[i]]


# A burst of black specks falling into the fire, gone after a few seconds.
#
# New concept: CPUParticles3D makes lots of tiny pictures that fly by
# themselves: dust, smoke, soot. The "CPU" kind also works in web browsers.
func soot_cloud() -> void:
	var soot := CPUParticles3D.new()
	soot.amount = 220
	soot.lifetime = 1.6
	soot.one_shot = true
	soot.explosiveness = 0.75
	soot.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	soot.emission_box_extents = Vector3(0.6, 0.15, 0.15)
	soot.direction = Vector3(0, -0.4, 1)
	soot.spread = 40.0
	soot.initial_velocity_min = 0.3
	soot.initial_velocity_max = 1.3
	soot.gravity = Vector3(0, -2.2, 0)
	soot.scale_amount_min = 0.4
	soot.scale_amount_max = 1.5
	var speck := QuadMesh.new()
	speck.size = Vector2(0.022, 0.022)
	var black := StandardMaterial3D.new()
	black.albedo_color = Color(0.006, 0.005, 0.005, 0.9)
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	black.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	speck.material = black
	soot.mesh = speck
	soot.position = Vector3(0, 1.25, 0.45)
	add_child(soot)
	soot.emitting = true
	soot.finished.connect(soot.queue_free)
