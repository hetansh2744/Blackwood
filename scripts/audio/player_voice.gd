# player_voice.gd
# The player character's voice lines, with subtitles.
#
# The lines for each chapter are in data/voice/chapterN.json. Each line has
# a "trigger": a game EVENT (the same events objectives use, see
# objective_tracker.gd), e.g. "picked:shed_key". When that event is reported,
# the line plays once, and its words appear as a subtitle.
# Optional "count": play only when the event has happened that many times
# (the 1st, 2nd and 3rd fuse each get their own line).
#
# The audio files are assets/audio/voice/<id>.ogg, made with
# tools/voice/make_voice_lines.py. Their volume is the "Voice" slider in
# Settings (the Voice audio bus).
#
# This node lives in the HUD, so every level has one.
extends Node

## If two lines trigger close together, the second waits its turn, but a
## line that waited longer than this (seconds) is dropped: it's old news.
@export var max_wait: float = 6.0

var lines: Array = []                 # this chapter's lines (from the JSON file)
var queue: Array = []                 # lines waiting to play: [line, time queued]
var player := AudioStreamPlayer.new()
var subtitle := Label.new()
var subtitle_timer: float = 0.0


func _ready() -> void:
	add_to_group("player_voice")
	player.bus = "Voice"
	add_child(player)
	make_subtitle_label()
	load_lines(GameState.current_chapter)
	GameState.event_reported.connect(_on_event_reported)


# Read the chapter's lines. New concept: Godot loads a .json file as a JSON
# resource, and .data holds what was in it (here an Array of Dictionaries).
func load_lines(chapter: int) -> void:
	var path := "res://data/voice/chapter%d.json" % chapter
	if not ResourceLoader.exists(path):
		return
	var json: JSON = load(path)
	lines = json.data


func _on_event_reported(event: String) -> void:
	for line in lines:
		if line["trigger"] != event:
			continue
		if line.has("count") and GameState.event_count(event) != int(line["count"]):
			continue
		if GameState.is_done("voice:" + line["id"]):
			continue   # already said this playthrough
		GameState.mark_done("voice:" + line["id"])
		queue.append([line, Time.get_ticks_msec() / 1000.0])


func _process(delta: float) -> void:
	# Fade the subtitle out after its line.
	if subtitle_timer > 0.0:
		subtitle_timer -= delta
		subtitle.modulate.a = clampf(subtitle_timer / 0.4, 0.0, 1.0)
	if player.playing or queue.is_empty():
		return
	var next: Array = queue.pop_front()
	if Time.get_ticks_msec() / 1000.0 - next[1] > max_wait:
		return   # too old, skip it (the next one is checked next frame)
	say(next[0])


func say(line: Dictionary) -> void:
	var path := "res://assets/audio/voice/%s.ogg" % line["id"]
	if ResourceLoader.exists(path):
		player.stream = load(path)
		player.play()
		subtitle_timer = player.stream.get_length() + 1.0
	else:
		subtitle_timer = 3.0   # no audio yet: just show the words
	subtitle.text = line["text"]
	subtitle.modulate.a = 1.0


func make_subtitle_label() -> void:
	# Bottom-centre, just above the HUD's message line.
	subtitle.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	subtitle.offset_left = -420.0
	subtitle.offset_right = 420.0
	subtitle.offset_top = -200.0
	subtitle.offset_bottom = -150.0
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.add_theme_color_override("font_color", Color(0.85, 0.88, 0.92))
	subtitle.add_theme_color_override("font_outline_color", Color.BLACK)
	subtitle.add_theme_constant_override("outline_size", 5)
	subtitle.add_theme_font_size_override("font_size", 19)
	subtitle.modulate.a = 0.0
	subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The HUD is a CanvasLayer; the label must be its child to be drawn.
	get_parent().add_child.call_deferred(subtitle)
