# grass_scatter.gd
# Scatters clumps of dead, dry grass over a rectangle of ground, skipping
# the places listed in "keep_clear" (the driveway, the courtyard...).
# Each clump is three crossed flat cards with a see-through grass picture,
# all drawn as one MultiMesh, so thousands of clumps stay cheap.
extends MultiMeshInstance3D

@export var area_size: Vector2 = Vector2(80, 110)   # metres, centred on this node
@export var count: int = 6000
@export var clump_height: float = 0.55
@export var scatter_seed: int = 7
# Areas with no grass: each Rect2 is (x, z, width, depth) in this node's space.
@export var keep_clear: Array[Rect2] = []
# Points along the driveway; grass stays this far from the line between them.
@export var path_points: PackedVector2Array = PackedVector2Array()
@export var path_clearance: float = 2.6
@export var grass_texture: Texture2D = preload("res://assets/textures/generated/dry_grass_tuft.png")
# Grass grows in patches: where this noise is low there is little or none.
@export var patchiness: float = 0.6        # 0 = even everywhere, 1 = very patchy


func _ready() -> void:
	# Thousands of grass cards in the shadow maps cost a lot and the
	# shadows are invisible at night anyway, so grass casts none.
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rng := RandomNumberGenerator.new()
	rng.seed = scatter_seed

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = grass_texture
	mat.albedo_color = Color(0.6, 0.57, 0.5)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.5
	# Smooth blade edges on desktop (ignored by the web renderer).
	mat.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 1.0
	mat.vertex_color_use_as_albedo = true   # each clump gets its own shade (below)
	# Light coming through thin blades from behind makes them glow a little.
	mat.backlight_enabled = true
	mat.backlight = Color(0.25, 0.22, 0.15)

	var noise := FastNoiseLite.new()
	noise.seed = scatter_seed
	noise.frequency = 0.06

	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = make_clump_mesh()
	material_override = mat

	var spots: Array[Transform3D] = []
	var colors: Array[Color] = []
	var tries := 0
	while spots.size() < count and tries < count * 6:
		tries += 1
		var p := Vector2(rng.randf_range(-area_size.x / 2, area_size.x / 2), rng.randf_range(-area_size.y / 2, area_size.y / 2))
		if not is_clear(p):
			continue
		# Patchy: keep this spot only if the noise here is high enough.
		var density := (noise.get_noise_2d(p.x, p.y) + 1.0) / 2.0
		if rng.randf() > lerpf(1.0, smoothstep(0.3, 0.7, density), patchiness):
			continue
		var s := rng.randf_range(0.5, 1.4) * lerpf(0.7, 1.2, density)
		var basis := Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3(s, s * rng.randf_range(0.7, 1.3), s))
		spots.append(Transform3D(basis, Vector3(p.x, 0, p.y)))
		# Straw, grey-brown or faintly green: a little different each clump.
		var shade := rng.randf_range(0.7, 1.15)
		colors.append(Color(shade, shade * rng.randf_range(0.95, 1.05), shade * rng.randf_range(0.85, 1.0)))
	multimesh.instance_count = spots.size()
	for i in spots.size():
		multimesh.set_instance_transform(i, spots[i])
		multimesh.set_instance_color(i, colors[i])


func is_clear(p: Vector2) -> bool:
	for r in keep_clear:
		if r.has_point(p):
			return false
	for i in range(path_points.size() - 1):
		if distance_to_segment(p, path_points[i], path_points[i + 1]) < path_clearance:
			return false
	return true


func distance_to_segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ab * t)


# Three crossed vertical quads (a star seen from above) with the grass picture.
func make_clump_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := clump_height * 0.6
	for angle in [0.0, PI / 3, PI * 2 / 3]:
		var d := Vector3(cos(angle), 0, sin(angle)) * w
		var h := Vector3(0, clump_height, 0)
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(0, 1)); st.add_vertex(-d)
		st.set_uv(Vector2(1, 1)); st.add_vertex(d)
		st.set_uv(Vector2(1, 0)); st.add_vertex(d + h)
		st.set_uv(Vector2(0, 1)); st.add_vertex(-d)
		st.set_uv(Vector2(1, 0)); st.add_vertex(d + h)
		st.set_uv(Vector2(0, 0)); st.add_vertex(-d + h)
	return st.commit()
