# tool_pickup.gd
# A tool you need for a puzzle in the basement: the cooper's mallet for the
# casks, or the coal shovel. Works like any other pickup; this script only
# builds how it looks.
extends "res://scripts/interactables/item_pickup.gd"

const WOOD := preload("res://assets/materials/interior/dark_oak.tres")
const PALE := preload("res://assets/materials/world/old_wood.tres")
const IRON := preload("res://assets/materials/world/rusty_iron.tres")

@export_enum("mallet", "shovel") var kind: String = "mallet"


func _ready() -> void:
	super()
	if kind == "mallet":                  # lies on its side
		var head := CylinderMesh.new()
		head.top_radius = 0.055
		head.bottom_radius = 0.055
		head.height = 0.17
		head.radial_segments = 14
		DiaryBook.add(self, head, Vector3(0, 0.055, 0), PALE).rotation.x = PI / 2
		DiaryBook.box(self, Vector3(0.28, 0.026, 0.03), Vector3(0.17, 0.055, 0), WOOD)
	else:                                 # stands up, the blade on the floor
		DiaryBook.box(self, Vector3(0.032, 0.85, 0.032), Vector3(0, 0.12, 0), WOOD)
		DiaryBook.box(self, Vector3(0.15, 0.03, 0.035), Vector3(0, 0.55, 0), WOOD)
		DiaryBook.box(self, Vector3(0.24, 0.3, 0.012), Vector3(0, -0.42, 0.01), IRON)
		for side: float in [-1.0, 1.0]:
			DiaryBook.box(self, Vector3(0.012, 0.3, 0.05), Vector3(side * 0.12, -0.42, 0.03), IRON)
