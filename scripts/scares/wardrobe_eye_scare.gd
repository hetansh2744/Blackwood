# wardrobe_eye_scare.gd
# Something knocks from inside the wardrobe three times (knock_scare.gd). Then
# the doors open a crack, and an eye in the dark looks up at you. Come too
# close, or stare at it for a while, and the doors snap shut. The handle
# rattles. After that the wardrobe is empty: you can even hide in it.
# (Hetansh's idea, 28 Dec.)
extends "res://scripts/scares/knock_scare.gd"

const CREAK := preload("res://assets/audio/sfx/scares/creak.ogg")
const SNAP := preload("res://assets/audio/sfx/objects/door_close.ogg")
const WHISPER := preload("res://assets/audio/sfx/whispers/whisper_2.ogg")

@export var eye: Node3D
@export var gap: CSGBox3D                 # the gap between the two doors
@export var narrow: float = 0.06          # metres: the gap as it always is
@export var wide: float = 0.15            # ...and when they open a crack
@export var too_close: float = 1.5        # metres
@export var stare_time: float = 3.5       # seconds you can look at it
@export var longest: float = 20.0         # it gives up if you never look


func after_knocks(player: Node) -> void:
	await get_tree().create_timer(0.5, false).timeout
	if player.is_hidden:                  # you're in there yourself: no eye
		return
	play_sound_at(CREAK, eye.global_position, 2.0, 15.0)
	eye.open(1.1)
	await create_tween().tween_property(gap, "size:x", wide, 0.9).set_trans(Tween.TRANS_SINE).finished
	play_sound_at(WHISPER, eye.global_position, 0.0, 12.0)
	var seen := 0.0
	var passed := 0.0
	var next_blink := 1.6
	while passed < longest and seen < stare_time and not player.is_hidden:
		await get_tree().process_frame
		if not is_inside_tree():          # the level was left meanwhile
			return
		if get_tree().paused:
			continue
		var delta := get_process_delta_time()
		passed += delta
		var camera: Camera3D = player.camera
		var to_eye: Vector3 = eye.global_position - camera.global_position
		# Looking at it (0.93 = within about 21 degrees)?
		if (-camera.global_transform.basis.z).dot(to_eye.normalized()) > 0.93:
			seen += delta
			if to_eye.length() < too_close and seen > 0.5:
				break
		if seen > next_blink:
			next_blink = 99.0             # one blink only
			await eye.blink()
	if player.is_hidden:
		eye.is_open = false
		eye.visible = false
		gap.size.x = narrow
		return
	await eye.shut()
	gap.size.x = narrow
	play_sound_at(SNAP, eye.global_position, 5.0, 25.0)
	jolt(1.0)
	await get_tree().create_timer(0.25, false).timeout
