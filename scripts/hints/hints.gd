# hints.gd
# Helps the player find what the current objective needs, depending on the
# difficulty chosen on New Game (see game_state.gd):
#   Explore / Easy - an arrow at the top of the screen points the way, and
#                    the items glint
#   Normal         - the items glint, so they're easier to spot in the dark, and
#                    after 3 minutes without progress you get a hint about WHERE
#   Hard           - no help, unless you're stuck: after 5 minutes without
#                    progress you get a hint about WHERE to look
#
# How it knows what to point at: the current objective waits for an event
# (e.g. "picked:fuse"), and every usable object can list the events it helps
# with (hint_events() in interactable.gd). So the 3 fuses are hinted while
# the objective is "Find fuses", and new chapters work without extra code.
#
# This node lives in the HUD. It draws the arrow itself in _draw().
extends Control

## Seconds without progress before Hard difficulty gives an area hint.
@export var hard_hint_delay: float = 300.0
## The same for Normal.
@export var normal_hint_delay: float = 180.0
## The arrow hides when you're this close (metres): you're there.
@export var arrow_hide_distance: float = 2.5

const GLINT_SCRIPT := preload("res://scripts/hints/hint_glint.gd")

var targets: Array[Node3D] = []      # objects the current objective needs
var refresh_timer: float = 0.0
var stuck_time: float = 0.0          # Hard: seconds since the last progress
var arrow_angle: float = 0.0         # where the arrow points (0 = straight ahead)
var arrow_distance: float = -1.0     # metres to the nearest target, -1 = none


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE   # never blocks clicks
	set_anchors_preset(Control.PRESET_FULL_RECT)
	GameState.event_reported.connect(_on_event_reported)


func _on_event_reported(_event: String) -> void:
	stuck_time = 0.0          # progress! (or at least something happened)
	refresh_timer = 0.0       # look for the new targets straight away


func use_arrow() -> bool:
	return GameState.by_difficulty(true, true, false, false)


func use_glint() -> bool:
	return GameState.by_difficulty(true, true, true, false)


func _process(delta: float) -> void:
	refresh_timer -= delta
	if refresh_timer <= 0.0:
		refresh_timer = 0.5     # twice a second is plenty
		find_targets()
	update_arrow()
	if not use_arrow() and not targets.is_empty():   # Normal and Hard
		stuck_time += delta
		if stuck_time >= GameState.by_difficulty(0.0, 0.0, normal_hint_delay, hard_hint_delay):
			stuck_time = 0.0
			give_area_hint()
	queue_redraw()   # ask Godot to call _draw() again this frame


# Collect the objects that help with the current objective, and switch
# their glints on (and every other glint off).
func find_targets() -> void:
	var wanted := ""
	var tracker := get_tree().get_first_node_in_group("objectives")
	if tracker != null:
		var objective: Objective = tracker.get_current_objective()
		if objective != null:
			wanted = objective.complete_on
	targets.clear()
	for thing in get_tree().get_nodes_in_group("interactable"):
		var helps: bool = wanted != "" and thing.is_visible_in_tree() and thing.enabled and wanted in thing.hint_events()
		if helps:
			targets.append(thing)
		# Only small pickups glint (doors and the fuse box are easy to see).
		if "item_id" in thing:
			set_glint(thing, helps and use_glint())


func set_glint(thing: Node3D, on: bool) -> void:
	var glint: Node3D = thing.get_node_or_null("HintGlint")
	if on and glint == null:
		glint = MeshInstance3D.new()
		glint.name = "HintGlint"
		glint.set_script(GLINT_SCRIPT)
		glint.position = Vector3(0, 0.1, 0)
		thing.add_child(glint)
	if glint != null:
		glint.visible = on


func nearest_target(only_with_area: bool = false) -> Node3D:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return null
	var best: Node3D = null
	for thing in targets:
		if not is_instance_valid(thing) or (only_with_area and thing.hint_area == ""):
			continue
		if best == null or player.global_position.distance_to(thing.global_position) < player.global_position.distance_to(best.global_position):
			best = thing
	return best


# Work out which way the arrow points: the angle between where the camera
# looks and where the nearest target is, seen from above.
func update_arrow() -> void:
	arrow_distance = -1.0
	if not use_arrow():
		return
	var target := nearest_target()
	var camera := get_viewport().get_camera_3d()
	if target == null or camera == null:
		return
	var to_target := target.global_position - camera.global_position
	var forward := -camera.global_transform.basis.z
	# Flatten both onto the ground, then measure the turn from one to the other.
	var flat_to := Vector2(to_target.x, to_target.z)
	var flat_forward := Vector2(forward.x, forward.z)
	if flat_to.length() < 0.01 or flat_forward.length() < 0.01:
		return
	arrow_angle = flat_forward.angle_to(flat_to)
	arrow_distance = flat_to.length()


# _draw() is where a Control draws simple shapes itself.
func _draw() -> void:
	if arrow_distance < arrow_hide_distance:
		return
	var centre := Vector2(size.x / 2.0, 70.0)
	var colour := Color(0.92, 0.88, 0.78, 0.55)
	# A chevron pointing up, turned by arrow_angle (up = straight ahead).
	var points := PackedVector2Array([Vector2(0, -14), Vector2(11, 9), Vector2(0, 3), Vector2(-11, 9)])
	for i in points.size():
		points[i] = centre + points[i].rotated(arrow_angle)
	draw_colored_polygon(points, colour)
	var font := get_theme_default_font()
	var text := "%d m" % roundi(arrow_distance)
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, 14).x
	draw_string(font, centre + Vector2(-width / 2.0, 34), text, HORIZONTAL_ALIGNMENT_CENTER, -1, 14, colour)


# Normal and Hard, stuck for a while: say roughly where the nearest one is.
func give_area_hint() -> void:
	var target := nearest_target(true)
	if target != null:
		get_tree().call_group("hud", "show_message", target.hint_area, 8.0)
