# place_sound.gd
# A sound that lives at a real spot in the level: a creaking pine, broken
# glass rattling, a loose board banging, an owl in a tree.
# AudioStreamPlayer3D is a speaker placed in the 3D world: it gets quieter
# with distance and you can hear which side it's on.
#
# Two ways to play:
#   - by itself, every min_gap to max_gap seconds
#   - "with_gusts" on: the wind sets it off (night_ambience.gd says when)
extends AudioStreamPlayer3D

@export var sounds: Array[AudioStream] = []
@export var min_gap: float = 40.0      # seconds between sounds
@export var max_gap: float = 100.0
@export var with_gusts: bool = false   # play when a wind gust passes instead
@export_range(0.0, 1.0) var gust_chance: float = 0.7   # not every gust moves it
@export var silent_in_hunt: bool = false   # animals go quiet while she hunts

var wait_left: float = 0.0


func _ready() -> void:
	bus = "World"
	wait_left = randf_range(min_gap * 0.3, max_gap)
	if with_gusts:
		add_to_group("wind_sounds")


# Godot stops calling _process while the game is paused, so the countdown
# pauses too.
func _process(delta: float) -> void:
	if with_gusts:
		return
	wait_left -= delta
	if wait_left <= 0.0:
		wait_left = randf_range(min_gap, max_gap)
		play_random()


# night_ambience.gd calls this on everything in the "wind_sounds" group.
func on_gust() -> void:
	if not with_gusts or randf() > gust_chance:
		return
	# The wind doesn't reach everything at the same moment.
	await get_tree().create_timer(randf_range(0.5, 3.0), false).timeout
	play_random()


func play_random() -> void:
	if sounds.is_empty() or playing:
		return
	if silent_in_hunt:
		var ghost := get_tree().get_first_node_in_group("ghost")
		if ghost and ghost.get_mood() == ghost.Mood.HUNTING:
			return
	stream = sounds.pick_random()
	pitch_scale = randf_range(0.93, 1.07)
	play()
