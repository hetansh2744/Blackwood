# guide_voice.gd
# The calm voice that talks to you: a few words after a chapter or a puzzle, a
# memory for every relic, and help when you're stuck. Always with subtitles.
#
# Every line is in data/voice/guide.json:
#   id            the sound file: assets/audio/voice/<id>.ogg
#   chapter       1 or 2..., or 0 for every chapter
#   trigger       the game EVENT that starts it (see objective_tracker.gd),
#                 e.g. "relic:horse". "stuck:<event>" = the player has been
#                 stuck for minutes on the objective that waits for <event>.
#   text          the words, also shown as the subtitle
# and only when needed:
#   count         only when the event has happened exactly this many times
#   delay         seconds to wait before he speaks
#   lasts         drop the line if it couldn't be said within this many seconds
#   near          (stuck) only when the nearest thing you need is one of these
#   skip_after    too late if this event already happened
#   skip_with     not needed when you already carry this item
#   help          true = a help line: never on Hard
#   easy_only     true = only on Explore and Easy
#   repeat        true = may be said again and again
#   on_end_screen true = he talks over the end-of-chapter screen
#
# He is rare on purpose: a voice that never stops makes the house feel safe.
# He never talks during a hunt or while you're reading.
#
# This node lives in the HUD, so every level has one. The sounds are made with
# tools/voice/make_guide_lines.py.
extends CanvasLayer

const LINES_FILE := "res://data/voice/guide.json"

## Quiet time between two lines (seconds).
@export var gap: float = 1.5
## After a hunt he waits until she's this far away before he says so.
@export var gone_distance: float = 12.0
## Hide this long with her nowhere near, and he tells you to come out.
@export var long_hide: float = 60.0

var lines: Array = []            # the lines of this chapter
var queue: Array = []            # waiting to be said: {line, wait, lasts}
var current: Dictionary = {}     # the one he's saying now
var gap_left: float = 0.0
var hidden_seconds: float = 0.0
var hunt_just_ended: float = 0.0 # seconds left to say "she's gone"
var speaker := AudioStreamPlayer.new()
var subtitle := Label.new()
var subtitle_left: float = 0.0


func _ready() -> void:
	layer = 45                    # above the end-of-chapter screen
	add_to_group("guide_voice")
	speaker.bus = "Voice"
	add_child(speaker)
	make_subtitle()
	# New concept: a JSON file is plain text that holds lists and "key: value"
	# pairs. Godot loads it as a resource, and .data is what was inside.
	var file: JSON = load(LINES_FILE)
	for line in file.data:
		if int(line["chapter"]) in [0, GameState.current_chapter]:
			lines.append(line)
	GameState.event_reported.connect(on_event)
	await get_tree().process_frame
	var ghost := get_tree().get_first_node_in_group("ghost") as GhostAI
	if ghost != null:
		ghost.hunt_ended.connect(func(): hunt_just_ended = 40.0)
	if GameState.just_caught:
		GameState.just_caught = false
		on_event("caught")
	elif GameState.current_chapter == 1 and not Settings.guide_voice:
		# With his voice switched off you still need to know about the relics.
		get_tree().call_group("hud", "show_message", "A boy lived here once. Find the twelve things that belonged to him.", 7.0)
	on_event("chapter_begins")


# Something happened: does he have something to say about it?
# Returns true if he will.
func on_event(event: String, nearest: Node = null) -> bool:
	if not Settings.guide_voice:
		return false
	for line in lines:
		if line["trigger"] == event and may_say(line, event, nearest):
			GameState.remember_line(line["id"])
			queue.append({"line": line, "wait": float(line.get("delay", 0.6)), "lasts": float(line.get("lasts", 90.0))})
			if line.get("on_end_screen", false):
				talk_over_the_end_screen()
			return true
	return false


func may_say(line: Dictionary, event: String, nearest: Node) -> bool:
	if GameState.heard_line(line["id"]) and not line.get("repeat", false):
		return false
	if line.get("help", false) and GameState.by_difficulty(false, false, false, true):
		return false
	if line.get("easy_only", false) and GameState.by_difficulty(false, false, true, true):
		return false
	if line.has("count") and GameState.event_count(event) != int(line["count"]):
		return false
	if line.has("skip_with") and GameState.has_item(line["skip_with"]):
		return false
	if line.has("skip_after") and GameState.event_count(line["skip_after"]) > 0:
		return false
	if line.has("near"):
		# get_path() is where a thing sits in the scene, so the name of the
		# puzzle it belongs to is in there too.
		var path := str(nearest.get_path()) if nearest != null else ""
		return line["near"].any(func(part): return part in path)
	return true


