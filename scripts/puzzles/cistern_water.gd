# cistern_water.gd
# THE CISTERN: iron wheels change the height of the water, and every height
# opens another way across.
#
#   high     the raft floats level with the stone: you can walk to the north island
#   middle   the raft hangs too low, but the path to the south island is shallow
#   low      only when BOTH sluices are open: the deep path to the east island
#
# The wheel by the door (the upper sluice) moves the water up and down. The one
# on the north island (the lower sluice) has to be opened once, so that the
# water can go all the way down.
#
# You can only wade: where the water is too deep, an invisible wall stops you.
# She doesn't mind the water at all.
extends Node3D

enum Level { HIGH, MIDDLE, LOW }

const HEIGHTS := [-0.1, -0.55, -0.95]
const SQUEAK := preload("res://assets/audio/sfx/puzzles/valve_squeak.ogg")
const FLOW := preload("res://assets/audio/sfx/puzzles/hall_drain.ogg")
const BUMP := preload("res://assets/audio/sfx/scares/raft_bump.ogg")
const RUST := preload("res://assets/materials/world/rusty_iron.tres")
const WOOD := preload("res://assets/materials/world/old_wood.tres")

@export var water: Node3D
@export var upper_place := Vector3(8.2, 0, -71.3)
@export var lower_place := Vector3(17, 0, -58.6)
## The three candles, one for each way across.
@export var raft_candle: Node3D
@export var south_candle: Node3D
@export var east_candle: Node3D
@export var move_seconds: float = 5.0
@export var turn_noise: float = 13.0

var level: int = Level.MIDDLE
var lower_open := false
var moving := false
var bumped := false                       # the scare on the raft: only once
var upper: PuzzlePart
var lower: PuzzlePart
var wheels: Array[Node3D] = []
var raft := AnimatableBody3D.new()        # a solid thing that we move ourselves
var walls := {}                           # name -> the walls that close that way
var ghost: PhysicsBody3D
var ghost_path := StaticBody3D.new()      # her own way through the water


func _ready() -> void:
	upper = build_sluice("Turn the upper sluice", upper_place, 0.0)
	lower = build_sluice("Open the lower sluice", lower_place, PI)
	upper.name = "UpperSluice"
	lower.name = "LowerSluice"
	upper.hint_area = "The iron wheel by the cistern's door moves the water."
	lower.hint_area = "The cistern has a second wheel, on the island where the raft goes."
	upper.used.connect(turn_upper)
	lower.used.connect(turn_lower)
	build_raft()
	ghost = get_tree().get_first_node_in_group("ghost") as PhysicsBody3D
	# Two walls per way, one at each end, so you can't get stuck in between.
	build_walls("raft", [Vector3(17, 0.6, -65.85), Vector3(17, 0.6, -62.15)], Vector3(1.7, 2.4, 0.2))
	build_walls("south", [Vector3(17, 0.6, -70.15), Vector3(17, 0.6, -73.85)], Vector3(1.7, 2.4, 0.2))
	build_walls("east", [Vector3(19.15, 0.6, -68), Vector3(22.85, 0.6, -68)], Vector3(0.2, 2.4, 1.7))
	build_ghost_path()
	# In a saved game the water stands where you left it.
	lower_open = GameState.is_done(save_id())
	for i in HEIGHTS.size():
		if GameState.is_done("%s:level%d" % [save_id(), i]):
			level = i
	if lower_open:
		lower.set_usable(false)
	GameState.event_reported.connect(_on_event_reported)
	set_height(HEIGHTS[level])
	open_the_ways()
	update_hints()


func save_id() -> String:
	return str(get_path())


# On your way back over the raft, something under the water swims into it.
func _physics_process(_delta: float) -> void:
	if bumped or not lower_open or level != Level.HIGH or moving:
		return
	var you := get_tree().get_first_node_in_group("player") as Node3D
	if you == null or absf(you.global_position.x - raft.global_position.x) > 0.8 or absf(you.global_position.z - raft.global_position.z) > 0.7:
		return
	bumped = true
	WorldSound.play_at(get_tree(), BUMP, raft.global_position + Vector3(0, -0.5, 0), 4.0, 0.9, 8.0)
	you.shake(0.035, 0.7)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	for tilt: float in [2.6, -1.8, 1.0, -0.4, 0.0]:
		tween.tween_property(raft, "rotation:z", deg_to_rad(tilt), 0.32)
	get_tree().call_group("hud", "show_message", "Something swims away under the boards.", 3.5)


