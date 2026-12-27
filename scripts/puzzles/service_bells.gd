# service_bells.gd
# The board of servants' bells. Upstairs, someone pulled a cord and a bell
# with that room's name rang down here. Ring the right three in the right
# order and the little cupboard under the board springs open.
# Every ring can be heard far away, so she may come and look: that also makes
# the bells a way to lure her here on purpose.
extends Node3D

const RING := preload("res://assets/audio/sfx/puzzles/service_bell.ogg")
const CREAK := preload("res://assets/audio/sfx/scares/creak.ogg")
const BRASS := preload("res://assets/materials/interior/brass_old.tres")
const WOOD := preload("res://assets/materials/interior/dark_oak.tres")

@export var rooms: Array[String] = ["Dining Room", "Parlour", "Library", "Study", "Nursery", "Bedroom"]
## The right order, as places in the list above (0 = the first).
@export var right_order: Array[int] = [0, 2, 4]
@export var contents: Node3D          # the crest in the cupboard
@export var clue_note: Node3D         # the note with the order
@export var noise_range: float = 14.0

const GAP := 0.3                      # metres between two bells

var bells: Array[Node3D] = []
var parts: Array[PuzzlePart] = []
var rung: Array[int] = []             # the last three bells you rang
var rings_without_luck := 0
var is_open := false
var cupboard_door := Node3D.new()     # sits on the hinge


func _ready() -> void:
	add_box(self, Vector3(GAP * rooms.size() + 0.1, 0.46, 0.03), Vector3(0, 0.02, 0.015), WOOD)
	for i in rooms.size():
		build_bell(i)
	build_cupboard()
	if GameState.is_done(save_id()):
		is_open = true
		cupboard_door.rotation.y = -1.9
		return
	HiddenItem.set_reachable(contents, false)
	if GameState.has_read(clue_note.note_id):
		point_hints_here()
	else:
		clue_note.helps_with = contents.hint_events()
		clue_note.was_read.connect(point_hints_here)


func save_id() -> String:
	return str(get_path())


func point_hints_here() -> void:
	for i in right_order:
		parts[i].hints = contents.hint_events()


func ring(i: int) -> void:
	swing(i)
	get_tree().call_group("ghost", "hear_noise", global_position, noise_range)
	if is_open:
		return
	# Only the LAST three rings count, so a bell you tried earlier can never
	# spoil the right order. (Bug found by Hetansh, 27 Dec: they used to be
	# counted in groups of three, and one extra ring put you out of step.)
	rung.append(i)
	if rung.size() > right_order.size():
		rung.pop_front()          # forget the oldest one
	if rung == right_order:
		open_cupboard()
		return
	# Every third ring without luck, a reminder.
	rings_without_luck += 1
	if rings_without_luck % right_order.size() == 0:
		get_tree().call_group("hud", "show_message", "The bells go quiet. Nobody answers. (Three bells, in the right order.)", 4.0)


func swing(i: int) -> void:
	WorldSound.play(bells[i], RING, 0.0, 1.12 - 0.05 * i)   # each bell has its own note
	var tween := create_tween()
	for push in [0.5, -0.45, 0.35, -0.25, 0.12, 0.0]:
		tween.tween_property(bells[i], "rotation:z", push, 0.12).set_trans(Tween.TRANS_SINE)


func open_cupboard() -> void:
	is_open = true
	GameState.mark_done(save_id())
	for part in parts:
		part.hints = []
	get_tree().call_group("hud", "show_message", "Under the board, a small door clicks open.", 4.0)
	WorldSound.play(cupboard_door, CREAK, -4.0, 1.3)
	var tween := create_tween()
	tween.tween_property(cupboard_door, "rotation:y", -1.9, 1.0).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(HiddenItem.set_reachable.bind(contents, true))
	contents.visible = true
	# And then the Nursery bell rings again. Nobody touched it.
	await get_tree().create_timer(4.0).timeout
	swing(right_order[-1])


# --- Building it from simple shapes ---

func build_bell(i: int) -> void:
	var x := (i - (rooms.size() - 1) / 2.0) * GAP
	# This node sits where the bell hangs from, so turning it swings the bell.
	var bell := Node3D.new()
	bell.position = Vector3(x, 0.16, 0.09)
	add_child(bell)
	bells.append(bell)
	add_box(self, Vector3(0.02, 0.02, 0.1), Vector3(x, 0.17, 0.05), BRASS)
	var cup := CylinderMesh.new()
	cup.top_radius = 0.018
	cup.bottom_radius = 0.05
	cup.height = 0.085
	add_mesh(bell, cup, Vector3(0, -0.06, 0), BRASS)
	var clapper := SphereMesh.new()
	clapper.radius = 0.013
	clapper.height = 0.026
	add_mesh(bell, clapper, Vector3(0, -0.108, 0), BRASS)
	# The room's name, in the housekeeper's handwriting on a paper label.
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color(0.62, 0.57, 0.45)
	add_box(self, Vector3(GAP - 0.03, 0.07, 0.004), Vector3(x, -0.11, 0.032), paper)
	var label := Label3D.new()
	label.text = rooms[i]
	label.font_size = 48
	label.pixel_size = 0.0008
	label.outline_size = 0
	label.modulate = Color(0.07, 0.05, 0.04)
	label.shaded = true
	label.position = Vector3(x, -0.11, 0.036)
	add_child(label)
	var part := PuzzlePart.make("Ring the bell: " + rooms[i], Vector3(GAP - 0.02, 0.4, 0.16))
	part.name = "Bell%d" % (i + 1)
	part.position = Vector3(x, 0.02, 0.08)
	add_child(part)
	part.used.connect(ring.bind(i))
	parts.append(part)


# A shallow box on the wall, 45 cm under the board, with a door on a hinge.
func build_cupboard() -> void:
	var middle := Vector3(0, -0.48, 0)
	add_box(self, Vector3(0.36, 0.34, 0.01), middle + Vector3(0, 0, 0.005), WOOD)
	for side in [-1.0, 1.0]:
		add_box(self, Vector3(0.02, 0.34, 0.14), middle + Vector3(side * 0.18, 0, 0.07), WOOD)
		add_box(self, Vector3(0.38, 0.02, 0.14), middle + Vector3(0, side * 0.17, 0.07), WOOD)
	cupboard_door.position = middle + Vector3(-0.18, 0, 0.145)
	add_child(cupboard_door)
	add_box(cupboard_door, Vector3(0.36, 0.34, 0.015), Vector3(0.18, 0, 0), WOOD)
	add_box(cupboard_door, Vector3(0.02, 0.05, 0.02), Vector3(0.32, 0, 0.015), BRASS)


func add_box(parent: Node3D, size: Vector3, where: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	add_mesh(parent, mesh, where, material)


func add_mesh(parent: Node3D, mesh: Mesh, where: Vector3, material: Material) -> void:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.material_override = material
	piece.position = where
	if parent != self:
		piece.add_to_group("moving")   # so merge_meshes.gd leaves it alone: it has to move
	parent.add_child(piece)
