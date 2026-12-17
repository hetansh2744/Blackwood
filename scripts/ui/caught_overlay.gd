# caught_overlay.gd
# The screen effects when the ghost catches you (Milestone 4, step 4):
# a red flash, then (while she attacks) a fade to black with a line of
# text, then the chapter restarts.
#
# New concept: a CanvasLayer draws 2D things (like this overlay) on top of
# the 3D world, no matter where the camera is. We build it in code here,
# so there is no extra scene file to keep in sync.
extends CanvasLayer

## Seconds of her attack you see before the screen goes black.
@export var attack_seconds: float = 1.6

var flash: ColorRect
var black: ColorRect
var message: Label


func _ready() -> void:
	layer = 50   # above the HUD
	flash = make_rect(Color(0.6, 0.0, 0.0, 0.0))
	black = make_rect(Color(0, 0, 0, 0))
	message = Label.new()
	message.text = "She found you."
	message.set_anchors_preset(Control.PRESET_FULL_RECT)
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message.add_theme_font_size_override("font_size", 42)
	message.add_theme_color_override("font_color", Color(0.75, 0.7, 0.65))
	message.modulate.a = 0.0
	add_child(message)
	play_sequence()


func make_rect(color: Color) -> ColorRect:
	var rect := ColorRect.new()
	rect.color = color
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)
	return rect


func play_sequence() -> void:
	# A Tween animates values over time; each tween_ step runs after the last.
	var tween := create_tween()
	tween.tween_property(flash, "color:a", 0.45, 0.05)      # sudden red flash
	tween.tween_property(flash, "color:a", 0.12, 0.3)
	tween.tween_interval(attack_seconds - 0.35)
	tween.tween_property(black, "color:a", 1.0, 0.15)       # snap to black
	tween.tween_property(message, "modulate:a", 1.0, 0.6)
	tween.tween_interval(1.4)
	tween.tween_callback(GameState.restart_chapter)
