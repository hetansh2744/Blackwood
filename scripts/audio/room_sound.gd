# room_sound.gd
# Changes how the world SOUNDS depending on where you are:
#   - in a room (echo_room.gd areas): echo
#   - inside a hiding spot: muffled, like listening through a door
#
# How: all sounds that exist in the world play through an audio bus called
# "World", which has two effects on it (see the Audio tab at the bottom of
# the editor). Music, your heartbeat and menu clicks use other buses, so
# they stay clear.
#   - RoomEcho is a REVERB effect: it adds the echo of a room.
#   - Muffle is a LOW-PASS FILTER: it only lets low sounds pass. The cutoff
#     is where it starts to cut: 20000 Hz = everything gets through.
# (Web version: browsers may skip these effects. The game still works, just
# without the echo.)
extends Node

const OPEN_CUTOFF := 20000.0

@export var hidden_cutoff: float = 1100.0   # lower = more muffled
@export var change_time: float = 0.35       # seconds to fade from one to the other

var muffle: AudioEffectLowPassFilter
var echo: AudioEffectReverb
var rooms: Array[Node] = []   # the rooms we're in (usually none or one)
var hidden_amount: float = 0.0


func _ready() -> void:
	var bus := AudioServer.get_bus_index("World")
	muffle = AudioServer.get_bus_effect(bus, 0)
	echo = AudioServer.get_bus_effect(bus, 1)
	reset()


# Leaving the level (menu, restart): don't leave the world muffled.
func _exit_tree() -> void:
	reset()


func reset() -> void:
	muffle.cutoff_hz = OPEN_CUTOFF
	echo.wet = 0.0


func enter_room(room: Node) -> void:
	rooms.append(room)
	echo.room_size = room.room_size
	echo.damping = room.softness


func leave_room(room: Node) -> void:
	rooms.erase(room)


func _process(delta: float) -> void:
	var step := delta / change_time
	hidden_amount = move_toward(hidden_amount, 1.0 if get_parent().is_hidden else 0.0, step)
	# Our ears hear pitch in steps of "double", not in even steps, so we
	# multiply our way down instead of using a plain lerp.
	muffle.cutoff_hz = OPEN_CUTOFF * pow(hidden_cutoff / OPEN_CUTOFF, hidden_amount)

	var echo_target: float = rooms.back().echo_amount if not rooms.is_empty() else 0.0
	echo.wet = move_toward(echo.wet, echo_target, step * 0.5)
