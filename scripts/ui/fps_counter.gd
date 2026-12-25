# fps_counter.gd
# Shows frames per second (FPS) top right, under the place name, so we can measure
# lag instead of guessing. 60 = smooth, 30 = playable, under 25 = laggy.
# Press F3 (on your laptop: Fn + F3) to hide or show it.
# (Turn it off by default before release: see ROADMAP backlog.)
extends Label

var timer: float = 0.0


func _ready() -> void:
	# Top right, just under the room name (place_name.gd).
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	offset_left = -260
	offset_right = -16
	offset_top = 52
	horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_theme_font_size_override("font_size", 14)
	add_theme_color_override("font_color", Color(0.85, 0.85, 0.6))
	add_theme_constant_override("outline_size", 4)
	add_theme_color_override("font_outline_color", Color.BLACK)


func _process(delta: float) -> void:
	# Update twice a second so the number is readable.
	timer -= delta
	if timer > 0.0:
		return
	timer = 0.5
	var fps := Engine.get_frames_per_second()
	var quality: String = ["Low", "Medium", "High"][Settings.quality]
	text = "FPS %d  (%s)" % [fps, quality]


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F3:
		visible = not visible