## Called by hints.gd when the player has made no progress for minutes.
## Returns false if he has nothing (new) to say about it.
func help_when_stuck(objective_event: String, nearest: Node) -> bool:
	return on_event("stuck:" + objective_event, nearest)


func _process(delta: float) -> void:
	subtitle_left -= delta
	subtitle.modulate.a = clampf(subtitle_left / 0.4, 0.0, 1.0)
	var player := get_tree().get_first_node_in_group("player")
	var ghost := get_tree().get_first_node_in_group("ghost") as GhostAI
	var danger := is_danger(player, ghost)
	watch_the_hunt(delta, player, ghost, danger)
	watch_the_hiding(delta, player, ghost, danger)

	if danger and speaker.playing:
		interrupt()
	if speaker.playing:
		return
	if not current.is_empty():       # he just finished
		current = {}
		gap_left = gap
	gap_left -= delta
	var busy: bool = danger or gap_left > 0.0 or (player != null and player.reading)
	for waiting in queue.duplicate():
		waiting["wait"] -= delta
		if player == null or not player.reading:
			waiting["lasts"] -= delta    # reading a long letter doesn't count
		if waiting["lasts"] <= 0.0:
			queue.erase(waiting)         # old news by now
		elif waiting["wait"] <= 0.0 and not busy:
			queue.erase(waiting)
			say(waiting)
			return


func is_danger(player: Node, ghost: GhostAI) -> bool:
	if player == null or ghost == null or ghost.is_switched_off():
		return false
	return ghost.get_mood() == GhostAI.Mood.HUNTING or ghost.state == GhostAI.State.CATCH


# "She's gone back up": only when it's true, so he waits until she's far away.
func watch_the_hunt(delta: float, player: Node, ghost: GhostAI, danger: bool) -> void:
	if danger:
		hunt_just_ended = 0.0
	if hunt_just_ended <= 0.0 or player == null or ghost == null:
		return
	hunt_just_ended -= delta
	if player.global_position.distance_to(ghost.global_position) > gone_distance:
		hunt_just_ended = 0.0
		on_event("hunt_over")


func watch_the_hiding(delta: float, player: Node, ghost: GhostAI, danger: bool) -> void:
	var alone: bool = ghost == null or ghost.is_switched_off() \
			or player == null or player.global_position.distance_to(ghost.global_position) > gone_distance
	if player == null or not player.is_hidden or danger or not alone:
		hidden_seconds = 0.0
		return
	hidden_seconds += delta
	if hidden_seconds > long_hide:
		hidden_seconds = 0.0
		on_event("hiding_long")


func say(waiting: Dictionary) -> void:
	current = waiting
	var line: Dictionary = waiting["line"]
	speaker.stream = load("res://assets/audio/voice/%s.ogg" % line["id"])
	speaker.play()
	subtitle.text = line["text"]
	subtitle_left = speaker.stream.get_length() + 0.8


# She's coming! He stops talking, and says it again when it's over.
func interrupt() -> void:
	speaker.stop()
	subtitle_left = minf(subtitle_left, 0.4)
	current["wait"] = 2.0
	queue.push_front(current)
	current = {}


## Settings: the guide was switched off.
func be_quiet() -> void:
	speaker.stop()
	queue.clear()
	current = {}
	subtitle_left = 0.0


# The end screen pauses the game, and a paused voice says nothing. So from
# now on this node keeps running while everything else is paused.
func talk_over_the_end_screen() -> void:
	drop_everything_else()
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Move the words to the top, above "Chapter 1 Complete".
	subtitle.set_anchors_preset(Control.PRESET_CENTER_TOP)
	subtitle.offset_left = -460.0
	subtitle.offset_right = 460.0
	subtitle.offset_top = 16.0
	subtitle.offset_bottom = 66.0
	subtitle.vertical_alignment = VERTICAL_ALIGNMENT_TOP


# Drop everything except the closing words.
func drop_everything_else() -> void:
	speaker.stop()
	subtitle_left = 0.0
	queue = queue.filter(func(waiting): return waiting["line"].get("on_end_screen", false))


# While the game is paused the pause menu is on screen: hide the subtitle.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		visible = false
	elif what == NOTIFICATION_UNPAUSED:
		visible = true


func make_subtitle() -> void:
	subtitle.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	subtitle.offset_left = -380.0
	subtitle.offset_right = 380.0
	subtitle.offset_top = -185.0      # just above the HUD's own messages
	subtitle.offset_bottom = -130.0
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.add_theme_color_override("font_color", Color(0.86, 0.87, 0.82))
	subtitle.add_theme_color_override("font_outline_color", Color.BLACK)
	subtitle.add_theme_constant_override("outline_size", 6)
	subtitle.add_theme_font_size_override("font_size", 20)
	subtitle.modulate.a = 0.0
	subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(subtitle)
