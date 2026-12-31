# hints.gd
# Helps the player find what the current objective needs, depending on the
# difficulty chosen on New Game (see game_state.gd):
#   Explore / Easy - an arrow at the top of the screen points the way, and
#                    the items glint
#                    During a hunt on Easy the arrow turns red and leads you to
#                    the nearest hiding place instead.
#   Normal         - the items glint, so they're easier to spot in the dark, and
#                    after 3 minutes without progress you get a hint about WHERE
#   Hard           - no help, unless you're stuck: after 5 minutes without
#                    progress you get a hint about WHERE to look
#
# Stuck for 3 minutes on anything but Hard, the guide's voice helps you first
# (guide_voice.gd).
#
# How it knows what to point at: the current objective waits for an event
# (e.g. "picked:fuse"), and every usable object can list the events it helps
# with (hint_events() in interactable.gd). So the 3 fuses are hinted while
# the objective is "Find fuses", and new chapters work without extra code.
#
# Inside the mansion the arrow leads you from door to door (route() in
# house_rooms.gd). Outside, where nothing is in the way, it points straight.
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
var hide_here: Node3D = null         # the nearest hiding place, during a hunt on Easy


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
		hide_here = nearest_hiding_place()
	update_arrow()
	if not targets.is_empty():
		stuck_time += delta
		if stuck_time >= GameState.by_difficulty(normal_hint_delay, normal_hint_delay, normal_hint_delay, hard_hint_delay):
			stuck_time = 0.0
			help_the_player()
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
	# Usable objects, plus places to go (explore_area.gd).
	for thing in get_tree().get_nodes_in_group("interactable") + get_tree().get_nodes_in_group("hint_target"):
		var helps: bool = wanted != "" and thing.enabled and is_shown(thing) and wanted in thing.hint_events()
		if helps:
			targets.append(thing)
		# Only small pickups glint (doors and the fuse box are easy to see).
		if "item_id" in thing:
			set_glint(thing, helps and use_glint())


# Is this thing switched on? Something locked in a box is hidden, so we don't
# point at it yet. But a whole ROOM may be hidden just because nobody can see
# into it right now (house_rooms.gd), and that doesn't count.
func is_shown(thing: Node) -> bool:
	var node := thing
	while node is Node3D and not node.has_meta("bounds"):
		if not node.visible:
			return false
		node = node.get_parent()
	return true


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


# Easy only: while she hunts you, where can you hide?
func nearest_hiding_place() -> Node3D:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	var ghost := get_tree().get_first_node_in_group("ghost") as GhostAI
	if player == null or ghost == null or GameState.difficulty != GameState.Difficulty.EASY:
		return null
	if player.is_hidden or player.is_caught or ghost.get_mood() != GhostAI.Mood.HUNTING:
		return null
	var best: Node3D = null
	var best_metres := 65.0              # farther than this is no use
	for thing in get_tree().get_nodes_in_group("interactable"):
		# Every hiding place has a HidePoint: that's where your eyes go.
		if not thing.enabled or not thing.has_node("HidePoint") or not is_shown(thing):
			continue
		var route := find_route(player.global_position, thing.exit_point.global_position)
		if route.size() == 2 and not same_room(route[0], route[1]):
			continue                     # behind a locked door
		var metres := length_of(route)
		# Past HER? Only if there is nowhere else to go.
		if is_near_route(ghost.global_position, route):
			metres += 25.0
		# Keep pointing at the same place, unless another is clearly better:
		# an arrow that changes its mind is no help when you're running.
		if thing == hide_here:
			metres -= 4.0
		if metres < best_metres:
			best = thing
			best_metres = metres
	return best


# Does this route pass close to her? (Seen from above, 2.5 metres.) If she is
# already that close, only a route that brings you even closer counts.
func is_near_route(her: Vector3, route: PackedVector3Array) -> bool:
	var she := Vector2(her.x, her.z)
	var too_close := minf(2.5, Vector2(route[0].x, route[0].z).distance_to(she) - 0.4)
	for i in range(1, route.size()):
		var a := Vector2(route[i - 1].x, route[i - 1].z)
		var b := Vector2(route[i].x, route[i].z)
		if Geometry2D.get_closest_point_to_segment(she, a, b).distance_to(she) < too_close:
			return true
	return false


func same_room(a: Vector3, b: Vector3) -> bool:
	var house := get_tree().get_first_node_in_group("route_finder")
	return house == null or house.room_at(a + Vector3.UP) == house.room_at(b + Vector3.UP)


func nearest_target(only_with_area: bool = false) -> Node3D:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return null
	var best: Node3D = null
	var best_metres := 0.0
	for thing in targets:
		if not is_instance_valid(thing) or (only_with_area and thing.hint_area == ""):
			continue
		var metres := length_of(find_route(player.global_position, thing.global_position))
		if best == null or metres < best_metres:
			best = thing
			best_metres = metres
	return best


# The points to walk to, one after another; the last one is the goal.
func find_route(from: Vector3, to: Vector3) -> PackedVector3Array:
	var finder := get_tree().get_first_node_in_group("route_finder")
	var points: PackedVector3Array = finder.route(from, to) if finder != null else PackedVector3Array([to])
	points.insert(0, from)
	return points


