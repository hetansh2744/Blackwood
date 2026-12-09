# game_state.gd
# An AUTOLOAD: Godot creates this node once when the game starts and keeps it
# alive in every scene. Any script can reach it by name: GameState.
#
# GameState remembers the player's progress through the whole game.
# Later steps will save these values to disk (step 7) and use them for
# chapters, relics and the completion timer.
extends Node

# Which chapter the player is on (1 to 5, from the design doc).
var current_chapter: int = 1

# Numbers of the chapters the player has finished.
var completed_chapters: Array[int] = []

# IDs of the Memory Relics the player has found (12 in total).
var relics_found: Array[String] = []
const TOTAL_RELICS: int = 12

# Completion timer: total seconds played. Shown on the end screen.
var play_time_seconds: float = 0.0


func _ready() -> void:
	# _ready() runs once, when this node is created.
	print("GameState ready. Chapter: ", current_chapter)


func _process(delta: float) -> void:
	# _process() runs every frame. "delta" is the seconds since the last frame.
	# We add it up to get total play time. (It stops when the game is paused,
	# because autoloads pause with the rest of the game by default.)
	play_time_seconds += delta
