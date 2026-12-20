# main_menu.gd
# The title screen: the first thing you see when the game starts.
# The background picture is assets/textures/menu_background.jpg.
#   New Game  - pick a difficulty, then start fresh (your old save stays
#               until you save over it)
#   Load Game - carry on from your last save (greyed out if there's none)
#   Settings  - the same settings screen as the pause menu
#   Quit      - close the game (hidden in the web build)
#
# New concept: change_scene_to_file() throws away the current scene (this
# menu) and loads another one (the level) in its place.
extends Control

# The level to load. For now always Chapter 1; once the chapter system exists
# (Milestone 5) this will pick the level for GameState.current_chapter.
# (The old test room is still in scenes/main/main.tscn: open it and press F6.)
const LEVEL_SCENE := "res://scenes/levels/chapter1_grounds.tscn"
# Each chapter's level. Chapters not built yet are missing from this list.
const CHAPTER_LEVELS := {
	1: "res://scenes/levels/chapter1_grounds.tscn",
}

@onready var buttons: Control = $Center/VBox
@onready var new_game_button: Button = $Center/VBox/NewGameButton
@onready var load_game_button: Button = $Center/VBox/LoadGameButton
@onready var settings_button: Button = $Center/VBox/SettingsButton
@onready var quit_button: Button = $Center/VBox/QuitButton
@onready var settings_menu: Control = $SettingsMenu
@onready var difficulty_box: Control = $Center/DifficultyBox
@onready var difficulty_description: Label = $Center/DifficultyBox/Description

# What each difficulty means, shown under the buttons.
const DIFFICULTY_TEXT := {
	"Explore": "No ghost. Your flashlight never runs out, and hints point you to what you need. Just explore the estate and its story.",
	"Easy": "She is slower and more forgiving. Your flashlight never runs out, and hints point you to what you need.",
	"Normal": "The way Blackwood Estate is meant to be played. Important items glint in your flashlight.",
	"Hard": "She is faster and strikes from further away. Your mind breaks sooner. Hints only come if you're stuck for a long time.",
}


func _ready() -> void:
	# The game might have been paused when we came back here from the pause
	# menu, so make sure it isn't, and show the mouse so we can click.
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	new_game_button.pressed.connect(_on_new_game_pressed)
	load_game_button.pressed.connect(_on_load_game_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	settings_menu.closed.connect(_on_settings_closed)

	# The difficulty buttons. Each one starts a new game at that difficulty.
	# bind() fixes the value passed to the function, so one function serves all four.
	var choices := {
		"ExploreButton": GameState.Difficulty.EXPLORE,
		"EasyButton": GameState.Difficulty.EASY,
		"NormalButton": GameState.Difficulty.NORMAL,
		"HardButton": GameState.Difficulty.HARD,
	}
	for button_name in choices:
		var button: Button = difficulty_box.get_node(button_name)
		button.pressed.connect(_start_new_game.bind(choices[button_name]))
		# Show the description when the mouse is over it or it has controller focus.
		button.mouse_entered.connect(_show_difficulty_text.bind(button.text))
		button.focus_entered.connect(_show_difficulty_text.bind(button.text))
	$Center/DifficultyBox/BackButton.pressed.connect(_on_difficulty_back)

	# No save file yet? Then there's nothing to load.
	load_game_button.disabled = not SaveSystem.has_save()
	# A browser tab can't be "quit", so hide that button in the web build.
	if OS.has_feature("web"):
		quit_button.visible = false

	# Put the keyboard/controller focus on the most likely choice.
	if load_game_button.disabled:
		new_game_button.grab_focus()
	else:
		load_game_button.grab_focus()


# New Game: show the difficulty choice first.
func _on_new_game_pressed() -> void:
	buttons.visible = false
	difficulty_box.visible = true
	$Center/DifficultyBox/NormalButton.grab_focus()


func _on_difficulty_back() -> void:
	difficulty_box.visible = false
	buttons.visible = true
	new_game_button.grab_focus()


func _show_difficulty_text(difficulty_name: String) -> void:
	difficulty_description.text = DIFFICULTY_TEXT[difficulty_name]


func _start_new_game(difficulty: GameState.Difficulty) -> void:
	GameState.reset()
	GameState.difficulty = difficulty
	GameState.remember_chapter_start()
	get_tree().change_scene_to_file(LEVEL_SCENE)


func _on_load_game_pressed() -> void:
	if not SaveSystem.load_game():
		return
	if not CHAPTER_LEVELS.has(GameState.current_chapter):
		# The save is at a chapter we haven't built yet (e.g. after finishing Chapter 1).
		load_game_button.text = "Chapter %d is coming soon" % GameState.current_chapter
		load_game_button.disabled = true
		return
	GameState.remember_chapter_start()
	get_tree().change_scene_to_file(CHAPTER_LEVELS[GameState.current_chapter])


func _on_settings_pressed() -> void:
	buttons.visible = false
	settings_menu.open()


func _on_settings_closed() -> void:
	buttons.visible = true
	settings_button.grab_focus()


func _on_quit_pressed() -> void:
	get_tree().quit()
