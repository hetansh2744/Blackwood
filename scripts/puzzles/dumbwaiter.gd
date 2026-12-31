# dumbwaiter.gd
# The little lift between the basement and the kitchen. The third valve wheel
# is in it, but the lift is upstairs, and something up there holds the rope.
#
# Pull the rope once, and the bell rings a few times. Pull the rope just as
# many times to answer. Get every round right and the lift comes down. One
# pull too many or too few: the lift crashes, she hears it, and you begin again.
# (The card on the wall explains the bell: that was the house rule.)
#
# New concept: a "state machine". The lift is always in ONE of a few states
# (waiting, ringing, listening to you, done), and each state has its own rules.
extends Node3D

enum State { WAITING, RINGING, LISTENING, DONE }

const BELL := preload("res://assets/audio/sfx/puzzles/service_bell.ogg")
const PULL := preload("res://assets/audio/sfx/puzzles/rope_pull.ogg")
const RATTLE := preload("res://assets/audio/sfx/puzzles/lift_rattle.ogg")
const CRASH := preload("res://assets/audio/sfx/puzzles/lift_crash.ogg")
const BRASS := preload("res://assets/materials/interior/brass_old.tres")
const WOOD := preload("res://assets/materials/interior/dark_oak.tres")
const ROPE := preload("res://assets/materials/interior/old_linen.tres")
const WET := preload("res://assets/materials/interior/soot.tres")

@export var wheel: Node3D
## Too few pulls so far: how long it waits for the next one (seconds).
@export var answer_pause: float = 4.0
## The right number of pulls: how long until it answers. (One more pull in
## this time, and it was too many.)
@export var right_pause: float = 1.3
@export var pull_noise: float = 7.0
@export var crash_noise: float = 24.0
## Where the lift hides, metres above the opening.
@export var up_there: float = 1.1

var state := State.WAITING
var round_number := 0                     # rounds you got right
var rings := 0                            # how often the bell rang this round
var pulls := 0                            # how often you pulled
var quiet_time := 0.0
var car := Node3D.new()                   # the box that goes up and down
var bell := Node3D.new()
var rope: Node3D
var part: PuzzlePart


func _ready() -> void:
	build()
	if GameState.is_done(save_id()):
		state = State.DONE
		car.position.y = 0.0
		part.set_usable(false)
		return
	car.position.y = up_there
	HiddenItem.set_reachable(wheel, false)
	part.hints.append("picked:valve_wheel")


func save_id() -> String:
	return str(get_path())


func rounds_needed() -> int:
	return GameState.by_difficulty(2, 2, 3, 4)


func pull() -> void:
	if state == State.DONE or state == State.RINGING:
		return
	WorldSound.play(part, PULL, 0.0)
	get_tree().call_group("ghost", "hear_noise", global_position, pull_noise)
	var tween := create_tween()
	tween.tween_property(rope, "position:y", rope.position.y - 0.12, 0.12)
	tween.tween_property(rope, "position:y", 0.0, 0.2)
	if state == State.WAITING:
		state = State.RINGING
		GameState.report("lift_rope")
		get_tree().call_group("hud", "show_message", "Something up there is holding the rope. Listen.", 2.6)
		await get_tree().create_timer(2.6).timeout
		ring_the_bell(randi_range(2, 3))
	else:
		pulls += 1
		quiet_time = 0.0


# The bell rings "times" times. Then it's your turn.
func ring_the_bell(times: int) -> void:
	state = State.RINGING
	rings = times
	for i in times:
		if not is_inside_tree():
			return                        # the level was closed meanwhile
		WorldSound.play(bell, BELL, -2.0)
		var tween := create_tween()
		tween.tween_property(bell, "rotation:x", 0.5, 0.08)
		tween.tween_property(bell, "rotation:x", -0.35, 0.14)
		tween.tween_property(bell, "rotation:x", 0.0, 0.2)
		await get_tree().create_timer(0.75).timeout
	pulls = 0
	quiet_time = 0.0
	state = State.LISTENING
	get_tree().call_group("hud", "show_message", GameState.by_difficulty(
			"It rang %d times. Pull the rope just as often." % rings, "The bell stops. Pull the rope as many times as it rang.",
			"The bell stops. It's waiting for an answer.", "The bell stops. It's waiting for an answer."), 3.5)


func _process(delta: float) -> void:
	if state != State.LISTENING:
		return
	quiet_time += delta
	if pulls > rings:
		wrong()
	elif pulls == rings and quiet_time > right_pause:
		right()
	elif pulls > 0 and pulls < rings and quiet_time > answer_pause:
		wrong()
	elif pulls == 0 and quiet_time > 14.0:
		# No answer. If you walked away it gives up; if you're here it asks again.
		var player := get_tree().get_first_node_in_group("player") as Node3D
		if player != null and player.global_position.distance_to(global_position) < 6.0:
			ring_the_bell(rings)
		else:
			state = State.WAITING


