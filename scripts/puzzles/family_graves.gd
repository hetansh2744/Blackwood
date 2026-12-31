# family_graves.gd
# THE CATACOMBS: ten Blackwood graves with names and dates. Augusta hid two of
# her candles in two of them. Her list on the chapel altar doesn't say the
# names, it gives you riddles ("the man who died on his birthday"), so you have
# to compare the dates. A wrong grave is a loud mistake: she hears the stone.
#
# There are four riddles. Every time the chapter starts, two are chosen.
extends Node3D

const PUSH := preload("res://assets/audio/sfx/puzzles/stone_push.ogg")
const WHISPERS := preload("res://assets/audio/sfx/scares/whispers.ogg")
const KNOCKS := preload("res://assets/audio/sfx/scares/three_knocks.ogg")
const STONE := preload("res://assets/materials/world/castle_stone.tres")
const BRASS := preload("res://assets/materials/interior/brass_old.tres")
const LINEN := preload("res://assets/materials/interior/old_linen.tres")
const CORD := preload("res://assets/materials/interior/leather.tres")

# Name, born, died. Careful when you change a date: every riddle must fit
# exactly ONE of them.
const PEOPLE := [
	["Josiah Blackwood", "12 June 1741", "3 November 1799"],
	["Harriet, wife of Josiah", "20 January 1755", "1 December 1839"],
	["Edwin Blackwood", "4 March 1788", "4 March 1841"],
	["Clement Blackwood", "4 March 1802", "4 May 1860"],
	["Rosamund, wife of Clement", "8 October 1811", "2 July 1874"],
	["Silas Blackwood", "1 September 1770", "17 August 1870"],
	["Margery Blackwood", "30 April 1779", "2 May 1879"],
	["Ambrose Blackwood", "5 May 1820", "11 January 1855"],
	["Lucian Blackwood", "19 July 1823", "11 January 1855"],
	["Agnes, wife of Ambrose", "3 February 1826", "28 October 1889"]]

# Riddle -> which of the people above (0 = the first).
const RIDDLES := [
	["the man who died on his own birthday", 2],
	["the wife who waited forty years to lie beside her husband", 1],
	["the only one of us who ever saw a hundred years", 6],
	["the younger of the two brothers who died on the same day", 8]]

## Where the ten graves are (Marker3D nodes, facing into the alley).
@export var places: Array[Node3D] = []
## How wide the stone of each grave is.
@export var widths: PackedFloat32Array = []
@export var candles: Array[Node3D] = []   # the two candles in here
@export var list: Node3D                  # Augusta's list: we write the riddles into it
@export var wrong_noise: float = 24.0

var graves: Array[PuzzlePart] = []
var slabs: Array[Node3D] = []
var chosen: Array[int] = []               # two numbers from RIDDLES
var busy := false
var answered := false


func _ready() -> void:
	# Chosen earlier in this save? A list that was read must stay the same.
	for i in RIDDLES.size():
		if GameState.is_done("%s:riddle%d" % [get_path(), i]):
			chosen.append(i)
	if chosen.size() != 2:
		var all := range(RIDDLES.size())
		all.shuffle()
		chosen.assign(all.slice(0, 2))
		chosen.sort()
	list.body = list.body.replace("FIRST", RIDDLES[chosen[0]][0]).replace("SECOND", RIDDLES[chosen[1]][0])
	for i in places.size():
		build_grave(i)
	for k in 2:
		var grave := right_grave(k)
		if is_instance_valid(candles[k]):
			candles[k].global_transform = places[grave].global_transform.translated_local(Vector3(-0.22, 1.05, -0.05))
			HiddenItem.set_reachable(candles[k], GameState.is_done(save_id(grave)))
	list.was_read.connect(_on_list_read)
	GameState.event_reported.connect(_on_event_reported)
	update_hints()


func right_grave(k: int) -> int:
	return RIDDLES[chosen[k]][1]


func save_id(i: int) -> String:
	return "%s:%d" % [get_path(), i]


func _on_list_read() -> void:
	for i in chosen:
		GameState.mark_done("%s:riddle%d" % [get_path(), i])


func _on_event_reported(event: String) -> void:
	if not is_inside_tree():
		return
	update_hints()
	if event == "picked:ritual_candle" and not answered and GameState.has_item("candle_tooth") and GameState.has_item("candle_hair"):
		answered = true
		someone_knocks()


# You have both candles and want to leave. Then somebody knocks, from inside
# one of the graves you did NOT open.
func someone_knocks() -> void:
	await get_tree().create_timer(3.5).timeout
	var you := get_tree().get_first_node_in_group("player") as Node3D
	var nearest := -1
	for i in graves.size():
		if not GameState.is_done(save_id(i)) and (nearest < 0 or graves[i].global_position.distance_to(you.global_position) \
				< graves[nearest].global_position.distance_to(you.global_position)):
			nearest = i
	# Only while you're still down here with them.
	if nearest < 0 or you.global_position.x > -7.0 or graves[nearest].global_position.distance_to(you.global_position) > 14.0:
		return
	WorldSound.play_at(get_tree(), KNOCKS, graves[nearest].global_position, 4.0, 0.75, 7.0)
	await get_tree().create_timer(2.6).timeout
	WorldSound.play_at(get_tree(), PUSH, graves[nearest].global_position, 0.0, 0.7, 6.0)
	var slab := slabs[nearest]
	create_tween().tween_property(slab, "transform", slab.transform.translated_local(Vector3(0.16, 0, 0.05)).rotated_local(Vector3.UP, -0.07), 1.2)
	get_tree().call_group("hud", "show_message", "%s is awake." % first_name(nearest), 3.5)


