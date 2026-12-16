# ghost_preview.gd
# A tiny test stage for the ghost. Open scenes/characters/ghost_preview.tscn
# and press F6 (Fn+F6), "Run Current Scene". Keys 1-6 switch animations.
extends Node3D

const KEYS := {KEY_1: "idle", KEY_2: "walk", KEY_3: "run", KEY_4: "scream", KEY_5: "attack", KEY_6: "crawl"}

@onready var ghost: Node3D = $Ghost
@onready var label: Label = $Label


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and KEYS.has(event.physical_keycode):
		var anim_name: String = KEYS[event.physical_keycode]
		ghost.play(anim_name)
		label.text = "Playing: %s   (1 idle  2 walk  3 run  4 scream  5 attack  6 crawl)" % anim_name
