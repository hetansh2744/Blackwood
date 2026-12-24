# looping_sound.gd
# Makes a sound in the world start again every time it ends (a ticking clock,
# a dripping tap...). Put it on an AudioStreamPlayer3D with Autoplay on.
extends AudioStreamPlayer3D


func _ready() -> void:
	finished.connect(play)
