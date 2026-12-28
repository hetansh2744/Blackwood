# music_page.gd
# One of the three torn pages of Edmund's lullaby. Press E: you read it, and
# keep it. You can read it again in the journal (J).
extends "res://scripts/interactables/item_pickup.gd"

@export var title: String = "Torn Music"
@export_multiline var body: String = ""
## 1, 2 or 3: how far the candle in the corner has burned down.
@export var number: int = 1


func _ready() -> void:
	item_id = "music_page_%d" % number
	item_name = title
	objective_event = "picked:music_page"
	super()
	build()


func interact(player: Node) -> void:
	GameState.read_note("ch3_" + item_id, title, body)
	super(player)
	WorldSound.play(player, preload("res://assets/audio/sfx/objects/paper.ogg"), -8.0)
	player.start_reading(title, body)


# A torn sheet with lines and notes, and the candle drawn in the corner.
func build() -> void:
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color(0.5, 0.44, 0.32)
	var ink := StandardMaterial3D.new()
	ink.albedo_color = Color(0.03, 0.025, 0.02)
	DiaryBook.box(self, Vector3(0.24, 0.002, 0.15), Vector3(0, 0.002, 0), paper)
	for i in 6:                                   # the torn edge
		DiaryBook.box(self, Vector3(0.036, 0.002, 0.036), Vector3(-0.1 + i * 0.04, 0.002, 0.075 + (i % 2) * 0.006), paper).rotation.y = 0.6 + i
	for i in 5:
		DiaryBook.box(self, Vector3(0.2, 0.001, 0.0012), Vector3(0, 0.0035, -0.01 + i * 0.01), ink)
	for i in 3:
		var where := Vector3(-0.05 + i * 0.055, 0.004, 0.0 + ((i * number) % 3) * 0.01)
		DiaryBook.box(self, Vector3(0.013, 0.001, 0.009), where, ink)
		DiaryBook.box(self, Vector3(0.0015, 0.001, 0.035), where + Vector3(0.006, 0, -0.017), ink)
	DiaryBook.box(self, Vector3(0.01, 0.001, 0.045 / number), Vector3(0.095, 0.0035, -0.025 - 0.0225 / number), ink)
