# valve_wheel.gd
# One of the three iron wheels that belong on the boiler's valves. Each wheel
# has a different number of spokes, because each one only fits its own pipe.
class_name ValveWheel
extends "res://scripts/interactables/item_pickup.gd"

const IRON := preload("res://assets/materials/world/rusty_iron.tres")
const BRASS := preload("res://assets/materials/interior/brass_old.tres")
const WORDS := {3: "Three", 4: "Four", 5: "Five"}

## 3, 4 or 5.
@export var spokes: int = 3


func _ready() -> void:
	item_id = "valve_wheel_%d" % spokes
	item_name = "Valve Wheel, %s Spokes" % WORDS[spokes]
	objective_event = "picked:valve_wheel"
	super()
	build(self, spokes)


# Builds a wheel that lies flat. "static": the boiler can use this too, to
# show a wheel that sits on its valve.
static func build(parent: Node3D, count: int) -> void:
	var rim := TorusMesh.new()
	rim.inner_radius = 0.135
	rim.outer_radius = 0.17
	rim.rings = 28
	rim.ring_segments = 8
	DiaryBook.add(parent, rim, Vector3.ZERO, IRON)
	var hub := CylinderMesh.new()
	hub.top_radius = 0.032
	hub.bottom_radius = 0.036
	hub.height = 0.05
	hub.radial_segments = 12
	DiaryBook.add(parent, hub, Vector3.ZERO, BRASS)
	for i in count:
		var angle := TAU * i / count
		var spoke := DiaryBook.box(parent, Vector3(0.13, 0.016, 0.022), Vector3(cos(angle), 0, -sin(angle)) * 0.085, IRON)
		spoke.rotation.y = angle
