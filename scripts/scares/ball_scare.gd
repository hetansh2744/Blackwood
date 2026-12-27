# ball_scare.gd
# You come back into the foyer with your first crest. High up in the dark a
# ball bounces: down the stairs, step by step, through the bars of the gate,
# and it rolls to a stop on the carpet. Nobody is up there.
# The ball is Edmund's, and it is a Memory Relic, so you can pick it up.
extends ScareZone

const BOUNCE := preload("res://assets/audio/sfx/scares/ball_bounce.ogg")
const ROLL := preload("res://assets/audio/sfx/scares/ball_roll.ogg")

@export var ball: Node3D                       # the relic (memory_relic.gd)
@export var needs_event: String = "picked:crest"   # not before this has happened
@export_group("The staircase it comes down")
@export var steps: int = 14
@export var top: Vector3 = Vector3(0.5, 2.4, -17.0)
@export var bottom: Vector3 = Vector3(0.5, 0.0, -12.8)
@export var rest_at: Vector3 = Vector3(0.75, 0.0, -10.2)

const RADIUS := 0.0376


func _ready() -> void:
	super()
	if not GameState.is_done(save_id()):
		HiddenItem.set_reachable(ball, false)


# Walked in too early? Then nothing happens yet, and it can still fire later.
func _on_body_entered(body: Node) -> void:
	if GameState.event_count(needs_event) > 0:
		super(body)


func already_done() -> void:
	if is_instance_valid(ball):   # you may have taken it with you
		ball.global_position = rest_at + Vector3(0, RADIUS + 0.017, 0)


func scare(_player: Node) -> void:
	ball.visible = true
	ball.global_position = top + Vector3(0, RADIUS, 0)
	var step := (bottom - top) / steps
	var tween := create_tween()
	tween.tween_interval(0.8)
	# One little hop per step: across, and up-and-down at the same time.
	for i in steps:
		var from := top + step * i
		tween.tween_callback(play_sound_at.bind(BOUNCE, from, 3.0, 45.0))
		tween.tween_method(hop.bind(from, from + step), 0.0, 1.0, 0.27)
	# Then it rolls out between the bars, slower and slower.
	tween.tween_callback(play_sound_at.bind(ROLL, bottom, 2.0, 30.0))
	tween.tween_method(roll, 0.0, 1.0, 2.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(HiddenItem.set_reachable.bind(ball, true))


# "amount" goes from 0 to 1 during one hop.
func hop(amount: float, from: Vector3, to: Vector3) -> void:
	if not is_instance_valid(ball):
		return
	var arc := 0.14 * sin(PI * amount)        # up and down again
	ball.global_position = from.lerp(to, amount) + Vector3(0, RADIUS + arc, 0)
	ball.get_node("Model").rotation.x += 0.16


func roll(amount: float) -> void:
	if not is_instance_valid(ball):
		return
	ball.global_position = bottom.lerp(rest_at, amount) + Vector3(0, RADIUS + 0.017 * amount, 0)
	# A ball turns once for every trip round its own edge (distance / radius).
	ball.get_node("Model").rotation.x = amount * bottom.distance_to(rest_at) / RADIUS
