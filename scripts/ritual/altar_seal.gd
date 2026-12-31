# altar_seal.gd
# The seal from the altar: a heavy disc of old brass with a wax-red eye in the
# middle. In Chapter 5 it shuts the door that Augusta opened.
extends "res://scripts/interactables/item_pickup.gd"

const BRASS := preload("res://assets/materials/interior/brass_old.tres")
const IRON := preload("res://assets/materials/interior/black_iron.tres")
const WAX := preload("res://assets/materials/ritual/blood_wet.tres")


func _ready() -> void:
	super()
	disc(0.115, 0.022, 0.0, BRASS)
	disc(0.085, 0.026, 0.001, IRON)
	disc(0.034, 0.034, 0.002, WAX)
	for i in 5:                           # five marks, for five nights
		var angle := TAU * i / 5.0
		DiaryBook.box(self, Vector3(0.012, 0.03, 0.04), Vector3(sin(angle), 0, cos(angle)) * 0.061, BRASS).rotation.y = angle


func disc(radius: float, thick: float, y: float, material: Material) -> void:
	var plate := CylinderMesh.new()
	plate.top_radius = radius
	plate.bottom_radius = radius
	plate.height = thick
	plate.radial_segments = 28
	DiaryBook.add(self, plate, Vector3(0, y, 0), material)