# Explore: the arrow goes to the right graves. Easy: the same, but only after
# two wrong graves, so you first get to solve the riddle yourself. (An arrow to
# a wrong grave would be a trick, not a hint.) Normal: every closed grave glints.
func update_hints() -> void:
	var has_read := GameState.has_read(list.note_id)
	for i in graves.size():
		graves[i].hints.clear()
		if not has_read or GameState.is_done(save_id(i)):
			continue
		var right := i == right_grave(0) or i == right_grave(1)
		var stuck := GameState.event_count("wrong_grave") >= 2
		if (right and GameState.by_difficulty(true, stuck, true, true)) or GameState.by_difficulty(false, false, true, true):
			graves[i].hints.append("picked:ritual_candle")


func open_grave(i: int) -> void:
	if busy:
		return
	if not GameState.has_read(list.note_id):
		get_tree().call_group("hud", "show_message", "Someone lies here. You have no reason to wake them. Not yet.", 3.5)
		return
	busy = true
	graves[i].set_usable(false)
	GameState.mark_done(save_id(i))
	WorldSound.play(graves[i], PUSH, 2.0, 0.85)
	var right := i == right_grave(0) or i == right_grave(1)
	get_tree().call_group("ghost", "hear_noise", graves[i].global_position, 9.0 if right else wrong_noise)
	var tween := create_tween()
	tween.tween_property(slabs[i], "transform", open_slab(i), 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await tween.finished
	busy = false
	if right:
		HiddenItem.set_reachable(candles[0 if i == right_grave(0) else 1], true)
		get_tree().call_group("hud", "show_message", "A black candle, tucked into the shroud.", 3.5)
	else:
		WorldSound.play(graves[i], WHISPERS, 0.0)
		get_tree().call_group("hud", "show_message", "Only %s. The dates don't fit the list, and now somebody knows you're here." % first_name(i), 5.0)
		GameState.report("wrong_grave")
	update_hints()


func first_name(i: int) -> String:
	return PEOPLE[i][0].get_slice(" ", 0).trim_suffix(",")


# --- Building it. In every grave's own space +Z is the alley, y = 0 the floor. ---

# Pushed open: the stone slides aside, a little out of its place.
func open_slab(i: int) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, -0.1), Vector3(widths[i] * 0.62, 1.3, 0.1))


func build_grave(i: int) -> void:
	var part := PuzzlePart.make("Open the grave of %s\n%s to %s" % [first_name(i), PEOPLE[i][1], PEOPLE[i][2]], Vector3(widths[i], 0.52, 0.12))
	# The dates stand under the "E" text too: up close your flashlight circle is
	# too small to light the whole plate.
	part.name = "Grave%d" % (i + 1)
	part.hint_area = "The Blackwoods lie in the catacombs. Compare the dates on the brass plates with Augusta's list."
	add_child(part)
	part.global_transform = places[i].global_transform.translated_local(Vector3(0, 1.3, 0.04))
	part.used.connect(open_grave.bind(i))
	graves.append(part)
	# What lies behind it: somebody wrapped in linen, a long time ago.
	# One long body, a head at the left end, and cords around it.
	var long := widths[i] - 0.16
	var shroud := CapsuleMesh.new()           # a capsule = a tube with round ends
	shroud.radius = 0.15
	shroud.height = long - 0.2
	shroud.radial_segments = 18
	var trunk := DiaryBook.add(part, shroud, Vector3(0.1, -0.15, -0.36), LINEN)
	trunk.rotation.z = PI / 2
	trunk.scale = Vector3(0.75, 1, 1.15)
	var skull := SphereMesh.new()
	skull.radius = 0.105
	skull.height = 0.23
	DiaryBook.add(part, skull, Vector3(-long / 2.0 + 0.1, -0.15, -0.36), LINEN).rotation.z = PI / 2
	for k in 4:
		var cord := TorusMesh.new()
		cord.inner_radius = 0.145
		cord.outer_radius = 0.16
		cord.rings = 20
		cord.ring_segments = 5
		var tie := DiaryBook.add(part, cord, Vector3(-long * 0.2 + long * 0.19 * k, -0.15, -0.36), CORD)
		tie.rotation.z = PI / 2
		tie.scale = Vector3(0.75, 1, 1.15)
	var slab := Node3D.new()
	add_child(slab)
	slab.global_transform = places[i].global_transform * (open_slab(i) if GameState.is_done(save_id(i)) else Transform3D(Basis(), Vector3(0, 1.3, 0.03)))
	slabs.append(slab)
	DiaryBook.box(slab, Vector3(widths[i] + 0.02, 0.53, 0.05), Vector3.ZERO, STONE)
	DiaryBook.box(slab, Vector3(0.86, 0.36, 0.012), Vector3(0, 0, 0.028), BRASS)
	var words := Label3D.new()
	words.text = "%s\n%s\n%s" % [PEOPLE[i][0].to_upper(), PEOPLE[i][1], PEOPLE[i][2]]
	words.font_size = 72
	words.pixel_size = 0.0009
	words.modulate = Color(0.02, 0.012, 0.005)
	words.outline_size = 0
	words.shaded = false                      # stays black, also in your light
	words.width = 900.0
	words.autowrap_mode = TextServer.AUTOWRAP_WORD
	words.position.z = 0.036
	slab.add_child(words)
	if GameState.is_done(save_id(i)):
		part.set_usable(false)
