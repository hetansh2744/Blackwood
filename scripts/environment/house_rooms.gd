# house_rooms.gd
# Keeps the house fast: only the rooms you could possibly SEE are drawn.
#
# How: a closed door blocks the view completely. So we start in the room the
# player is in and "walk" through every open door (and every archway, which
# is always open). Each room we reach is shown, all the others are hidden.
# Hidden rooms keep their walls solid, they just aren't drawn or lit.
#
# Put this on the node that holds the rooms. Each room is a Node3D with a
# "bounds" value in its Metadata (an AABB: a box, corner + size). Which rooms
# a door joins is worked out by itself, from where the door stands.
#
# Because it knows every room and every door, it does two more jobs:
#   place_name_at() - the name of a room, for the HUD ("title" in its Metadata)
#   route()         - the way from one spot to another THROUGH THE DOORS, so
#                     the Easy arrow never points at a wall
extends Node3D

@export var doors: Node3D                       # the node that holds every door
## Openings without a door, as pairs of room names: ["EastHallway", "ServantsPassage"]
@export var archways: Array[PackedStringArray] = []

var links: Array[Dictionary] = []     # each one: door (or null), rooms a and b, open_until
var current_room: Node3D = null
var timer: float = 0.0
var now: float = 0.0                  # seconds since the level started


func _ready() -> void:
	add_to_group("place_names")
	add_to_group("route_finder")
	for pair in archways:
		var room_a: Node3D = get_node(pair[0])
		var room_b: Node3D = get_node(pair[1])
		# The opening is in the middle of the edge the two rooms share.
		var shared: AABB = room_a.get_meta("bounds").intersection(room_b.get_meta("bounds"))
		links.append({"door": null, "a": room_a, "b": room_b, "open_until": 0.0, "middle": shared.get_center()})
	for door in doors.get_children():
		# Look half a metre to each side of the middle of the door.
		var middle: Vector3 = door.to_global(Vector3(0, 1, 0.49))
		var sideways: Vector3 = door.global_transform.basis.x.normalized() * 0.5
		var a := room_at(middle + sideways)
		var b := room_at(middle - sideways)
		if a != null and b != null and a != b:
			links.append({"door": door, "a": a, "b": b, "open_until": 0.0, "middle": middle})


func _process(delta: float) -> void:
	now += delta
	timer -= delta
	if timer > 0.0:
		return
	timer = 0.05   # 20 times a second is enough
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var room := room_at(camera.global_position)
	if room != null:
		current_room = room
	if current_room != null:
		show_rooms()


func room_at(point: Vector3) -> Node3D:
	for room in get_children():
		if room.has_meta("bounds") and room.get_meta("bounds").has_point(point):
			return room
	return null


func show_rooms() -> void:
	var visible_rooms: Array[Node3D] = [current_room]
	var i := 0
	while i < visible_rooms.size():        # the list grows while we go through it
		for link in links:
			if not is_link_open(link):
				continue
			# The rooms next door are always shown, because their light falls in
			# here. Rooms behind THOSE only when their doorway is on screen.
			if i > 0 and not is_on_screen(link):
				continue
			if link.a == visible_rooms[i] and not link.b in visible_rooms:
				visible_rooms.append(link.b)
			elif link.b == visible_rooms[i] and not link.a in visible_rooms:
				visible_rooms.append(link.a)
		i += 1
	for room in get_children():
		if room.has_meta("bounds"):
			room.visible = room in visible_rooms


# Can the camera see any part of this doorway? A little slow to say no (half a
# second), so nothing pops in and out when you turn your head quickly.
func is_on_screen(link: Dictionary) -> bool:
	var camera := get_viewport().get_camera_3d()
	var middle: Vector3 = link.middle
	var close := camera.global_position.distance_to(middle) < 2.5
	# The frustum is the pyramid of space the camera sees: six planes. Something
	# is outside when it's more than its own size beyond one of them.
	var seen := true
	for plane in camera.get_frustum():
		if plane.distance_to(middle) > 1.8:
			seen = false
			break
	if close or seen:
		link["seen_until"] = now + 0.5
	return now < link.get("seen_until", 0.0)


func is_link_open(link: Dictionary) -> bool:
	if link.door == null:
		return true
	if link.door.is_open:
		link.open_until = now + 1.0        # a closing door needs a moment to shut
	return now < link.open_until


## The name of the room at this point, for the HUD.
func place_name_at(point: Vector3) -> String:
	var room := room_at(point)
	return str(room.get_meta("title", "")) if room != null else ""


## The way from one spot to another: a list of points to walk to, one for each
## doorway on the way, and the goal itself last. Locked doors are not used.
##
## How: we spread out from the starting room, always continuing from the room
## with the shortest walk so far, and remember how we got to each room. (This
## well-known recipe is called Dijkstra's algorithm.)
func route(from: Vector3, to: Vector3) -> PackedVector3Array:
	var start := room_at(from)
	var goal := room_at(to)
	if start == null or goal == null or start == goal:
		return PackedVector3Array([to])
	var walked := {start: 0.0}                          # room -> metres walked to get there
	var points := {start: PackedVector3Array([])}       # room -> the doorways used so far
	var to_do: Array[Node3D] = [start]
	while not to_do.is_empty():
		to_do.sort_custom(func(a, b): return walked[a] < walked[b])
		var room: Node3D = to_do.pop_front()
		for link in links:
			if (link.a != room and link.b != room) or (link.door != null and link.door.locked):
				continue
			var next: Node3D = link.b if link.a == room else link.a
			var here: Vector3 = from if points[room].is_empty() else points[room][-1]
			var metres: float = walked[room] + here.distance_to(link.middle)
			if next == goal:
				metres += link.middle.distance_to(to)   # so the best LAST door wins too
			if not walked.has(next) or metres < walked[next]:
				walked[next] = metres
				points[next] = points[room] + PackedVector3Array([link.middle])
				if next != goal and not next in to_do:
					to_do.append(next)
	if not points.has(goal):
		return PackedVector3Array([to])                 # no way there: just point at it
	return points[goal] + PackedVector3Array([to])
