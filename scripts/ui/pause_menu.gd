# pause_menu.gd
# Shows a pause menu when the player presses the "pause" action (Esc / Start).
#
# New concept: get_tree().paused = true freezes every node whose
# "Process Mode" is "Pausable" (the default). This menu's Process Mode is
# set to "Always" so it keeps working while the rest of the game is frozen.
extends CanvasLayer

# @onready means "find this node when the scene is ready".
# The $ sign is a shortcut for get_node() with a path inside this scene.
@onready var resume_button: Button = $Center/Panel/VBox/ResumeButton
@onready var settings_button: Button = $Center/Panel/VBox/SettingsButton
@onready var quit_button: Button = $Center/Panel/VBox/QuitButton
@onready var main_panel: Control = $Center
@onready var settings_menu: Control = $SettingsMenu


func _ready() -> void:
	# Start hidden. The menu only appears when the player pauses.
	visible = false

	# Connect each button's "pressed" signal to a function below.
	# A SIGNAL is a message a node sends when something happens (like a click).
	resume_button.pressed.connect(_on_resume_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	quit_button.pressed.connect(_on_quit_pressed)

	# When the settings screen closes, show the pause buttons again.
	settings_menu.closed.connect(_on_settings_closed)

	# A browser tab can't be "quit", so hide that button in the web build.
	if OS.has_feature("web"):
		quit_button.visible = false


func _unhandled_input(event: InputEvent) -> void:
	# This runs whenever the player presses a key/button that no UI used.
	if event.is_action_pressed("pause"):
		if settings_menu.visible:
			settings_menu.close()  # Esc in Settings goes back to the pause menu
		elif get_tree().paused:
			resume_game()
		else:
			pause_game()
		# Tell Godot we handled this key, so nothing else reacts to it.
		get_viewport().set_input_as_handled()


func pause_game() -> void:
	get_tree().paused = true
	visible = true
	# Show the mouse cursor so the player can click the buttons.
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	resume_button.grab_focus()  # lets a controller/keyboard select buttons


func resume_game() -> void:
	get_tree().paused = false
	visible = false
	settings_menu.visible = false
	main_panel.visible = true
	# Hide and lock the mouse again so it turns the camera.
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_resume_pressed() -> void:
	resume_game()


func _on_settings_pressed() -> void:
	main_panel.visible = false  # hide the pause buttons
	settings_menu.open()


func _on_settings_closed() -> void:
	main_panel.visible = true
	settings_button.grab_focus()


func _on_quit_pressed() -> void:
	get_tree().quit()
