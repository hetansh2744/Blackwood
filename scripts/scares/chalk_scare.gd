# chalk_scare.gd
# When you put down the governess's letter, you hear chalk behind you. The
# lines on the blackboard are gone, and a new one is being written:
#   "It is not me."   (Edmund, the real boy, warning you)
# Once you have read that and look away, there is quick, hard scratching.
# Something else has answered him, in big letters:
#   "I CAN SEE YOU"   (the thing that used his voice; Hetansh's idea, 28 Dec)
extends ScareZone

const CHALK := preload("res://assets/audio/sfx/scares/chalk_write.ogg")

@export var old_lines: Label3D
@export var new_line: Label3D
@export var message: String = "It is not me."
## The answer, written while you aren't looking.
@export var answer_line: Label3D
@export var answer: String = "I CAN\nSEE YOU"      # \n = new line
## It starts after reading this note.
@export var after_note: String = "ch3_governess"
@export var write_time: float = 3.0
@export var answer_time: float = 1.0


func _ready() -> void:
	new_line.text = ""
	answer_line.text = ""
	# No box to walk into: this one waits for a note.
	if GameState.is_done(save_id()):
		already_done()
	else:
		GameState.event_reported.connect(_on_event)


func already_done() -> void:
	old_lines.visible = false
	new_line.text = message
	if GameState.is_done(save_id() + ":answer"):
		answer_line.text = answer
	else:
		write_the_answer()


func _on_event(event: String) -> void:
	if event != "read:" + after_note or GameState.is_done(save_id()):
		return
	GameState.mark_done(save_id())
	# The game is paused while you read, so this timer only runs out afterwards.
	await get_tree().create_timer(0.7, false).timeout
	old_lines.visible = false
	await write(new_line, message, write_time, 6.0, 1.0)
	write_the_answer()


# Wait until you have read the first line AND looked away again.
func write_the_answer() -> void:
	var read_for := 0.0
	var away_for := 0.0
	while read_for < 1.0 or away_for < 0.8:
		await get_tree().create_timer(0.1, false).timeout
		if not is_inside_tree():          # the level was left meanwhile
			return
		if board_on_screen():
			away_for = 0.0
			if board_close():
				read_for += 0.1
		else:
			away_for += 0.1
	GameState.mark_done(save_id() + ":answer")
	# Lower and louder than Edmund's writing: it presses hard.
	write(answer_line, answer, answer_time, 10.0, 0.8)


# Write a line letter by letter, with the sound of chalk.
func write(line: Label3D, words: String, seconds: float, volume_db: float, pitch: float) -> void:
	var sound := WorldSound.play_at(get_tree(), CHALK, line.global_position, volume_db, pitch, 10.0, 20.0)
	for i in words.length():
		line.text = words.left(i + 1)
		await get_tree().create_timer(seconds / words.length(), false).timeout
	if WorldSound.still_playing(sound, CHALK):
		sound.stop()


func board_on_screen() -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return false
	# A little wider than the board, so you never see it start.
	for side: float in [-0.6, 0.0, 0.6]:
		if camera.is_position_in_frustum(new_line.to_global(Vector3(side, 0, 0))):
			return true
	return false


func board_close() -> bool:
	var camera := get_viewport().get_camera_3d()
	return camera != null and camera.global_position.distance_to(new_line.global_position) < 6.0
