# door.gd
# A hinged door. Press E to open or close it. A locked door needs the right
# key in your inventory (set key_id to the key's item_id, e.g. "shed_key").
#
# The door scene's origin (0,0,0) is the HINGE, so rotating the whole door
# around its Y axis swings it open like a real door.
#
# New concept: a TWEEN animates a value smoothly over time, e.g. turning the
# door from 0° to 100° over 0.6 seconds, without writing _process code.
extends Interactable

const OPEN_SOUND := preload("res://assets/audio/sfx/objects/door_open.ogg")
const CLOSE_SOUND := preload("res://assets/audio/sfx/objects/door_close.ogg")
const LOCKED_SOUND := preload("res://assets/audio/sfx/objects/door_locked.ogg")
const KEY_SOUND := preload("res://assets/audio/sfx/objects/keys.ogg")

@export var locked: bool = false
@export var key_id: String = ""           # which item unlocks it
@export var use_up_key: bool = false      # true = the key disappears after unlocking
@export var open_angle: float = 100.0     # degrees
@export var open_time: float = 0.6        # seconds to swing open/shut
@export var noise_range: float = 8.0      # the ghost hears the door creak this far away
## What you're told when you try it while it's locked.
@export_multiline var locked_message: String = "It's locked."
## If set, the door unlocks by itself when this event happens
## (e.g. "power_restored" for the mansion's electric front door lock).
@export var unlock_event: String = ""

var is_open: bool = false
var closed_rotation: float = 0.0
var tween: Tween


func _ready() -> void:
	add_to_group("doors")          # the ghost looks for doors through this group
	closed_rotation = rotation.y
	# Unlocked in this save already? Then it stays unlocked.
	if GameState.is_done(save_id()):
		locked = false
	if unlock_event != "":
		if GameState.event_count(unlock_event) > 0:
			locked = false
		GameState.event_reported.connect(_on_event_reported)


# A locked door helps with "unlock it" and "try it" objectives.
func hint_events() -> Array[String]:
	if not locked:
		return []
	return ["unlocked:" + name, "tried_locked:" + name]


func get_prompt() -> String:
	if locked:
		if key_id != "" and GameState.has_item(key_id):
			return "Unlock door"
		return "Locked door"
	return "Close door" if is_open else "Open door"


func interact(player: Node) -> void:
	if locked:
		try_unlock()
		return
	if is_open:
		WorldSound.play(self, CLOSE_SOUND, -4.0)
		swing_to(closed_rotation)
		is_open = false
	else:
		WorldSound.play(self, OPEN_SOUND, -4.0)
		swing_to(angle_away_from(player.global_position))
		is_open = true
		GameState.report("opened:" + name)   # e.g. opened:FrontDoor (Chapter 1's ending)


# Swing AWAY from whoever opens it, so the door doesn't hit them.
# to_local() gives their position as seen from the door; its x tells us which
# side of the door they are on, and we swing to the other side (hence the minus).
func angle_away_from(who: Vector3) -> float:
	var side := -signf(to_local(who).x)
	if side == 0.0:
		side = 1.0
	return closed_rotation + deg_to_rad(open_angle) * side


## The middle of the closed doorway (the door's own origin is its hinge).
func doorway() -> Vector3:
	var width := 0.98 * global_transform.basis.get_scale().z
	return global_position + Vector3(sin(closed_rotation), 0, cos(closed_rotation)) * width / 2.0


## The ghost opens doors too. While hunting she throws them open.
func ghost_opens(who: Vector3, hunting: bool) -> void:
	WorldSound.play(self, OPEN_SOUND, 4.0 if hunting else 0.0, 1.25 if hunting else 0.85)
	swing_to(angle_away_from(who), 0.22 if hunting else 0.9, false)
	is_open = true


## ...and closes them behind her when she's only wandering.
func ghost_closes() -> void:
	WorldSound.play(self, CLOSE_SOUND, -1.0, 0.9)
	swing_to(closed_rotation, 0.9, false)
	is_open = false


func try_unlock() -> void:
	if key_id != "" and GameState.has_item(key_id):
		locked = false
		WorldSound.play(self, KEY_SOUND, -4.0)
		GameState.mark_done(save_id())
		var key_name := key_id
		for item in GameState.inventory:
			if item["id"] == key_id:
				key_name = item["name"]
		if use_up_key:
			GameState.remove_item(key_id)
		get_tree().call_group("hud", "show_message", "Unlocked with the " + key_name + ".")
		GameState.report("unlocked:" + name)        # for objectives
	else:
		WorldSound.play(self, LOCKED_SOUND, -8.0)
		get_tree().call_group("hud", "show_message", locked_message)
		GameState.report("tried_locked:" + name)    # for objectives


func _on_event_reported(event: String) -> void:
	if event == unlock_event and locked:
		locked = false
		GameState.mark_done(save_id())


func swing_to(angle: float, seconds: float = open_time, ghost_hears: bool = true) -> void:
	# Doors creak: tell every ghost where the noise came from.
	if ghost_hears:
		get_tree().call_group("ghost", "hear_noise", global_position, noise_range)
	# Stop any swing already happening, then start a new smooth one.
	if tween:
		tween.kill()
	tween = create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "rotation:y", angle, seconds)
