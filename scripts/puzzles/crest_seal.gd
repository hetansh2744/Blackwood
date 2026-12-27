# crest_seal.gd
# The iron gate across the Central Staircase. It has three hollows, one for
# each crest hidden in the East Wing. Press E to put in the crests you carry,
# one at a time. With all three in, the gate sinks into the floor.
extends Interactable

const LOCKED_SOUND := preload("res://assets/audio/sfx/objects/door_locked.ogg")
const PLACE_SOUND := preload("res://assets/audio/sfx/puzzles/stone_push.ogg")
const SINK_SOUND := preload("res://assets/audio/sfx/puzzles/stone_turn.ogg")
const CREST := preload("res://scripts/puzzles/crest.gd")

@export_multiline var locked_message: String = "Three hollows in the iron: a circle, a six-sided one and a diamond. Something fits in them."
@export var noise_range: float = 25.0      # the sinking gate is LOUD
@export var sink_time: float = 5.0         # seconds

# Which crest goes in which hollow (Hollow1, Hollow2, Hollow3 in the scene).
const KINDS: Array[String] = ["moon", "rose", "eye"]

var is_open := false


func _ready() -> void:
	# Show the crests that were already placed in this save.
	for kind in KINDS:
		if is_placed(kind):
			show_crest(kind)
	if GameState.event_count("unlocked:" + name) > 0:
		set_open()


func hint_events() -> Array[String]:
	return ["tried_locked:" + name, "placed:crest"]


func is_placed(kind: String) -> bool:
	return GameState.is_done(save_id() + ":" + kind)


# The first crest in your pocket that isn't in the gate yet ("" = none).
func carried_crest() -> String:
	for kind in KINDS:
		if GameState.has_item("crest_" + kind):
			return kind
	return ""


func placed_count() -> int:
	return KINDS.filter(is_placed).size()


func get_prompt() -> String:
	if carried_crest() != "":
		return "Put in the %s Crest (%d/3)" % [carried_crest().capitalize(), placed_count()]
	return "Examine the sealed gate (%d/3)" % placed_count() if placed_count() > 0 else "Examine the sealed gate"


func interact(_player: Node) -> void:
	if is_open:
		return
	var kind := carried_crest()
	if kind == "":
		WorldSound.play(self, LOCKED_SOUND, -8.0, 0.8)
		get_tree().call_group("hud", "show_message", locked_message, 4.0)
		GameState.report("tried_locked:" + name)
		return
	GameState.remove_item("crest_" + kind)
	GameState.mark_done(save_id() + ":" + kind)
	show_crest(kind)
	WorldSound.play(self, PLACE_SOUND, -2.0, 1.2)
	GameState.report("placed:crest")
	if placed_count() == KINDS.size():
		open()


func show_crest(kind: String) -> void:
	var crest := Node3D.new()
	crest.set_script(CREST)
	crest.kind = kind
	add_child(crest)
	# The hollow is a disc standing on its edge: use its place and its tilt.
	crest.transform = get_node("Hollow%d" % (KINDS.find(kind) + 1)).transform


func open() -> void:
	is_open = true
	enabled = false
	get_tree().call_group("hud", "show_message", "The gate shudders, and sinks into the floor. The whole house heard that.", 5.0)
	get_tree().call_group("ghost", "hear_noise", global_position, noise_range)
	WorldSound.play(self, SINK_SOUND, 4.0, 0.7)
	var tween := create_tween()
	tween.tween_interval(0.8)
	tween.tween_property(self, "position:y", -3.0, sink_time).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func():
		set_open()
		GameState.report("unlocked:" + name))


func set_open() -> void:
	is_open = true
	enabled = false
	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED
	$Shape.set_deferred("disabled", true)
