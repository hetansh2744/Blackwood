# chalk_scare.gd
# When you put down the governess's letter, you hear chalk behind you. The
# lines on the blackboard are gone, and a new one is being written.
extends ScareZone

const CHALK := preload("res://assets/audio/sfx/scares/chalk_write.ogg")

@export var old_lines: Label3D
@export var new_line: Label3D
@export var message: String = "It is not me."
## It starts after reading this note.
@export var after_note: String = "ch3_governess"
@export var write_time: float = 3.0


func _ready() -> void:
	new_line.text = ""
	# No box to walk into: this one waits for a note.
	if GameState.is_done(save_id()):
		already_done()
	else:
		GameState.event_reported.connect(_on_event)


func already_done() -> void:
	old_lines.visible = false
	new_line.text = message


func _on_event(event: String) -> void:
	if event != "read:" + after_note or GameState.is_done(save_id()):
		return
	GameState.mark_done(save_id())
	# The game is paused while you read, so this timer only runs out afterwards.
	await get_tree().create_timer(0.7, false).timeout
	old_lines.visible = false
	var sound := play_sound_at(CHALK, new_line.global_position, 6.0, 20.0)
	for i in message.length():
		new_line.text = message.left(i + 1)
		await get_tree().create_timer(write_time / message.length(), false).timeout
	if WorldSound.still_playing(sound, CHALK):
		sound.stop()
