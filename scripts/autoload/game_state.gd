# game_state.gd
# An AUTOLOAD: Godot creates this node once when the game starts and keeps it
# alive in every scene. Any script can reach it by name: GameState.
#
# GameState remembers the player's progress through the whole game.
# SaveSystem (save_system.gd) writes these values to disk using
# to_dict() and from_dict() below.
extends Node

# Sent when a chapter starts (or restarts after dying), so other systems can
# reset: e.g. the flashlight refills its battery.
signal chapter_started(chapter: int)
# Sent when something happens that objectives might care about
# (see report() below and objective_tracker.gd).
signal event_reported(event: String)
# Sent when an item is added or removed, so the HUD list can update.
signal inventory_changed

# The level scene of each chapter. Chapters not built yet are missing from
# this list. (Used by the main menu, the chapter end screen and debug keys.)
const CHAPTER_LEVELS := {
	1: "res://scenes/levels/chapter1_grounds.tscn",
	2: "res://scenes/levels/chapter2_house.tscn",
	3: "res://scenes/levels/chapter3_westwing.tscn",
	4: "res://scenes/levels/chapter4_basement.tscn",
}

# Which chapter the player is on (1 to 6, from the design doc).
var current_chapter: int = 1

# Numbers of the chapters the player has finished.
var completed_chapters: Array[int] = []

# IDs of the Memory Relics the player has found (12 in total).
var relics_found: Array[String] = []
const TOTAL_RELICS: int = 12
# Which relics are hidden in which chapter (the ids of memory_relic.gd). The
# journal and the end screen use it to show if you missed one.
const RELICS_IN_CHAPTER := {
	1: ["horse", "spectacles"],
	2: ["watch", "blocks", "ball"],
	3: ["boat", "top", "whistle"],
	4: ["soldier", "marbles"],
}

# Items the player is carrying: keys and key items.
# Each entry is a Dictionary like {"id": "shed_key", "name": "Shed Key"}.
# The id is what code checks (e.g. a door needs "shed_key"); the name is
# what the player sees.
var inventory: Array[Dictionary] = []

# Notes the player has read, in the order they found them, for the journal.
# Each entry is {"id": ..., "title": ..., "body": ...}.
var notes_read: Array[Dictionary] = []

# Things in the world that are "used up" and must stay that way after
# loading a save: keys and batteries picked up, doors unlocked...
# Each entry is the object's save_id() (see interactable.gd).
var world_done: Array[String] = []

# Completion timer: total seconds played. Shown on the end screen.
var play_time_seconds: float = 0.0
# play_time_seconds when the current chapter began (for the chapter's own time).
var chapter_start_time: float = 0.0
# How many times she has caught you in this playthrough (never reset by death).
var times_caught: int = 0

# The guide's lines you've already heard (guide_voice.gd). Being caught doesn't
# clear these: he isn't a parrot.
var lines_heard: Array[String] = []
# True right after she caught you, until the guide has seen it.
var just_caught: bool = false

# Difficulty, chosen on New Game and kept in the save file.
# New concept: an "enum" is a list of named numbers. Difficulty.EASY is 1, etc.
#   EXPLORE - no ghost, unlimited flashlight, hints point the way
#   EASY    - slower, gentler ghost, unlimited flashlight, hints point the way
#   NORMAL  - the game as designed
#   HARD    - faster ghost who kills from further away, sanity drains faster
enum Difficulty { EXPLORE, EASY, NORMAL, HARD }
const DIFFICULTY_NAMES: Array[String] = ["Explore", "Easy", "Normal", "Hard"]
var difficulty: Difficulty = Difficulty.NORMAL

# How many times each game event has happened, e.g. {"picked:fuse": 2}.
# Objectives read this. (A Dictionary = a list of "key: value" pairs.)
var event_counts: Dictionary = {}


func _ready() -> void:
	# _ready() runs once, when this node is created.
	print("GameState ready. Chapter: ", current_chapter)


func _process(delta: float) -> void:
	# _process() runs every frame. "delta" is the seconds since the last frame.
	# We add it up to get total play time. (It stops when the game is paused,
	# because autoloads pause with the rest of the game by default.)
	play_time_seconds += delta


# Pack the progress into a Dictionary (a list of "key: value" pairs)
# so SaveSystem can write it to a file.
func to_dict() -> Dictionary:
	return {
		"current_chapter": current_chapter,
		"completed_chapters": completed_chapters,
		"relics_found": relics_found,
		"play_time_seconds": play_time_seconds,
		"inventory": inventory,
		"notes_read": notes_read,
		"world_done": world_done,
		"event_counts": event_counts,
		"difficulty": difficulty,
		"chapter_start_time": chapter_start_time,
		"times_caught": times_caught,
		"lines_heard": lines_heard,
	}