func length_of(points: PackedVector3Array) -> float:
	var metres := 0.0
	for i in range(1, points.size()):
		metres += Vector2(points[i].x - points[i - 1].x, points[i].z - points[i - 1].z).length()
	return metres


# Work out which way the arrow points: the angle between where the camera
# looks and where to walk next (the next doorway, or the target itself),
# seen from above. The number under it is the whole walk, doors and all.
func update_arrow() -> void:
	arrow_distance = -1.0
	if not use_arrow():
		return
	var hiding := hide_here != null and is_instance_valid(hide_here)
	var target := hide_here if hiding else nearest_target()
	var camera := get_viewport().get_camera_3d()
	if target == null or camera == null:
		return
	var goal: Vector3 = target.exit_point.global_position + Vector3.UP if hiding else target.global_position
	# Standing in front of it: now point at the hiding place itself, so you
	# know what to look at when you press E.
	if hiding and Vector2(goal.x - camera.global_position.x, goal.z - camera.global_position.z).length() < 0.9:
		goal = target.hide_point.global_position
	var points := find_route(camera.global_position, goal)
	if points.size() == 2:                # in this same room
		points = around_corners(points, target)
	# Already standing in the next doorway? Then look past it to the one after.
	var next := 1
	if points.size() > 2 and Vector2(points[1].x - points[0].x, points[1].z - points[0].z).length() < 0.8:
		next = 2
	var walk_to := points[next]
	if next == 2:      # still half in the doorway: don't point into its frame
		walk_to = around_corners(PackedVector3Array([points[0], points[2]]), target)[1]
	var to_target := walk_to - camera.global_position
	var forward := -camera.global_transform.basis.z
	# Flatten both onto the ground, then measure the turn from one to the other.
	var flat_to := Vector2(to_target.x, to_target.z)
	var flat_forward := Vector2(forward.x, forward.z)
	if flat_to.length() < 0.01 or flat_forward.length() < 0.01:
		return
	arrow_angle = flat_forward.angle_to(flat_to)
	arrow_distance = length_of(points)


# In the same room, but with a wall in between (the alleys of the catacombs)?
# Then use the ghost's walkable map to find the way around it. Without this the
# arrow would point straight at the bare wall.
func around_corners(points: PackedVector3Array, target: Node3D) -> PackedVector3Array:
	var world := get_viewport().get_camera_3d().get_world_3d()
	var player := get_tree().get_first_node_in_group("player")
	# Look along the line twice: at eye height for walls, and at knee height for
	# the low things you can look over but not walk through, like a pew.
	var blocked := false
	for lower in [Vector3.ZERO, Vector3(0, 1.1, 0)]:
		var query := PhysicsRayQueryParameters3D.create(points[0] - lower, points[1] - lower, 1)
		if player != null:
			query.exclude = [player.get_rid()]
		var hit := world.direct_space_state.intersect_ray(query)
		# Nothing in the way, or only the thing itself (or its own edge)?
		if not hit.is_empty() and hit.collider != target and hit.position.distance_to(points[1] - lower) >= 0.6:
			blocked = true
	if not blocked:
		return points
	var path := NavigationServer3D.map_get_path(world.navigation_map, points[0] - Vector3(0, 1.5, 0), points[1], true)
	if path.size() < 2 or Vector2(path[-1].x - points[1].x, path[-1].z - points[1].z).length() > 1.8:
		return points                     # she can't get there either: point straight at it
	path[0] = points[0]
	path.append(points[1])
	# Corners you are already standing on don't count.
	while path.size() > 2 and Vector2(path[1].x - path[0].x, path[1].z - path[0].z).length() < 0.7:
		path.remove_at(1)
	return path


# _draw() is where a Control draws simple shapes itself.
func _draw() -> void:
	var hiding := hide_here != null
	if arrow_distance < (0.0 if hiding else arrow_hide_distance):
		return
	var centre := Vector2(size.x / 2.0, 70.0)
	var colour := Color(1.0, 0.3, 0.22, 0.95) if hiding else Color(0.92, 0.88, 0.78, 0.55)
	# A chevron pointing up, turned by arrow_angle (up = straight ahead).
	var points := PackedVector2Array([Vector2(0, -14), Vector2(11, 9), Vector2(0, 3), Vector2(-11, 9)])
	for i in points.size():
		points[i] = centre + points[i].rotated(arrow_angle)
	draw_colored_polygon(points, colour)
	var font := get_theme_default_font()
	var text := ("HIDE   %d m" if hiding else "%d m") % roundi(arrow_distance)
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, 14).x
	draw_string(font, centre + Vector2(-width / 2.0, 34), text, HORIZONTAL_ALIGNMENT_CENTER, -1, 14, colour)


# Stuck for a while. The guide's voice helps first (never on Hard). When he has
# nothing new to say, or he's switched off, Normal and Hard show a text hint.
func help_the_player() -> void:
	var tracker := get_tree().get_first_node_in_group("objectives")
	var guide := get_tree().get_first_node_in_group("guide_voice")
	if guide != null and tracker != null and tracker.get_current_objective() != null:
		if guide.help_when_stuck(tracker.get_current_objective().complete_on, nearest_target()):
			return
	if not use_arrow():
		give_area_hint()


# Normal and Hard: say roughly where the nearest one is.
func give_area_hint() -> void:
	var target := nearest_target(true)
	if target != null:
		get_tree().call_group("hud", "show_message", target.hint_area, 8.0)
