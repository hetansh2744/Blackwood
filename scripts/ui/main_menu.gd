# main_menu.gd
# The title screen: the first thing you see when the game starts.
# The background picture is assets/textures/menu_background.jpg.
#   New Game  - start fresh (your old save stays until you save over it)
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

@onready var buttons: Control = $Center/VBox
@onready var new_game_button: Button = $Center/VBox/NewGameButton
@onready var load_game_button: Button = $Center/VBox/LoadGameButton
@onready var settings_button: Button = $Center/VBox/SettingsButton
@onready var quit_button: Button = $Center/VBox/QuitButton
@onready var settings_menu: Control = $SettingsMenu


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


func _on_new_game_pressed() -> void:
	GameState.reset()
	GameState.remember_chapter_start()
	get_tree().change_scene_to_file(LEVEL_SCENE)


func _on_load_game_pressed() -> void:
	if SaveSystem.load_game():
		GameState.remember_chapter_start()
		get_tree().change_scene_to_file(LEVEL_SCENE)


func _on_settings_pressed() -> void:
	buttons.visible = false
	settings_menu.open()


func _on_settings_closed() -> void:
	buttons.visible = true
	settings_button.grab_focus()


func _on_quit_pressed() -> void:
	get_tree().quit()