# Unpack a Dictionary read from the save file back into our variables.
# .get(key, default) uses the default if the key is missing (e.g. old saves).
func from_dict(data: Dictionary) -> void:
	current_chapter = int(data.get("current_chapter", 1))
	completed_chapters.clear()
	for chapter in data.get("completed_chapters", []):
		completed_chapters.append(int(chapter))  # JSON stores numbers as floats
	relics_found.clear()
	for relic in data.get("relics_found", []):
		relics_found.append(str(relic))
	play_time_seconds = float(data.get("play_time_seconds", 0.0))
	inventory.clear()
	for item in data.get("inventory", []):
		inventory.append({"id": str(item.get("id", "")), "name": str(item.get("name", ""))})
	inventory_changed.emit()
	notes_read.clear()
	for note in data.get("notes_read", []):
		notes_read.append({"id": str(note.get("id", "")), "title": str(note.get("title", "")), "body": str(note.get("body", ""))})


	world_done.clear()
	for id in data.get("world_done", []):
		world_done.append(str(id))
	event_counts.clear()
	var counts: Dictionary = data.get("event_counts", {})
	for event in counts:
		event_counts[str(event)] = int(counts[event])
	chapter_start_time = float(data.get("chapter_start_time", 0.0))
	times_caught = int(data.get("times_caught", 0))
	lines_heard.clear()
	for id in data.get("lines_heard", []):
		lines_heard.append(str(id))
	just_caught = false
	difficulty = clampi(int(data.get("difficulty", Difficulty.NORMAL)), 0, 3) as Difficulty


# --- Difficulty ---

# Pick a value for the current difficulty. Other scripts use this to tune
# themselves, e.g. ghost speed: GameState.by_difficulty(0.8, 0.8, 1.0, 1.15)
func by_difficulty(explore, easy, normal, hard):
	return [explore, easy, normal, hard][difficulty]


func difficulty_name() -> String:
	return DIFFICULTY_NAMES[difficulty]


# --- Events (for objectives) ---

# Something happened! e.g. report("picked:fuse"). Objectives listen.
func report(event: String) -> void:
	event_counts[event] = event_count(event) + 1
	event_reported.emit(event)


func event_count(event: String) -> int:
	return int(event_counts.get(event, 0))


# --- The guide's voice (guide_voice.gd) ---

func remember_line(id: String) -> void:
	if not heard_line(id):
		lines_heard.append(id)


func heard_line(id: String) -> bool:
	return id in lines_heard


# --- World objects (picked up / unlocked) ---

func mark_done(id: String) -> void:
	if not is_done(id):
		world_done.append(id)


func is_done(id: String) -> bool:
	return id in world_done


# --- Inventory ---

func add_item(id: String, item_name: String) -> void:
	if has_item(id):
		return
	inventory.append({"id": id, "name": item_name})
	inventory_changed.emit()


func has_item(id: String) -> bool:
	for item in inventory:
		if item["id"] == id:
			return true
	return false


func remove_item(id: String) -> void:
	for i in inventory.size():
		if inventory[i]["id"] == id:
			inventory.remove_at(i)
			inventory_changed.emit()
			return


# --- Notes ---

func read_note(id: String, title: String, body: String) -> void:
	for note in notes_read:
		if note["id"] == id:
			return  # already in the journal
	notes_read.append({"id": id, "title": title, "body": body})


func has_read(id: String) -> bool:
	for note in notes_read:
		if note["id"] == id:
			return true
	return false


# --- Chapter restart (when the ghost catches you) ---

# A copy of the progress at the moment the chapter (level) started.
var chapter_start_state: Dictionary = {}


# Remember the progress right now, as the point to go back to if you die.
# Called by the main menu just before a level loads (New Game / Load Game).
func remember_chapter_start() -> void:
	# duplicate(true) = a deep copy, so later changes don't alter it.
	chapter_start_state = to_dict().duplicate(true)


# The ghost caught you: put progress back to the chapter start and reload
# the level. The completion timer keeps counting (deaths cost time!).
# (Hetansh, 28 Dec: the WHOLE chapter restarts, on every difficulty. No
# checkpoints, or being caught wouldn't be scary any more.)
func restart_chapter() -> void:
	var time := play_time_seconds
	var caught := times_caught + 1
	var heard := lines_heard.duplicate()
	if not chapter_start_state.is_empty():
		from_dict(chapter_start_state.duplicate(true))
	play_time_seconds = time
	times_caught = caught
	lines_heard = heard
	# A save made in this chapter restarts too. Otherwise you could save after
	# every puzzle and just load again when she catches you.
	if SaveSystem.saved_chapter() == current_chapter:
		SaveSystem.save_game()
	just_caught = true
	get_tree().reload_current_scene()
	chapter_started.emit(current_chapter)


# How many relics of this chapter you have, e.g. "1 / 2". Empty if none are hidden here.
func relics_here_text() -> String:
	var here: Array = RELICS_IN_CHAPTER.get(current_chapter, [])
	if here.is_empty():
		return ""
	var found: Array = here.filter(func(id): return id in relics_found)
	return "%d / %d" % [found.size(), here.size()]


# The player finished the current chapter: move on to the next one.
# (The chapter end screen calls this, then saves the game.)
func complete_chapter() -> void:
	if not current_chapter in completed_chapters:
		completed_chapters.append(current_chapter)
	current_chapter += 1
	chapter_start_time = play_time_seconds
	event_counts.clear()      # events belong to one chapter
	inventory.clear()         # (Chapter 2 starts with empty pockets)
	inventory_changed.emit()


# Time spent in the current chapter, in seconds.
func chapter_time() -> float:
	return play_time_seconds - chapter_start_time


# Called by the chapter system (Milestone 5) when a chapter begins or restarts.
func start_chapter(chapter: int) -> void:
	current_chapter = chapter
	chapter_started.emit(chapter)


# Start a brand-new game.
func reset() -> void:
	from_dict({})
