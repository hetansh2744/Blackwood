# memory_relic.gd
# One of the 12 Memory Relics: small things that belonged to Edmund, hidden
# all over the estate. Finding all 12 unlocks the banishment ending.
#
# Press E to hold it and turn it round (that part comes from examinable.gd);
# press E again and you keep it. The memory is written in the journal.
#
# Relics never glint or get an arrow. Your clue is a SOUND: when you're
# close, you hear a few notes of a music box coming from it.
extends "res://scripts/interactables/examinable.gd"

const NEAR_SOUND := preload("res://assets/audio/sfx/relics/music_box_near.ogg")
const FOUND_SOUND := preload("res://assets/audio/sfx/relics/music_box_found.ogg")

## A unique name for this relic, e.g. "horse". Never change it after release.
@export var relic_id: String = "horse"
## You hear the music box when you're closer than this (metres).
@export var hear_distance: float = 9.0
## Seconds between the notes (a random time in this range).
@export var min_wait: float = 6.0
@export var max_wait: float = 11.0

var wait_left: float = 2.0
var music_box := AudioStreamPlayer3D.new()


func _ready() -> void:
	# Already found in this save? Then it isn't here any more.
	if relic_id in GameState.relics_found:
		queue_free()
		return
	music_box.stream = NEAR_SOUND
	music_box.volume_db = -8.0
	music_box.unit_size = 3.0
	music_box.max_distance = hear_distance * 1.5   # silent beyond this
	music_box.bus = "World"
	add_child(music_box)


func _process(delta: float) -> void:
	wait_left -= delta
	if wait_left > 0.0:
		return
	wait_left = randf_range(min_wait, max_wait)
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player != null and visible and player.global_position.distance_to(global_position) < hear_distance:
		music_box.play()


func get_prompt() -> String:
	return "Pick up the " + item_name


func keeps_it() -> bool:
	return true


func interact(player: Node) -> void:
	music_box.stop()
	WorldSound.play(self, FOUND_SOUND, -6.0)
	super(player)   # super = do what examinable.gd does here too


# Called when you finish looking at it: it's yours now.
func on_examine_closed(_player: Node) -> void:
	if relic_id in GameState.relics_found:
		return
	GameState.relics_found.append(relic_id)
	GameState.read_note("relic_" + relic_id, item_name, description)
	GameState.report("relic:" + relic_id)
	get_tree().call_group("hud", "show_message",
		"Memory Relic found: %d of %d" % [GameState.relics_found.size(), GameState.TOTAL_RELICS], 5.0)
	queue_free()
