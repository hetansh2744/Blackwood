# letter_blocks.gd
# The look of Edmund's wooden letter blocks: E, D and M (he never found the
# rest of his name). Built from simple boxes with a letter on every side.
extends Node3D

const SIZE := 0.055
const WOOD := preload("res://assets/materials/world/old_wood.tres")


func _ready() -> void:
	add_block("E", Vector3(-0.034, SIZE / 2.0, 0), 0.15, Color(0.4, 0.06, 0.05))
	add_block("D", Vector3(0.032, SIZE / 2.0, 0.006), -0.2, Color(0.08, 0.16, 0.3))
	add_block("M", Vector3(-0.002, SIZE * 1.5, 0.002), 0.35, Color(0.1, 0.24, 0.12))


func add_block(letter: String, where: Vector3, turn: float, colour: Color) -> void:
	var block := MeshInstance3D.new()
	block.mesh = BoxMesh.new()
	block.mesh.size = Vector3.ONE * SIZE
	block.material_override = WOOD
	block.position = where
	block.rotation.y = turn
	add_child(block)
	# A letter on the front, the back, both sides and the top.
	for side in [Vector3(0, 0, 0), Vector3(0, PI, 0), Vector3(0, PI / 2, 0), Vector3(0, -PI / 2, 0), Vector3(-PI / 2, 0, 0)]:
		var label := Label3D.new()
		label.text = letter
		label.font_size = 64
		label.pixel_size = 0.00065
		label.outline_size = 0
		label.modulate = colour
		label.shaded = true
		label.double_sided = false
		var turned := Basis.from_euler(side)
		label.transform = Transform3D(turned, turned.z * (SIZE / 2.0 + 0.0006))
		block.add_child(label)
