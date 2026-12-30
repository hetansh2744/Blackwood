# ritual_candle.gd
# One of the five black candles from Augusta's ritual. Each has something
# different pressed into the wax: that tells you which night it was for.
class_name RitualCandle
extends "res://scripts/interactables/item_pickup.gd"

const CANDLE := preload("res://assets/models/ritual/black_candle.res")
const WAX := preload("res://assets/materials/ritual/black_wax.tres")
const CHINA := preload("res://assets/materials/interior/china.tres")
const HAIR := preload("res://assets/materials/ritual/hair.tres")
const FEATHER := preload("res://assets/materials/ritual/feathers.tres")
const RED := preload("res://assets/materials/interior/red_velvet.tres")
const BLOOD := preload("res://assets/materials/ritual/blood_wet.tres")

const NAMES := {
	"tooth": "Black Candle with a Milk Tooth", "hair": "Black Candle with a Lock of Hair",
	"feather": "Black Candle with a Crow's Feather", "thread": "Black Candle with a Red Thread",
	"blood": "Black Candle with a Bloody Thumbprint"}

@export_enum("tooth", "hair", "feather", "thread", "blood") var mark: String = "tooth"


var cut_off := false      # deep water in between: then no hint points here


func hint_events() -> Array[String]:
	var none: Array[String] = []
	return none if cut_off else super()


func _ready() -> void:
	item_id = "candle_" + mark
	item_name = NAMES[mark]
	objective_event = "picked:ritual_candle"
	super()
	build(self, mark)


# "static": the altar uses this too, to show the candles you put on it.
# The candle stands on y = 0 and is about 19 cm high; the mark faces +Z.
static func build(parent: Node3D, which: String) -> void:
	var body := DiaryBook.add(parent, CANDLE, Vector3.ZERO, WAX)
	body.scale = Vector3(1.5, 1.2, 1.5)
	match which:
		"tooth":
			DiaryBook.box(parent, Vector3(0.012, 0.016, 0.01), Vector3(0, 0.1, 0.031), CHINA)
		"hair":
			for i in 7:
				DiaryBook.box(parent, Vector3(0.004, 0.075, 0.004), Vector3(-0.012 + i * 0.004, 0.09, 0.031), HAIR).rotation.z = 0.12 * (i - 3)
		"feather":
			var quill := DiaryBook.box(parent, Vector3(0.026, 0.12, 0.003), Vector3(0.012, 0.1, 0.033), FEATHER)
			quill.rotation.z = -0.35
		"thread":
			for i in 4:
				var ring := TorusMesh.new()
				ring.inner_radius = 0.027
				ring.outer_radius = 0.032
				ring.rings = 16
				ring.ring_segments = 5
				DiaryBook.add(parent, ring, Vector3(0, 0.07 + i * 0.012, 0), RED)
		"blood":
			DiaryBook.box(parent, Vector3(0.022, 0.032, 0.004), Vector3(0, 0.1, 0.029), BLOOD)
