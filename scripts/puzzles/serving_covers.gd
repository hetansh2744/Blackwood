# serving_covers.gd
# Three silver covers on the banquet table, each hiding a plate. One has a
# crest under it; a note tells you which place is hers. Lifting the wrong one
# clatters, and she comes to see who is at her table.
#
# "covers" holds one Marker3D per plate (its position is the plate's middle),
# and "right_cover" says which of them hides the crest (0 = the first).
extends Node3D

const CLATTER := preload("res://assets/audio/sfx/puzzles/cover_clatter.ogg")
const LIFT := preload("res://assets/audio/sfx/puzzles/cover_lift.ogg")

@export var right_cover: int = 2
@export var contents: Node3D          # the crest, lying on the right plate
@export var clue_note: Node3D         # the note about her place
@export var noise_range: float = 14.0
## What you find under the wrong ones.
@export var wrong_messages: Array[String] = []

var lids: Array[Node3D] = []
var parts: Array[PuzzlePart] = []


func _ready() -> void:
	var silver := StandardMaterial3D.new()
	silver.albedo_color = Color(0.42, 0.41, 0.39)
	silver.metallic = 0.75
	silver.roughness = 0.42
	var places := get_children()
	for i in places.size():
		var lid := build_lid(silver)
		places[i].add_child(lid)
		lids.append(lid)
		var part := PuzzlePart.make("Lift the cover", Vector3(0.36, 0.26, 0.36))
		part.name = "Part"
		part.position.y = 0.13
		places[i].add_child(part)
		part.used.connect(lift.bind(i))
		parts.append(part)
		if GameState.is_done(cover_id(i)):
			part.set_usable(false)
			lid.position = lifted_position()
	if not GameState.is_done(cover_id(right_cover)):
		HiddenItem.set_reachable(contents, false)
		# The hints point at the note first, then at the right cover.
		if GameState.has_read(clue_note.note_id):
			point_hints_here()
		else:
			clue_note.helps_with = contents.hint_events()
			clue_note.was_read.connect(point_hints_here)


func point_hints_here() -> void:
	parts[right_cover].hints = contents.hint_events()


func cover_id(i: int) -> String:
	return "%s:%d" % [get_path(), i]


# Where a lid goes: beside its plate, on the tablecloth.
func lifted_position() -> Vector3:
	return Vector3(0.38, 0, 0)


func lift(i: int) -> void:
	var right := i == right_cover
	GameState.mark_done(cover_id(i))
	parts[i].set_usable(false)
	WorldSound.play(lids[i], LIFT if right else CLATTER, -4.0)
	if right:
		HiddenItem.set_reachable(contents, true)
	else:
		get_tree().call_group("ghost", "hear_noise", global_position, noise_range)
		get_tree().call_group("hud", "show_message", wrong_messages[i], 4.0)
	# Up, across, and down.
	var tween := create_tween()
	tween.tween_property(lids[i], "position", Vector3(0.1, 0.3, 0), 0.35).set_trans(Tween.TRANS_SINE)
	tween.tween_property(lids[i], "position", lifted_position(), 0.35).set_trans(Tween.TRANS_SINE)


# A dome (half a ball), a rim and a knob.
func build_lid(silver: Material) -> Node3D:
	var lid := Node3D.new()
	var dome := SphereMesh.new()
	dome.radius = 0.16
	dome.height = 0.16
	dome.is_hemisphere = true
	add_piece(lid, dome, 0.01, silver)
	var rim := CylinderMesh.new()
	rim.top_radius = 0.165
	rim.bottom_radius = 0.172
	rim.height = 0.012
	add_piece(lid, rim, 0.008, silver)
	var knob := SphereMesh.new()
	knob.radius = 0.018
	knob.height = 0.036
	add_piece(lid, knob, 0.183, silver)
	return lid


func add_piece(parent: Node3D, mesh: Mesh, y: float, material: Material) -> void:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.material_override = material
	piece.position.y = y
	piece.add_to_group("moving")   # so merge_meshes.gd leaves it alone: it has to move
	parent.add_child(piece)
