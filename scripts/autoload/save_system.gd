# save_system.gd
# AUTOLOAD that saves and loads the player's progress (GameState) to
# "user://save.json". Settings are saved separately by settings.gd.
#
# New concept: JSON is a plain-text format for data, e.g. {"current_chapter": 2}.
# You can open the save file in any text editor and read it.
# Find it in Godot via Project > Open User Data Folder.
extends Node

const SAVE_PATH := "user://save.json"
# Bump this if the save format changes, so old saves can be upgraded.
const SAVE_VERSION := 1


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func save_game() -> bool:
	var data := GameState.to_dict()
	data["save_version"] = SAVE_VERSION
	# Also remember how this chapter began. If she catches you after loading,
	# you go back to THAT, not to the moment you saved.
	data["chapter_start"] = GameState.chapter_start_state

	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("Could not save the game: " + error_string(FileAccess.get_open_error()))
		return false
	# "\t" makes the file nicely indented so it's easy to read.
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	print("Game saved: ", data)
	return true


func load_game() -> bool:
	if not has_save():
		print("No save file yet.")
		return false

	var text := FileAccess.get_file_as_string(SAVE_PATH)
	var data = JSON.parse_string(text)
	# If the file was damaged or edited badly, parse_string returns null.
	if typeof(data) != TYPE_DICTIONARY:
		push_error("Save file is damaged and could not be loaded.")
		return false

	GameState.from_dict(data)
	var start = data.get("chapter_start", {})
	if typeof(start) == TYPE_DICTIONARY and not start.is_empty():
		GameState.chapter_start_state = start
	else:
		GameState.remember_chapter_start()    # a save from before 28 Dec
	print("Game loaded: ", GameState.to_dict())
	return true


## The chapter the save file is in (0 = no save).
func saved_chapter() -> int:
	if not has_save():
		return 0
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	return int(data.get("current_chapter", 0)) if typeof(data) == TYPE_DICTIONARY else 0


func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(SAVE_PATH)
		print("Save deleted.")