func _on_event_reported(_event: String) -> void:
	if is_inside_tree():
		update_hints()


# On Explore and Easy the arrow goes to a candle you can get to right now. If
# there is none, it goes to the wheel that you need next.
func update_hints() -> void:
	var candles := {"raft": raft_candle, "south": south_candle, "east": east_candle}
	var left: Array[String] = []              # ways with a candle still at the end
	var reachable := false
	for way: String in candles:
		var candle: Variant = candles[way]
		if not is_instance_valid(candle) or candle.is_queued_for_deletion() or GameState.has_item(candle.item_id):
			continue
		left.append(way)
		candle.cut_off = not is_open(way)
		if is_open(way):
			reachable = true
	upper.hints.clear()
	lower.hints.clear()
	if "east" in left and not lower_open and level == Level.HIGH:
		lower.hints.append("picked:ritual_candle")
	elif not left.is_empty() and not reachable:
		upper.hints.append("picked:ritual_candle")


func turn_upper() -> void:
	if moving:
		return
	# Middle and high, back and forth. With the lower sluice open: low as well.
	var next: int
	if lower_open:
		next = [Level.LOW, Level.HIGH, Level.MIDDLE][level]
	else:
		next = Level.HIGH if level == Level.MIDDLE else Level.MIDDLE
	turn_wheel(0, upper)
	var up: bool = HEIGHTS[next] > HEIGHTS[level]
	get_tree().call_group("hud", "show_message", "The water rises." if up else "The water sinks.", 3.0)
	move_water(next)


func turn_lower() -> void:
	if moving or lower_open:
		return
	lower_open = true
	GameState.mark_done(save_id())
	turn_wheel(1, lower)
	lower.set_usable(false)
	GameState.report("lower_sluice")
	get_tree().call_group("hud", "show_message", "Deep down, a gate opens. Now the water can sink all the way.", 4.5)
	update_hints()


func turn_wheel(i: int, part: Node3D) -> void:
	WorldSound.play(part, SQUEAK, 2.0, 0.75)
	get_tree().call_group("ghost", "hear_noise", part.global_position, turn_noise)
	create_tween().tween_property(wheels[i], "rotation:z", wheels[i].rotation.z - 2.5, 1.2).set_trans(Tween.TRANS_SINE)


