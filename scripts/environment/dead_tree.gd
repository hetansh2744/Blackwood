# dead_tree.gd
# A bare, twisted dead tree, grown by code when the level loads.
# Every tree with a different "tree_seed" grows a different shape, so one
# scene can fill the whole estate with trees that don't look copy-pasted.
#
# New concept: SurfaceTool lets a script build a 3D mesh (triangles) piece by
# piece. Each branch here is a bent, tapering tube; branches split into
# smaller branches, a few times over, ending in thin twigs. The bark picture
# is wrapped around each tube (UV mapping), like paper around a pencil.
#
# Tick "broken" for a tree whose trunk snapped off: a jagged stump with a
# few dead stubs, great for making the yard look neglected.
extends StaticBody3D

@export var tree_seed: int = 1
@export var height: float = 9.0          # rough height of the whole tree, metres
@export var trunk_radius: float = 0.35
@export var branch_levels: int = 5       # how many times branches split
@export var broken: bool = false
@export var bark_material: Material = preload("res://assets/materials/world/bark_wrapped.tres")

const SIDES := 9                         # corners around a thick tube
const BARK_TILE := 1.4                   # metres of trunk per bark picture

var rng := RandomNumberGenerator.new()
var tool := SurfaceTool.new()


func _ready() -> void:
	rng.seed = tree_seed
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)

	var lean := Vector3(rng.randf_range(-0.2, 0.2), 1.0, rng.randf_range(-0.2, 0.2)).normalized()
	add_roots()
	if broken:
		# A short snapped trunk with a couple of dead stubs.
		var top: Array = grow(Vector3(0, -0.2, 0), lean, height * rng.randf_range(0.25, 0.45), trunk_radius, 0, 4)
		add_jagged_top(top[0], top[1], top[2])
		for i in rng.randi_range(1, 2):
			var out := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.1, 0.6), rng.randf_range(-1, 1)).normalized()
			var stub_start: Vector3 = top[0] * rng.randf_range(0.5, 0.9)
			grow(stub_start, out, height * 0.15, trunk_radius * 0.3, 0, 2)
	else:
		grow(Vector3(0, -0.2, 0), lean, height * 0.45, trunk_radius, branch_levels, 5)

	tool.index()             # share corners, so the tubes look round, not faceted
	tool.generate_normals()
	tool.generate_tangents()
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = tool.commit()
	mesh_instance.material_override = bark_material
	add_child(mesh_instance)

	# Only the trunk is solid, so the player bumps into it.
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = trunk_radius
	cylinder.height = 3.0
	shape.shape = cylinder
	shape.position.y = 1.5
	add_child(shape)


# Grow one branch from "start" in "direction". Returns [end point, direction,
# end radius] so a broken trunk knows where it stopped.
func grow(start: Vector3, direction: Vector3, length: float, radius: float, levels_left: int, segments: int) -> Array:
	var point := start
	var r := radius
	var v := 0.0
	var sides := SIDES if radius > 0.08 else 5
	for i in segments:
		# Bend a little each segment: branches are never perfectly straight.
		var bend := Vector3(rng.randf_range(-0.35, 0.35), rng.randf_range(-0.05, 0.25), rng.randf_range(-0.35, 0.35))
		direction = (direction + bend * 0.45).normalized()
		var next := point + direction * (length / segments)
		var next_r := r * 0.86
		v = add_tube(point, next, r, next_r, v, sides)
		point = next
		r = next_r
	if levels_left > 0:
		# Split into 2-3 smaller branches pointing outwards and mostly up.
		var count := rng.randi_range(2, 3)
		for i in count:
			var out := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.0, 1.0), rng.randf_range(-1, 1))
			var new_dir := (direction * 0.55 + out.normalized() * 0.75).normalized()
			var child_segments := maxi(2, segments - 1)
			grow(point, new_dir, length * rng.randf_range(0.5, 0.72), r * rng.randf_range(0.6, 0.8), levels_left - 1, child_segments)
		# Sometimes a side branch sprouts lower down the same branch.
		if levels_left >= 2 and rng.randf() < 0.4:
			var side_start := start.lerp(point, rng.randf_range(0.3, 0.7))
			var side_dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.1, 0.8), rng.randf_range(-1, 1)).normalized()
			grow(side_start, side_dir, length * 0.45, r * 0.6, levels_left - 2, 2)
	return [point, direction, r]


# A flared base with a few roots going into the ground.
func add_roots() -> void:
	for i in rng.randi_range(3, 5):
		var angle := rng.randf_range(0, TAU)
		var out := Vector3(cos(angle), -0.35, sin(angle)).normalized()
		var start := Vector3(0, 0.5, 0)
		add_tube(start, start + out * trunk_radius * 3.5, trunk_radius * 0.7, trunk_radius * 0.15, 0.0, 6)


# The splintered top of a snapped trunk: a ring of spikes of different heights.
func add_jagged_top(top: Vector3, direction: Vector3, radius: float) -> void:
	var side := direction.cross(Vector3.FORWARD).normalized()
	var up := direction.cross(side).normalized()
	for i in 7:
		var angle := TAU * i / 7.0
		var base := top + (side * cos(angle) + up * sin(angle)) * radius * 0.6
		var spike_tip := base + direction * rng.randf_range(0.1, 0.6)
		add_tube(base, spike_tip, radius * 0.45, 0.01, 0.0, 4)


# Add a tapered tube between two points (radius r1 at a, r2 at b).
# v_start is how far up the bark picture we already are, so the bark
# continues smoothly from one segment to the next. Returns the new v.
func add_tube(a: Vector3, b: Vector3, r1: float, r2: float, v_start: float, sides: int) -> float:
	var axis := (b - a).normalized()
	var side := axis.cross(Vector3.FORWARD if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
	var up := axis.cross(side).normalized()
	var v_end := v_start + a.distance_to(b) / BARK_TILE
	# The bark picture is repeated around the tube, more times on thick tubes.
	var u_repeat := maxf(1.0, roundf(TAU * r1 / BARK_TILE * 1.5))
	for i in sides:
		var t1 := TAU * i / sides
		var t2 := TAU * (i + 1) / sides
		var o1 := side * cos(t1) + up * sin(t1)
		var o2 := side * cos(t2) + up * sin(t2)
		var u1 := float(i) / sides * u_repeat
		var u2 := float(i + 1) / sides * u_repeat
		quad(a + o1 * r1, a + o2 * r1, b + o2 * r2, b + o1 * r2,
			Vector2(u1, v_start), Vector2(u2, v_start), Vector2(u2, v_end), Vector2(u1, v_end))
	return v_end


# Two triangles making one face of a tube.
func quad(p1: Vector3, p2: Vector3, p3: Vector3, p4: Vector3, t1: Vector2, t2: Vector2, t3: Vector2, t4: Vector2) -> void:
	tool.set_uv(t1); tool.add_vertex(p1)
	tool.set_uv(t3); tool.add_vertex(p3)
	tool.set_uv(t2); tool.add_vertex(p2)
	tool.set_uv(t1); tool.add_vertex(p1)
	tool.set_uv(t4); tool.add_vertex(p4)
	tool.set_uv(t3); tool.add_vertex(p3)
