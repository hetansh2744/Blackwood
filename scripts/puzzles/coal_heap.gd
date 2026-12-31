# coal_heap.gd
# The heap of coal in the Boiler Room, with a valve wheel under it. You need the
# shovel, and you have to dig several times. Every dig makes noise, so listen
# for her in between.
extends Node3D

const DIG := [preload("res://assets/audio/sfx/puzzles/coal_dig_1.ogg"), preload("res://assets/audio/sfx/puzzles/coal_dig_2.ogg")]
const COAL := preload("res://assets/materials/interior/soot.tres")

@export var wheel: Node3D
@export var shovel: Node3D
@export var tool_id: String = "shovel"
@export var digs_needed: int = 5
@export var dig_noise: float = 9.0

var digs := 0
var busy := false
var part: PuzzlePart
var lumps := Node3D.new()                 # the loose coal on top


func _ready() -> void:
	digs_needed = GameState.by_difficulty(3, 3, digs_needed, digs_needed)
	part = PuzzlePart.make("Dig in the coal", Vector3(1.3, 0.8, 1.3))
	part.name = "Heap"
	part.hint_area = "There is a lot of coal in the Boiler Room for a fire nobody lights."
	add_child(part)
	part.position.y = 0.4
	part.used.connect(dig)
	add_child(lumps)
	# A fixed "seed" makes chance give the same heap every time.
	var chance := RandomNumberGenerator.new()
	chance.seed = 4
	for i in 26:
		var size := chance.randf_range(0.13, 0.27)
		var away := chance.randf_range(0.0, 0.55)
		var angle := chance.randf_range(0.0, TAU)
		var lump := DiaryBook.box(lumps, Vector3(size, size * 0.75, size * 0.9),
				Vector3(cos(angle) * away, 0.62 - away * 0.55, sin(angle) * away), COAL)
		lump.rotation = Vector3(chance.randf_range(-0.6, 0.6), angle, chance.randf_range(-0.6, 0.6))
	if GameState.is_done(save_id()):
		clear_away()
		return
	HiddenItem.set_reachable(wheel, false)
	GameState.event_reported.connect(func(_event): update_hints())
	update_hints()


func save_id() -> String:
	return str(get_path())


# On Explore and Easy: first the shovel, then the coal.
func update_hints() -> void:
	part.hints.clear()
	if GameState.has_item(tool_id):
		part.hints.append("picked:valve_wheel")


func dig() -> void:
	if busy:
		return
	if not GameState.has_item(tool_id):
		get_tree().call_group("hud", "show_message", "A big heap of coal. Not with bare hands: you need a shovel. Maybe there is one by the service stairs.", 4.5)
		return
	busy = true
	digs += 1
	WorldSound.play(part, DIG.pick_random(), 0.0)
	get_tree().call_group("ghost", "hear_noise", global_position, dig_noise)
	var tween := create_tween()
	tween.tween_property(lumps, "scale", Vector3(1.0 + digs * 0.05, 1.0 - 0.8 * digs / digs_needed, 1.0 + digs * 0.05), 0.7)
	await tween.finished
	busy = false
	if digs >= digs_needed:
		GameState.mark_done(save_id())
		clear_away()
		get_tree().call_group("hud", "show_message", "Your shovel hits iron.", 3.0)
	elif digs == digs_needed - 2:
		get_tree().call_group("hud", "show_message", "Something is under here.", 2.5)


func clear_away() -> void:
	part.set_usable(false)
	lumps.scale = Vector3(1.25, 0.2, 1.25)
	HiddenItem.set_reachable(wheel, true)
