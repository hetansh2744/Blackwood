# chapter_end.gd
# The end-of-chapter screen. When the level's last objective is done
# (for Chapter 1: walking through the mansion's front door), the screen
# fades to black and shows how the chapter went:
#   time taken, times she caught you, Memory Relics, notes found.
# The game is saved as "chapter complete", so Load Game continues from the
# next chapter. A Continue button goes straight there; if the next chapter
# isn't built yet it says "To be continued..." instead.
#
# This node lives in the HUD and builds its screen in code (like
# caught_overlay.gd), so there's no extra scene file.
extends CanvasLayer

const MAIN_MENU := "res://scenes/ui/main_menu.tscn"
const HANDWRITING := preload("res://assets/fonts/LaBelleAurore.ttf")

var shown: bool = false
var black := ColorRect.new()
var box := VBoxContainer.new()


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS   # keeps working while the game is paused
	visible = false
	# Wait a frame so the level's ObjectiveTracker exists.
	await get_tree().process_frame
	var tracker := get_tree().get_first_node_in_group("objectives")
	if tracker != null:
		tracker.objective_changed.connect(_on_objective_changed)


func _on_objective_changed(_text: String) -> void:
	if not is_inside_tree():
		return                            # this level is just being closed
	var tracker := get_tree().get_first_node_in_group("objectives")
	if tracker != null and tracker.all_done() and not shown:
		show_end()


func show_end() -> void:
	shown = true
	var tracker := get_tree().get_first_node_in_group("objectives")
	var chapter_title: String = tracker.chapter.chapter_title
	var chapter_number := GameState.current_chapter
	# Read the stats BEFORE moving on to the next chapter.
	var seconds := int(GameState.chapter_time())
	var stats := "Time   %d:%02d\nShe found you   %d %s\nMemory Relics   %s%d / %d\nNotes found   %d" % [
		floori(seconds / 60.0), seconds % 60,
		GameState.times_caught, "time" if GameState.times_caught == 1 else "times",
		# "1 / 2 here,  1 / 12 in all": so you can see that you missed one.
		GameState.relics_here_text() + " here,   in all " if GameState.relics_here_text() != "" else "",
		GameState.relics_found.size(), GameState.TOTAL_RELICS, GameState.notes_read.size()]

	# Stop the danger: she goes away, the pocket watch stops.
	get_tree().call_group("ghost", "set_switched_off", true, false)
	get_tree().call_group("task_timer", "cancel_task")

	# Autosave at the start of the next chapter.
	GameState.complete_chapter()
	GameState.remember_chapter_start()
	SaveSystem.save_game()

	build_screen(chapter_number, chapter_title, stats)
	visible = true
	var tween := create_tween()
	tween.tween_property(black, "color:a", 1.0, 1.5)
	tween.tween_callback(func():
		get_tree().paused = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE)
	tween.tween_property(box, "modulate:a", 1.0, 1.2)
	tween.tween_callback(func(): box.get_node("ContinueButton" if box.has_node("ContinueButton") else "MenuButton").grab_focus())


func build_screen(number: int, chapter_title: String, stats: String) -> void:
	black.color = Color(0, 0, 0, 0)
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(black)

	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	box.modulate.a = 0.0
	box.add_theme_constant_override("separation", 18)
	centre.add_child(box)

	add_label("Chapter %d Complete" % number, 54, Color(0.82, 0.78, 0.7), HANDWRITING)
	add_label(chapter_title.trim_prefix("Chapter %d: " % number), 22, Color(0.6, 0.56, 0.5))
	add_label(stats, 20, Color(0.78, 0.75, 0.7))
	if GameState.CHAPTER_LEVELS.has(GameState.current_chapter):
		add_button("ContinueButton", "Continue to Chapter %d" % GameState.current_chapter, _on_continue_pressed)
	else:
		add_label("To be continued...", 34, Color(0.7, 0.25, 0.2), HANDWRITING)
	add_button("MenuButton", "Main Menu", _on_menu_pressed)


func add_button(button_name: String, text: String, when_pressed: Callable) -> void:
	var button := Button.new()
	button.name = button_name
	button.text = text
	button.flat = true
	button.add_theme_font_size_override("font_size", 22)
	button.pressed.connect(when_pressed)
	box.add_child(button)


func add_label(text: String, size: int, colour: Color, font: Font = null) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", colour)
	if font != null:
		label.add_theme_font_override("font", font)
	box.add_child(label)


# On to the next chapter (complete_chapter() already moved current_chapter on).
func _on_continue_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(GameState.CHAPTER_LEVELS[GameState.current_chapter])


func _on_menu_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MAIN_MENU)
