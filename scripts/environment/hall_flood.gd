# hall_flood.gd
# The water in the Flooded Hall. It starts high: you can wade in up to your
# waist, and no further. When the boiler puzzle is solved the water sinks, and
# what lies on the bottom comes out.
#
# (She doesn't care about the water. She just walks through it.)
extends Node3D

const DRAIN := preload("res://assets/audio/sfx/puzzles/hall_drain.ogg")

@export var water: Node3D
## Things that lie under the water until it's gone.
@export var under_water: Array[Node3D] = []
@export var high: float = -0.08
@export var low: float = -1.02
@export var drain_seconds: float = 12.0

@onready var too_deep: StaticBody3D = $TooDeep       # an invisible wall
@onready var edge: Area3D = $Edge                    # just in front of it

var drained := false


func _ready() -> void:
	drained = GameState.event_count("hall_drained") > 0 or GameState.is_done(str(get_path()))
	edge.body_entered.connect(_on_edge_entered)
	if drained:
		water.position.y = low
		too_deep.queue_free()
		return
	water.position.y = high
	# After the players' things have started up, hide what the water covers.
	for thing in under_water:
		HiddenItem.set_reachable(thing, false)
	GameState.event_reported.connect(_on_event_reported)
	await get_tree().physics_frame
	var ghost := get_tree().get_first_node_in_group("ghost") as PhysicsBody3D
	if ghost != null:
		ghost.add_collision_exception_with(too_deep)


func _on_edge_entered(body: Node3D) -> void:
	if not drained and body.is_in_group("player"):
		get_tree().call_group("hud", "show_message", "It gets too deep. And something down there just touched your leg.", 4.5)


func _on_event_reported(event: String) -> void:
	if event != "hall_drained" or drained or not is_inside_tree():
		return
	drained = true
	GameState.mark_done(str(get_path()))
	WorldSound.play_at(get_tree(), DRAIN, water.global_position, 4.0, 1.0, 14.0)
	var tween := create_tween()
	tween.tween_property(water, "position:y", low, drain_seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tween.finished
	too_deep.queue_free()
	for thing in under_water:
		HiddenItem.set_reachable(thing, true)
