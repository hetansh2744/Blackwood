# roof_storm.gd
# What makes the attic roof feel like the middle of a storm:
#   1. mist that drifts over the grounds far below,
#   2. thicker, bluer fog in the distance, like the night of Chapter 1,
#   3. lightning you can really see: a bolt that comes down out of the clouds.
#
# All of it only happens while you're out on the roof. Indoors, storm.gd still
# does what it always did: a flash in the windows, then thunder.
#
# A "shader" is a small program for the graphics card that decides the colour
# of every pixel. The mist is a few big flat sheets with such a shader on them
# (assets/shaders/ground_mist.gdshader), so it also works in a web browser.
extends Node3D

@export var storm: Node
@export var world: WorldEnvironment
@export var flash_light: OmniLight3D             # lights up the roof and the yard
@export var mist: Node3D                         # the parent of the flat sheets
## The roof, seen from above: x, z, width, depth in metres.
@export var roof := Rect2(-19.5, -35.5, 12.5, 16.4)

@export_group("Fog outside")
@export var fog_color := Color(0.032, 0.037, 0.046)
@export var fog_density: float = 0.017

@export_group("Lightning outside")
@export var min_gap: float = 8.0                 # seconds between two flashes
@export var max_gap: float = 20.0
@export var clouds: float = 190.0                # how high a bolt starts, in metres
@export var ground: float = -9.0                 # where it ends

var outside: bool = false
var mix: float = 0.0                             # 0 = indoors, 1 = on the roof
var indoor_color: Color
var indoor_density: float
var indoor_sky: float
var indoor_gaps: Vector2
var bolt := MeshInstance3D.new()
var bolt_look := StandardMaterial3D.new()
var sheets: Array[ShaderMaterial] = []


func _ready() -> void:
	# A copy, so that what we change here never touches another level.
	world.environment = world.environment.duplicate()
	indoor_color = world.environment.fog_light_color
	indoor_density = world.environment.fog_density
	indoor_sky = world.environment.background_energy_multiplier
	indoor_gaps = Vector2(storm.min_gap, storm.max_gap)
	for sheet: MeshInstance3D in mist.get_children():
		sheets.append(sheet.material_override)
	# The bolt glows by itself, and fog can't hide it.
	bolt_look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bolt_look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bolt_look.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bolt_look.cull_mode = BaseMaterial3D.CULL_DISABLED
	bolt_look.vertex_color_use_as_albedo = true
	bolt_look.disable_fog = true
	bolt.material_override = bolt_look
	bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bolt.top_level = true                        # stay put, wherever this node is
	bolt.visible = false
	add_child(bolt)
	storm.struck.connect(_on_struck)


func _process(delta: float) -> void:
	var player: Node3D = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var now_outside := roof.has_point(Vector2(player.global_position.x, player.global_position.z))
	if now_outside != outside:
		outside = now_outside
		storm.min_gap = min_gap if outside else indoor_gaps.x
		storm.max_gap = max_gap if outside else indoor_gaps.y
	mix = move_toward(mix, 1.0 if outside else 0.0, delta * 1.2)
	# During a flash the fog and the mist light up too.
	var flash := clampf(flash_light.light_energy / storm.flash_energy, 0.0, 1.0) if flash_light.visible else 0.0
	var env := world.environment
	env.fog_light_color = indoor_color.lerp(fog_color, mix) + Color(0.10, 0.12, 0.17) * flash * mix
	env.fog_density = lerpf(indoor_density, fog_density, mix)
	env.background_energy_multiplier = indoor_sky * (1.0 + 5.0 * flash * mix)
	for sheet in sheets:
		sheet.set_shader_parameter("flash", flash)


# ---------------------------------------------------------------- the bolt

func _on_struck(closeness: float) -> void:
	if not outside:
		return
	var camera := get_viewport().get_camera_3d()
	# Somewhere in front of you, so you don't miss it, but never in the same spot.
	var ahead := -camera.global_transform.basis.z
	var angle := atan2(ahead.x, ahead.z) + randf_range(-0.6, 0.6)
	var away := lerpf(260.0, 110.0, closeness)
	var foot := camera.global_position + Vector3(sin(angle), 0, cos(angle)) * away
	foot.y = ground
	draw_bolt(foot, camera.global_position)
	# Bright, dark, bright again, then gone.
	bolt.visible = true
	var tween := create_tween()
	tween.tween_method(set_bolt, 1.0, 0.15, 0.12)
	tween.tween_method(set_bolt, 0.9, 0.0, 0.4)
	tween.tween_callback(bolt.hide)


func set_bolt(amount: float) -> void:
	bolt_look.albedo_color = Color(amount, amount, amount, 1.0)


func draw_bolt(foot: Vector3, eye: Vector3) -> void:
	var top := foot + Vector3(randf_range(-25, 25), clouds - foot.y, randf_range(-25, 25))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var path := jagged(top, foot, 44, 5.0)
	add_ribbon(tool, path, eye, 1.0)
	# A few branches that leave the main line and die in the air.
	for i in randi_range(4, 7):
		var start := randi_range(14, path.size() - 8)
		var from := path[start]
		var length := randf_range(12.0, 34.0)
		var to := from + Vector3(randf_range(-1, 1), randf_range(-1.1, -0.4), randf_range(-1, 1)).normalized() * length
		add_ribbon(tool, jagged(from, to, 9, 2.2), eye, 0.45)
	bolt.mesh = tool.commit()
	bolt.global_transform = Transform3D.IDENTITY


# A line from a to b that jumps left and right on the way.
func jagged(a: Vector3, b: Vector3, steps: int, jump: float) -> PackedVector3Array:
	var points := PackedVector3Array()
	for i in steps + 1:
		var point := a.lerp(b, float(i) / steps)
		if i > 0 and i < steps:
			point += Vector3(randf_range(-jump, jump), randf_range(-1, 1), randf_range(-jump, jump))
		points.append(point)
	return points


# Turn the line into a flat ribbon that faces you: a thin white core, and a
# wide faint glow around it. It gets thinner towards its end.
func add_ribbon(tool: SurfaceTool, path: PackedVector3Array, eye: Vector3, strength: float) -> void:
	for layer: Array in [[3.2, Color(0.10, 0.14, 0.30)], [0.55, Color(0.9, 0.95, 1.0)]]:
		for i in path.size() - 1:
			var a := path[i]
			var b := path[i + 1]
			var side := (b - a).cross(a - eye).normalized()
			var wide_a: float = layer[0] * strength * lerpf(1.0, 0.6, float(i) / path.size())
			var wide_b: float = layer[0] * strength * lerpf(1.0, 0.6, float(i + 1) / path.size())
			# The main bolt comes out of the clouds, so its top fades in.
			var visible_part := clampf(float(i) / 10.0, 0.0, 1.0) if strength >= 1.0 else 1.0
			var middle: Color = layer[1] * visible_part
			var edge := Color(0, 0, 0) if layer[0] > 1.0 else middle
			# Two strips, from the left edge to the middle to the right edge.
			for s: float in [-1.0, 1.0]:
				var corners := [[a, middle], [a + side * wide_a * s, edge], [b + side * wide_b * s, edge], [a, middle], [b + side * wide_b * s, edge], [b, middle]]
				for corner: Array in corners:
					tool.set_color(corner[1])
					tool.add_vertex(corner[0])
