# dead_vines.gd
# Grows dry, dead vines over a flat area (a glass wall, a fence, a roof)
# when the level starts. Each vine is a thin wiggly tube that climbs upward
# (or hangs down), splitting into smaller tendrils as it goes.
#
# How to use: add a Node3D, attach this script, and point the node so its
# local X axis runs along the wall and its local Y axis runs up the wall.
# The vines grow inside a rectangle "area" (width x height) starting at the
# node's origin, and sit a few centimetres in front of the wall (+Z).
#
# @tool means the script also runs in the Godot editor, so you can see the
# vines there and change the settings live.
@tool
extends MeshInstance3D

@export var vine_seed: int = 1 :
	set(value):
		vine_seed = value
		_rebuild()
@export var area: Vector2 = Vector2(4.0, 3.0) :      # width, height in metres
	set(value):
		area = value
		_rebuild()
@export var vine_count: int = 4 :
	set(value):
		vine_count = value
		_rebuild()
@export var hang_down: bool = false :   # true = vines droop from the top edge
	set(value):
		hang_down = value
		_rebuild()
@export var thickness: float = 0.025 :  # radius of the main stems
	set(value):
		thickness = value
		_rebuild()
@export var vine_material: Material = preload("res://assets/materials/world/bark_wrapped.tres")

var rng := RandomNumberGenerator.new()
var tool := SurfaceTool.new()


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	rng.seed = vine_seed
	tool.clear()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in vine_count:
		# Spread the starting points along the bottom (or top) edge.
		var x := (i + rng.randf_range(0.2, 0.8)) / vine_count * area.x
		var start := Vector3(x, area.y if hang_down else 0.0, 0.04)
		var up := Vector3(rng.randf_range(-0.3, 0.3), -1.0 if hang_down else 1.0, 0.0).normalized()
		var length := area.y * rng.randf_range(0.5, 1.0)
		grow_vine(start, up, length, thickness, 3)
	tool.generate_normals()
	mesh = tool.commit()
	material_override = vine_material
	# Thin vines don't need to cast shadows; skipping them saves performance.
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# One stem: walk forward in short wobbly steps, sometimes sprouting a side tendril.
func grow_vine(pos: Vector3, dir: Vector3, length: float, radius: float, levels: int) -> void:
	var step := 0.18
	var steps := int(length / step)
	for s in steps:
		# Wobble left/right a little, but keep heading the same overall way.
		dir = (dir + Vector3(rng.randf_range(-0.45, 0.45), rng.randf_range(-0.1, 0.1), 0.0)).normalized()
		var next := pos + dir * step
		# Stay inside the area and flat against the wall.
		next.x = clamp(next.x, 0.0, area.x)
		next.y = clamp(next.y, 0.0, area.y)
		next.z = 0.04 + rng.randf_range(-0.015, 0.015)
		var r2: float = radius * 0.97
		add_tube(pos, next, radius, r2)
		pos = next
		radius = r2
		# Now and then, a thinner tendril branches off sideways.
		if levels > 0 and rng.randf() < 0.12:
			var side := Vector3(rng.randf_range(-1.0, 1.0), dir.y * 0.4, 0.0).normalized()
			grow_vine(pos, side, length * 0.35, radius * 0.6, levels - 1)


# A 5-sided tube from a to b (enough for something this thin).
func add_tube(a: Vector3, b: Vector3, r1: float, r2: float) -> void:
	var axis := (b - a).normalized()
	var side := axis.cross(Vector3(0, 0, 1)).normalized()
	if side.length() < 0.1:
		side = Vector3(1, 0, 0)
	var other := axis.cross(side)
	var sides := 5
	for i in sides:
		var a1 := TAU * i / sides
		var a2 := TAU * (i + 1) / sides
		var o1 := side * cos(a1) + other * sin(a1)
		var o2 := side * cos(a2) + other * sin(a2)
		var p1 := a + o1 * r1
		var p2 := a + o2 * r1
		var p3 := b + o2 * r2
		var p4 := b + o1 * r2
		var u1 := float(i) / sides
		var u2 := float(i + 1) / sides
		tool.set_uv(Vector2(u1, 0)); tool.add_vertex(p1)
		tool.set_uv(Vector2(u2, 0)); tool.add_vertex(p2)
		tool.set_uv(Vector2(u2, 1)); tool.add_vertex(p3)
		tool.set_uv(Vector2(u1, 0)); tool.add_vertex(p1)
		tool.set_uv(Vector2(u2, 1)); tool.add_vertex(p3)
		tool.set_uv(Vector2(u1, 1)); tool.add_vertex(p4)
