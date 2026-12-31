# confession_scare.gd
# You hide in the confessional. After a while somebody breathes on the other
# side of the screen. Then they whisper something, and it's quiet again.
# Never while she is hunting: then you need your ears for HER.
extends Node

const BREATH := preload("res://assets/audio/ambience/cellar/breathing_loop.ogg")
const WHISPER := preload("res://assets/audio/sfx/whispers/whisper_1.ogg")

@export var confessional: Node3D
## The other half of the booth, seen from its middle.
@export var other_side: Vector3 = Vector3(0.45, 1.5, 0.0)
@export var wait_first: float = 4.0
@export var breath_seconds: float = 7.0

var busy := false


func _ready() -> void:
	await get_tree().process_frame
	var player := get_tree().get_first_node_in_group("player")
	if player != null and not GameState.is_done(str(get_path())):
		player.hiding_changed.connect(_on_hiding_changed.bind(player))


func still_calm(player: Node) -> bool:
	if not is_inside_tree() or not is_instance_valid(player) or not player.is_hidden or player.hiding_spot != confessional:
		return false
	var ghost := get_tree().get_first_node_in_group("ghost") as GhostAI
	return ghost == null or ghost.is_switched_off() or ghost.get_mood() != GhostAI.Mood.HUNTING


# Waits, and says whether you're still sitting there in peace.
func wait_calmly(player: Node, seconds: float) -> bool:
	var left := seconds
	while left > 0.0:
		await get_tree().create_timer(0.2, false).timeout
		left -= 0.2
		if not still_calm(player):
			return false
	return true


func _on_hiding_changed(is_hidden: bool, player: Node) -> void:
	if not is_hidden or busy or GameState.is_done(str(get_path())):
		return
	busy = true
	# During a hunt we wait until it's over, as long as you stay in there.
	while is_inside_tree() and is_instance_valid(player) and player.is_hidden and not still_calm(player):
		if player.hiding_spot != confessional:
			break
		await get_tree().create_timer(0.5, false).timeout
	if is_inside_tree() and await wait_calmly(player, wait_first):
		GameState.mark_done(str(get_path()))
		var where := confessional.to_global(other_side)
		var speaker := WorldSound.play_at(get_tree(), BREATH, where, -2.0, 0.92, 2.0, 8.0)
		var stayed: bool = await wait_calmly(player, breath_seconds)
		if WorldSound.still_playing(speaker, BREATH):
			speaker.stop()
		if stayed and await wait_calmly(player, 1.2):
			WorldSound.play_at(get_tree(), WHISPER, where, 0.0, 0.8, 2.0, 8.0)
	busy = false
