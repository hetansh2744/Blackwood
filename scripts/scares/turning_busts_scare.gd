# turning_busts_scare.gd
# The marble heads in the Gallery look at you. You never see one move: each
# time you look away from it, it turns, and when you look back it's staring.
# It starts after you leave the Library with her key (start_event), so the
# Gallery you knew has changed.
extends ScareZone

const GRIND := preload("res://assets/audio/sfx/puzzles/stone_turn.ogg")

@export var busts_in: Node3D               # the room whose busts turn
@export var start_event: String = "picked:bedroom_key"
@export var hear_distance: float = 5.0

var busts: Array[Node3D] = []
var player_inside: Node3D = null
var quiet_left: float = 0.0                # seconds until the next grinding sound
var check_left: float = 0.0


func _ready() -> void:
	for node in busts_in.find_children("marble_bust*", "", false, false):
		busts.append(node)
	body_exited.connect(func(body): if body == player_inside: player_inside = null)
	super()


func scare(player: Node) -> void:
	player_inside = player


func _process(delta: float) -> void:
	quiet_left -= delta
	check_left -= delta
	if player_inside == null or check_left > 0.0:
		return
	check_left = 0.25                      # four times a second is plenty
	if GameState.event_count(start_event) == 0:
		return
	var camera: Camera3D = player_inside.camera
	for bust in busts:
		var face := bust.global_position + Vector3(0, 0.3, 0)
		# is_position_in_frustum() = is this point inside the camera's picture?
		if camera.is_position_in_frustum(face) or camera.is_position_in_frustum(face + camera.global_basis.x * 0.4) \
				or camera.is_position_in_frustum(face - camera.global_basis.x * 0.4):
			continue
		var to_you := camera.global_position - face
		var wanted := atan2(to_you.x, to_you.z)          # the angle that faces you
		var turn := absf(angle_difference(bust.rotation.y, wanted))
		if turn < deg_to_rad(12.0):
			continue
		bust.rotation.y = wanted
		if turn > deg_to_rad(30.0) and quiet_left <= 0.0 and to_you.length() < hear_distance:
			quiet_left = 6.0
			play_sound_at(GRIND, face, -10.0, 12.0)