func move_water(next: int) -> void:
	moving = true
	# First close every way that won't be open at the new height.
	level = next
	for i in HEIGHTS.size():
		GameState.world_done.erase("%s:level%d" % [save_id(), i])
	GameState.mark_done("%s:level%d" % [save_id(), next])
	close_the_ways()
	WorldSound.play_at(get_tree(), FLOW, water.global_position, -2.0, 1.15, 12.0)
	var tween := create_tween()
	tween.tween_method(set_height, water.position.y, HEIGHTS[next], move_seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tween.finished
	moving = false
	open_the_ways()
	update_hints()


func set_height(height: float) -> void:
	water.position.y = height
	raft.position.y = height + 0.1


func is_open(way: String) -> bool:
	match way:
		"raft":
			return level == Level.HIGH
		"south":
			return level != Level.HIGH
	return level == Level.LOW


func close_the_ways() -> void:
	for way: String in walls:
		if not is_open(way):
			set_walls(way, true)
	if not is_open("raft"):
		use_ghost_path(true)


func open_the_ways() -> void:
	for way: String in walls:
		set_walls(way, not is_open(way))
	if is_open("raft"):
		# Is she in the water there right now? Then let her get out first.
		while ghost != null and is_instance_valid(ghost) and ghost.position.y < -0.05 \
				and AABB(Vector3(16, -3, -66.2), Vector3(2, 5, 4.4)).has_point(ghost.global_position):
			await get_tree().create_timer(0.3).timeout
			if not is_inside_tree() or not is_open("raft"):
				return
		use_ghost_path(false)


# While the raft hangs low she wades through the water next to it, on a path
# that only she can feel. When it floats high, she walks over it like you.
func use_ghost_path(on: bool) -> void:
	for shape: CollisionShape3D in ghost_path.get_children():
		shape.set_deferred("disabled", not on)
	if ghost == null or not is_instance_valid(ghost):
		return
	if on:
		ghost.add_collision_exception_with(raft)
	else:
		ghost.remove_collision_exception_with(raft)


func set_walls(way: String, closed: bool) -> void:
	for shape: CollisionShape3D in walls[way]:
		shape.set_deferred("disabled", not closed)


# --- Building it ---

func build_sluice(prompt: String, place: Vector3, turned: float) -> PuzzlePart:
	var part := PuzzlePart.make(prompt, Vector3(0.75, 1.5, 0.5))
	add_child(part)
	part.position = place + Vector3(0, 0.75, 0)
	part.rotation.y = turned
	var post := CylinderMesh.new()
	post.top_radius = 0.075
	post.bottom_radius = 0.11
	post.height = 1.05
	DiaryBook.add(part, post, Vector3(0, -0.22, 0), RUST)
	DiaryBook.box(part, Vector3(0.05, 0.05, 0.16), Vector3(0, 0.3, 0.1), RUST)
	var wheel := Node3D.new()
	wheel.position = Vector3(0, 0.3, 0.17)
	part.add_child(wheel)
	var flat := Node3D.new()
	flat.rotation.x = PI / 2
	flat.scale = Vector3.ONE * 1.9
	wheel.add_child(flat)
	ValveWheel.build(flat, 4)
	wheels.append(wheel)
	return part


# Old planks on four barrels, floating between the middle and the north island.
func build_raft() -> void:
	add_child(raft)
	raft.name = "Raft"
	raft.sync_to_physics = false             # nobody stands on it while it moves
	raft.position = Vector3(17, 0, -64)
	raft.set_meta("surface", "wood")
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(1.5, 0.12, 4.06)
	shape.position.y = -0.06
	raft.add_child(shape)
	for i in 13:
		var plank := DiaryBook.box(raft, Vector3(1.46 - 0.05 * (i % 3), 0.04, 0.28), Vector3(0.02 * (i % 2), -0.02, -1.86 + i * 0.31), WOOD)
		plank.rotation.y = 0.02 * ((i % 3) - 1)
	for x: float in [-0.5, 0.5]:
		DiaryBook.box(raft, Vector3(0.1, 0.09, 4.0), Vector3(x, -0.08, 0), WOOD)
		for z: float in [-1.3, 1.3]:
			var barrel := CylinderMesh.new()
			barrel.top_radius = 0.17
			barrel.bottom_radius = 0.17
			barrel.height = 0.8
			DiaryBook.add(raft, barrel, Vector3(x, -0.24, z), WOOD).rotation.x = PI / 2


# Two invisible slopes, down from one island and up to the other. They are on
# physics layer 16, and she is the only one who bumps into that layer.
func build_ghost_path() -> void:
	add_child(ghost_path)
	ghost_path.name = "GhostPath"
	ghost_path.collision_layer = 0
	ghost_path.set_collision_layer_value(16, true)
	ghost_path.position = Vector3(17, 0, -64)
	if ghost != null:
		ghost.set_collision_mask_value(16, true)
	var depth := 0.9
	var angle := atan2(depth, 2.0)
	for side: float in [-1.0, 1.0]:
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = Vector3(1.5, 0.2, 2.2)
		shape.rotation.x = -angle * side
		shape.position = Vector3(0, -depth / 2.0 - 0.1 / cos(angle), side)
		ghost_path.add_child(shape)
	use_ghost_path(true)


func build_walls(way: String, places: Array, size: Vector3) -> void:
	walls[way] = []
	for place: Vector3 in places:
		var body := StaticBody3D.new()
		body.name = "TooDeep"
		body.add_to_group("see_through")
		body.add_to_group("deep_water")       # the ghost walks straight through
		add_child(body, true)
		body.position = place
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = size
		body.add_child(shape)
		walls[way].append(shape)
		if ghost != null:
			ghost.add_collision_exception_with(body)
		# A little sign for whoever tries it.
		var area := Area3D.new()
		var near := CollisionShape3D.new()
		near.shape = BoxShape3D.new()
		near.shape.size = size + Vector3(1, 0, 1) * 0.7
		area.add_child(near)
		body.add_child(area)
		area.body_entered.connect(_on_near.bind(way))


func _on_near(body: Node3D, way: String) -> void:
	if body.is_in_group("player") and not is_open(way):
		get_tree().call_group("hud", "show_message",
				"The raft hangs too low in the water. You'd never get back up." if way == "raft" else "It's too deep here.", 3.5)
