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
extends Node3D

@export var doors: Node3D                       # the node that holds every door
## Openings without a door, as pairs of room names: ["EastHallway", "ServantsPassage"]
@export var archways: Array[PackedStringArray] = []

var links: Array[Dictionary] = []     # each one: door (or null), rooms a and b, open_until
var current_room: Node3D = null
var timer: float = 0.0
var now: float = 0.0                  # seconds since the level started


func _ready() -> void:
	for pair in archways:
		links.append({"door": null, "a": get_node(pair[0]), "b": get_node(pair[1]), "open_until": 0.0})
	for door in doors.get_children():
		# Look half a metre to each side of the middle of the door.
		var middle: Vector3 = door.to_global(Vector3(0, 1, 0.49))
		var sideways: Vector3 = door.global_transform.basis.x.normalized() * 0.5
		var a := room_at(middle + sideways)
		var b := room_at(middle - sideways)
		if a != null and b != null and a != b:
			links.append({"door": door, "a": a, "b": b, "open_until": 0.0})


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
			if link.a == visible_rooms[i] and not link.b in visible_rooms:
				visible_rooms.append(link.b)
			elif link.b == visible_rooms[i] and not link.a in visible_rooms:
				visible_rooms.append(link.a)
		i += 1
	for room in get_children():
		if room.has_meta("bounds"):
			room.visible = room in visible_rooms


func is_link_open(link: Dictionary) -> bool:
	if link.door == null:
		return true
	if link.door.is_open:
		link.open_until = now + 1.0        # a closing door needs a moment to shut
	return now < link.open_until
