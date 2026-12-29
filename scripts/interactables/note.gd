# note.gd
# A letter, diary page or note you can read. Press E to open it on an
# old-paper screen; E again to put it down. Every note you read is kept in
# GameState so the journal (Milestone 5) can show it again later.
extends Interactable

## Sent when the player reads it (a puzzle may be waiting for that).
signal was_read

const PAPER_SOUND := preload("res://assets/audio/sfx/objects/paper.ogg")

## Switch off for words carved in stone and the like.
@export var is_paper: bool = true

@export var note_id: String = "test_note"   # unique id, used to remember it was read
@export var title: String = "A Torn Page"
@export_multiline var body: String = "Write the note's text here."


## Lets the hint system make it glint like a pickup (see hints.gd).
var item_id: String = "note"
## Which objective reading this helps with. Usually empty; a puzzle fills it
## in when a note is its first clue (see loose_stone.gd).
var helps_with: Array[String] = []


func hint_events() -> Array[String]:
	# Plus the objective "read this very note", if there is one.
	var events := helps_with.duplicate()
	events.append("read:" + note_id)
	return events


func get_prompt() -> String:
	return "Read " + title


func interact(player: Node) -> void:
	GameState.read_note(note_id, title, body)
	if is_paper:
		WorldSound.play(self, PAPER_SOUND, -8.0)
	helps_with.clear()   # you've read it: stop pointing here
	was_read.emit()
	GameState.report("read:" + note_id)
	player.start_reading(title, body)