func right() -> void:
	round_number += 1
	state = State.RINGING                 # don't listen while we wait
	await get_tree().create_timer(1.2).timeout
	if round_number >= rounds_needed():
		come_down()
		return
	# A different number every time, and slowly more: 2-3, then up to 5.
	var next := rings
	while next == rings:
		next = randi_range(2, mini(3 + round_number, 5))
	get_tree().call_group("hud", "show_message", "That was right. The rope gives a little. It rings again.", 2.2)
	await get_tree().create_timer(1.6).timeout
	ring_the_bell(next)


func wrong() -> void:
	round_number = 0
	state = State.RINGING
	WorldSound.play(part, CRASH, 2.0)
	get_tree().call_group("ghost", "hear_noise", global_position, crash_noise)
	get_tree().call_group("hud", "show_message", "The rope jerks out of your hands. That was the wrong answer.", 4.0)
	# The lift drops a little and is pulled straight back up.
	var tween := create_tween()
	tween.tween_property(car, "position:y", up_there - 0.35, 0.12)
	tween.tween_property(car, "position:y", up_there, 0.8)
	await get_tree().create_timer(2.0).timeout
	state = State.WAITING


func come_down() -> void:
	state = State.DONE
	part.set_usable(false)
	GameState.mark_done(save_id())
	WorldSound.play(self, RATTLE, 0.0)
	get_tree().call_group("ghost", "hear_noise", global_position, 12.0)
	var tween := create_tween()
	tween.tween_property(car, "position:y", 0.0, 2.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tween.finished
	HiddenItem.set_reachable(wheel, true)
	GameState.report("lift_down")
	get_tree().call_group("hud", "show_message", "The wood is wet. There are small handprints on it.", 4.5)


# --- Building it. The opening looks towards +Z; its bottom is at y = 0. ---

func build() -> void:
	add_child(car)
	DiaryBook.box(car, Vector3(0.74, 0.03, 0.36), Vector3(0, 0.015, -0.2), WOOD)
	DiaryBook.box(car, Vector3(0.74, 0.78, 0.02), Vector3(0, 0.4, -0.38), WOOD)
	DiaryBook.box(car, Vector3(0.74, 0.03, 0.36), Vector3(0, 0.79, -0.2), WOOD)
	for side: float in [-1.0, 1.0]:
		DiaryBook.box(car, Vector3(0.02, 0.78, 0.36), Vector3(side * 0.36, 0.4, -0.2), WOOD)
	handprint(Vector3(-0.17, 0.42, -0.368), 0.15)
	handprint(Vector3(0.16, 0.36, -0.368), -0.2)
	# the bell above the opening, on a curled spring
	add_child(bell)
	bell.position = Vector3(0, 1.62, 0.1)
	DiaryBook.box(self, Vector3(0.02, 0.05, 0.12), Vector3(0, 1.64, 0.05), BRASS)
	var cup := CylinderMesh.new()
	cup.top_radius = 0.03
	cup.bottom_radius = 0.075
	cup.height = 0.09
	DiaryBook.add(bell, cup, Vector3(0, -0.07, 0), BRASS)
	# the rope you pull
	rope = Node3D.new()
	add_child(rope)
	var strand := CylinderMesh.new()
	strand.top_radius = 0.014
	strand.bottom_radius = 0.014
	strand.height = 2.3
	strand.radial_segments = 8
	DiaryBook.add(rope, strand, Vector3(0.52, 0.75, 0.1), ROPE)
	var knot := SphereMesh.new()
	knot.radius = 0.035
	knot.height = 0.07
	DiaryBook.add(rope, knot, Vector3(0.52, 0.32, 0.1), ROPE)
	part = PuzzlePart.make("Pull the rope", Vector3(0.24, 1.5, 0.16))
	part.name = "Rope"
	part.hint_area = "The rope of the little lift by the service stairs is pulled tight."
	add_child(part)
	part.position = Vector3(0.52, 0.6, 0.12)
	part.used.connect(pull)


# A small wet hand: a palm and five fingers.
func handprint(where: Vector3, tilt: float) -> void:
	var hand := Node3D.new()
	hand.position = where
	hand.rotation.z = tilt
	car.add_child(hand)
	DiaryBook.box(hand, Vector3(0.05, 0.05, 0.002), Vector3.ZERO, WET)
	for i in 4:
		DiaryBook.box(hand, Vector3(0.009, 0.045, 0.002), Vector3(-0.02 + i * 0.0135, 0.05 - absf(i - 1.4) * 0.005, 0), WET)
	DiaryBook.box(hand, Vector3(0.009, 0.036, 0.002), Vector3(0.034, 0.008, 0), WET).rotation.z = -0.7
