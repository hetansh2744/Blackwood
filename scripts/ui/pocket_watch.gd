# pocket_watch.gd
# TIMED TASKS (the heart of the design doc): when a task starts, e.g. opening
# the fuse box panel, a countdown begins. A pocket watch appears in the
# top-right corner and ticks, faster and louder as time runs out.
# If the time runs out, she hunts you: hide!
#
# This node lives in the HUD, so every level has one. Any object can start a
# task like this:
#     var watch = get_tree().get_first_node_in_group("task_timer")
#     watch.start_task("Repair the fuse box", 100.0)
# and must call watch.finish_task() when the player succeeds. Connect to the
# time_ran_out signal to reset the task when the player fails.
#
# The watch face is drawn in code in _draw(), so there's no image to manage.
extends Control

## Sent when the countdown reaches zero (the ghost has just been told to hunt).
signal time_ran_out(task_name: String)
## Sent when the player finished the task in time.
signal task_finished(task_name: String)

const TICK_SOUND := preload("res://assets/audio/sfx/ui/watch_tick.ogg")

## Where the watch sits: its centre, measured from the top-right corner.
@export var corner_offset: Vector2 = Vector2(-80, 110)
@export var radius: float = 40.0

var task_name: String = ""
var duration: float = 0.0
var time_left: float = 0.0
var running: bool = false
var fade: float = 0.0            # 0 = hidden, 1 = fully shown (fades in and out)
var tick_timer: float = 0.0
var tick_player := AudioStreamPlayer.new()


func _ready() -> void:
	add_to_group("task_timer")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	tick_player.stream = TICK_SOUND
	tick_player.bus = "SFX"
	add_child(tick_player)


## Start a timed task. seconds is the Normal-difficulty time; Easy gets more,
## Hard gets less. On Explore the clock runs but she never comes.
func start_task(new_task_name: String, seconds: float) -> void:
	task_name = new_task_name
	duration = seconds * GameState.by_difficulty(1.5, 1.4, 1.0, 0.7)
	time_left = duration
	running = true
	tick_timer = 0.0


## The player did it in time.
func finish_task() -> void:
	if not running:
		return
	running = false
	task_finished.emit(task_name)


## Stop without success or failure (e.g. the task was interrupted).
func cancel_task() -> void:
	running = false


func is_running() -> bool:
	return running


func _process(delta: float) -> void:
	# Fade the watch in while a task runs, out when it's over.
	fade = move_toward(fade, 1.0 if running else 0.0, delta * 2.0)
	if running:
		time_left -= delta
		update_ticking(delta)
		if time_left <= 0.0:
			time_left = 0.0
			run_out()
	queue_redraw()


# 0.0 at the start of the task, 1.0 when time is up.
func urgency() -> float:
	return 1.0 - time_left / maxf(duration, 0.01)


# One tick per second at first; in the last 30% the ticks speed up to
# four per second and get louder, so you can HEAR time running out.
func update_ticking(delta: float) -> void:
	tick_timer -= delta
	if tick_timer > 0.0:
		return
	var hurry := clampf((urgency() - 0.7) / 0.3, 0.0, 1.0)   # 0 until 70%, then up to 1
	tick_timer = lerpf(1.0, 0.25, hurry)
	tick_player.volume_db = lerpf(-8.0, 0.0, hurry)
	tick_player.pitch_scale = randf_range(0.97, 1.03)          # so it doesn't sound robotic
	tick_player.play()


func run_out() -> void:
	running = false
	if GameState.difficulty == GameState.Difficulty.EXPLORE:
		get_tree().call_group("hud", "show_message", "Time's up... but nothing comes for you here. Try again.", 4.0)
	else:
		get_tree().call_group("hud", "show_message", "Time's up. She knows where you are. HIDE!", 4.0)
		get_tree().call_group("ghost", "start_hunt")
		GameState.report("timer:ran_out")
	time_ran_out.emit(task_name)


# --- Drawing the pocket watch ---

func _draw() -> void:
	if fade <= 0.0:
		return
	var centre := Vector2(size.x, 0.0) + corner_offset
	var late := urgency() > 0.75
	# In the last quarter the watch pulses red.
	var pulse := (0.5 + 0.5 * sin(Time.get_ticks_msec() / 120.0)) if late and running else 0.0
	var brass := Color(0.72, 0.58, 0.32, 0.9 * fade)
	var face := Color(0.86, 0.82, 0.70, 0.85 * fade).lerp(Color(0.9, 0.35, 0.3, 0.85 * fade), pulse * 0.5)
	var ink := Color(0.12, 0.10, 0.08, 0.95 * fade)

	# The crown (the knob on top), the brass case, then the face.
	draw_rect(Rect2(centre + Vector2(-5, -radius - 10), Vector2(10, 8)), brass)
	draw_circle(centre, radius + 4.0, brass)
	draw_circle(centre, radius, face)

	# The time that's LEFT, as a dark wedge that shrinks clockwise.
	var left := clampf(time_left / maxf(duration, 0.01), 0.0, 1.0)
	if left > 0.0:
		var points := PackedVector2Array([centre])
		var steps := 48
		for i in steps + 1:
			var angle := -PI / 2.0 + TAU * (1.0 - left) + TAU * left * float(i) / steps
			points.append(centre + Vector2(cos(angle), sin(angle)) * (radius - 6.0))
		draw_colored_polygon(points, Color(0.35, 0.05, 0.04, 0.35 * fade))

	# 12 hour marks around the edge.
	for i in 12:
		var angle := TAU * i / 12.0 - PI / 2.0
		var direction := Vector2(cos(angle), sin(angle))
		draw_line(centre + direction * (radius - 7.0), centre + direction * (radius - 2.0), ink, 2.0)

	# The hand points at where time will run out from (top = zero).
	var hand_angle := -PI / 2.0 + TAU * (1.0 - left)
	draw_line(centre, centre + Vector2(cos(hand_angle), sin(hand_angle)) * (radius - 9.0), ink, 2.5)
	draw_circle(centre, 3.0, ink)

	# Seconds left, written under the watch: 1:23
	var seconds := ceili(time_left)
	var text := "%d:%02d" % [floori(seconds / 60.0), seconds % 60]
	var font := get_theme_default_font()
	var text_width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, 16).x
	draw_string(font, centre + Vector2(-text_width / 2.0, radius + 24.0), text, HORIZONTAL_ALIGNMENT_CENTER, -1, 16, Color(0.92, 0.88, 0.78, fade))
