# chiselled_face.gd
# A saint whose face has been hacked off.
#
# The statue model comes with a face. When the level starts, this script makes
# a copy of the model and pushes every point of the face back into the head,
# a bit unevenly, so it looks as if somebody took a chisel to it.
# The eyes and mouth are only painted on, so the hacked part also gets a rough
# stone material of its own instead of the statue's picture.
# (All statues share the one changed copy, so it is only worked out once.)
extends Node3D

const FACE_MIDDLE := Vector2(0.045, 0.285)   # where the face is on the model
const FACE_SIZE := Vector2(0.085, 0.105)
const CUT_DEPTH := -0.285                    # faces stick out to about -0.23
const BROKEN_STONE := preload("res://assets/materials/ritual/chiselled_stone.tres")

static var ruined_mesh: ArrayMesh = null


func _ready() -> void:
	var statue: MeshInstance3D = find_children("*", "MeshInstance3D", true, false)[0]
	if ruined_mesh == null:
		ruined_mesh = hack_off_face(statue.mesh)
	statue.mesh = ruined_mesh


func hack_off_face(original: Mesh) -> ArrayMesh:
	var parts := original.surface_get_arrays(0)
	var points: PackedVector3Array = parts[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = parts[Mesh.ARRAY_NORMAL]
	var hacked := {}                         # the points we pushed in
	for i in points.size():
		var point := points[i]
		var from_middle := (Vector2(point.x, point.y) - FACE_MIDDLE) / FACE_SIZE
		if from_middle.length() > 1.0 or point.z < CUT_DEPTH:
			continue
		# Chisel marks: ridges that run across at an angle.
		var ridge := sin(point.x * 190.0 + point.y * 260.0) * 0.5 + sin(point.y * 410.0 - point.x * 90.0) * 0.5
		points[i].z = CUT_DEPTH + ridge * 0.006 + from_middle.length_squared() * 0.018
		hacked[i] = true
		normals[i] = Vector3(ridge * 0.5, ridge * 0.6, 1.0).normalized()
	parts[Mesh.ARRAY_VERTEX] = points
	parts[Mesh.ARRAY_NORMAL] = normals
	# Sort the triangles (three corners each): whole face parts in one pile,
	# everything else in the other.
	var corners: PackedInt32Array = parts[Mesh.ARRAY_INDEX]
	var face := PackedInt32Array()
	var rest := PackedInt32Array()
	for i in range(0, corners.size(), 3):
		var in_face := hacked.has(corners[i]) and hacked.has(corners[i + 1]) and hacked.has(corners[i + 2])
		(face if in_face else rest).append_array(corners.slice(i, i + 3))
	var mesh := ArrayMesh.new()
	parts[Mesh.ARRAY_INDEX] = rest
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
	mesh.surface_set_material(0, original.surface_get_material(0))
	parts[Mesh.ARRAY_INDEX] = face
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
	mesh.surface_set_material(1, BROKEN_STONE)
	# LOD = "level of detail": simpler versions of the model for when you are
	# far away. Godot makes them for imported models, but this one is new.
	var maker := ImporterMesh.from_mesh(mesh)
	maker.generate_lods(60.0, 25.0, [])
	return maker.get_mesh()
