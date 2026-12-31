# journal.gd
# The journal: press J or Tab (controller: Back) to open it. The game pauses
# while it's open. Four pages:
#   Objectives - this chapter's goals: done ones crossed out, the current
#                one in bold, later ones not written yet (no spoilers)
#   Notes      - every note you've read; pick one to read it again
#   Items      - what you're carrying, and spare batteries found
#   Progress   - chapter, difficulty, Memory Relics, time played
#
# Its Process Mode is "Always" (process_mode = 3 in the scene), so it keeps
# working while the rest of the game is paused.
#
# New concept: RichTextLabel shows text with BBCode tags, e.g. [b]bold[/b]
# or [s]crossed out[/s], so one label can mix styles.
extends CanvasLayer

enum Page { OBJECTIVES, NOTES, ITEMS, PROGRESS }

var page: Page = Page.OBJECTIVES
var is_open: bool = false

@onready var tabs: Array[Button] = [
	$Book/Margin/VBox/Tabs/ObjectivesTab,
	$Book/Margin/VBox/Tabs/NotesTab,
	$Book/Margin/VBox/Tabs/ItemsTab,
	$Book/Margin/VBox/Tabs/ProgressTab,
]
@onready var note_list: ItemList = $Book/Margin/VBox/Content/NoteList
@onready var page_text: RichTextLabel = $Book/Margin/VBox/Content/Page


func _ready() -> void:
	add_to_group("journal")
	visible = false
	for i in tabs.size():
		tabs[i].pressed.connect(show_page.bind(i))
	note_list.item_selected.connect(_on_note_selected)


# Left / Right turn the pages. This is in _input() and not below, because the
# tabs are buttons: they would take the arrow keys first, only to move the
# little frame from one tab to the next.
func _input(event: InputEvent) -> void:
	if not is_open:
		return
	var step := 0
	if event.is_action_pressed("ui_right"):
		step = 1
	elif event.is_action_pressed("ui_left"):
		step = -1
	if step != 0:
		show_page((page + step + tabs.size()) % tabs.size())
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("journal"):
		if is_open:
			close()
		elif can_open():
			open()
		get_viewport().set_input_as_handled()
	elif is_open and event.is_action_pressed("pause"):
		close()   # Esc closes the journal instead of opening the pause menu
		get_viewport().set_input_as_handled()


# Not while the pause menu is up, a note is open, or she has caught you.
func can_open() -> bool:
	if get_tree().paused:
		return false
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return false
	return not (player.is_caught or player.reading or player.examining != null)


func open() -> void:
	is_open = true
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	show_page(page)


func close() -> void:
	is_open = false
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func show_page(new_page: int) -> void:
	page = new_page as Page
	for i in tabs.size():
		tabs[i].button_pressed = (i == page)   # the open tab looks pressed
	tabs[page].grab_focus()
	note_list.visible = page == Page.NOTES
	match page:
		Page.OBJECTIVES:
			page_text.text = objectives_text()
		Page.NOTES:
			fill_note_list()
		Page.ITEMS:
			page_text.text = items_text()
		Page.PROGRESS:
			page_text.text = progress_text()
	page_text.scroll_to_line(0)


func objectives_text() -> String:
	var tracker := get_tree().get_first_node_in_group("objectives")
	if tracker == null or tracker.chapter == null:
		return "Nothing to do here."
	var text := "[b]%s[/b]\n\n" % tracker.chapter.chapter_title
	var current: Objective = tracker.get_current_objective()
	for objective in tracker.chapter.objectives:
		if tracker.is_done(objective):
			text += "[color=#6b5a45][s]%s[/s][/color]\n\n" % objective.text
		elif objective == current:
			text += "[b]>  %s[/b]\n\n" % tracker.get_current_text()
			break   # later objectives stay unwritten: no spoilers
	if current == null:
		text += "[i]Everything here is done.[/i]"
	# The goal of the whole game, so nobody walks past the relics. We don't say
	# why: that's for the player to find out (Hetansh, 29 Dec).
	text += "\n\n[b]All through the estate[/b]\n\nFind the twelve things that belonged to the boy.   %d / %d" % [
		GameState.relics_found.size(), GameState.TOTAL_RELICS]
	if GameState.relics_here_text() != "":
		text += "\nIn this part:   %s" % GameState.relics_here_text()
	return text


func fill_note_list() -> void:
	note_list.clear()
	for note in GameState.notes_read:
		note_list.add_item(note["title"])
	if GameState.notes_read.is_empty():
		page_text.text = "[i]You haven't found any notes yet.[/i]"
	else:
		# Show the most recent note first.
		var last := GameState.notes_read.size() - 1
		note_list.select(last)
		_on_note_selected(last)


func _on_note_selected(index: int) -> void:
	var note: Dictionary = GameState.notes_read[index]
	page_text.text = "[b]%s[/b]\n\n%s" % [note["title"], note["body"]]


func items_text() -> String:
	var text := "[b]Carrying[/b]\n\n"
	if GameState.inventory.is_empty():
		text += "[i]Nothing but the flashlight.[/i]\n"
	for item in GameState.inventory:
		text += "-  %s\n" % item["name"]
	var total := 0
	var found := 0
	for battery in get_tree().get_nodes_in_group("battery_pickup"):
		total += 1
		if GameState.is_done(battery.save_id()):
			found += 1
	if total > 0:
		text += "\n[b]Spare batteries found here[/b]   %d / %d\n" % [found, total]
	return text


func progress_text() -> String:
	var tracker := get_tree().get_first_node_in_group("objectives")
	var chapter_name := "Chapter %d" % GameState.current_chapter
	if tracker != null and tracker.chapter != null:
		chapter_name = tracker.chapter.chapter_title
	var seconds := int(GameState.play_time_seconds)
	var time := "%d:%02d:%02d" % [floori(seconds / 3600.0), floori(seconds / 60.0) % 60, seconds % 60]
	# The names of the relics found so far (each one is also on the Notes page).
	var relic_names := ""
	for note in GameState.notes_read:
		if note["id"].begins_with("relic_"):
			relic_names += "\n      -  " + note["title"]
	return ("[b]%s[/b]\n\nDifficulty:   %s\n\nMemory Relics:   %d / %d%s\n\nNotes read:   %d\n\nTime played:   %s" %
		[chapter_name, GameState.difficulty_name(), GameState.relics_found.size(), GameState.TOTAL_RELICS, relic_names,
		GameState.notes_read.size(), time])
