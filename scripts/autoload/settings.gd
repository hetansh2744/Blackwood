# settings.gd
# AUTOLOAD that stores the player's options. Any script can read them,
# for example: Settings.mouse_sensitivity
#
# Step 6 adds the settings menu and saves these to disk so they stick.
extends Node

# Volumes from 0.0 (silent) to 1.0 (full).
var master_volume: float = 1.0
var music_volume: float = 0.8
var sfx_volume: float = 1.0

# How fast the camera turns when you move the mouse.
var mouse_sensitivity: float = 0.002

# Graphics quality: 0 = Low, 1 = Medium, 2 = High.
var quality: int = 2


func _ready() -> void:
	print("Settings ready. Mouse sensitivity: ", mouse_sensitivity)
