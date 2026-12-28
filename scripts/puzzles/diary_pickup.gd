# diary_pickup.gd
# One of Augusta's diaries, lying about. Press E: you read the page, and it
# goes in your bag. You can read it again in the journal (J).
extends "res://scripts/interactables/item_pickup.gd"

@export_enum("ring", "cradle", "cap", "candle") var kind: String = "ring"
@export var title: String = "Augusta's Diary"
@export_multiline var body: String = ""


func _ready() -> void:
	item_id = "diary_" + kind
	item_name = "Diary with " + DiaryBook.NAMES[kind]
	objective_event = "picked:diary"
	add_to_group("diaries")
	super()                                  # the normal pickup's _ready()
	var book := DiaryBook.build(kind)
	book.rotation = Vector3(0, 0, PI / 2)    # lying down, picture up
	book.position.y = DiaryBook.SIZE.x / 2
	add_child(book)


# Upstairs diaries are only pointed at once you're upstairs too. Before that
# the arrow leads you to the ladder.
func hint_events() -> Array[String]:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player != null and absf(player.global_position.y - global_position.y) > 2.2:
		return []
	return super()


func interact(player: Node) -> void:
	GameState.read_note("ch3_" + item_id, title, body)
	super(player)
	WorldSound.play(player, preload("res://assets/audio/sfx/objects/paper.ogg"), -8.0)
	player.start_reading(title, body)
