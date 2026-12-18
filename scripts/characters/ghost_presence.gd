# ghost_presence.gd
# Small things that make the ghost feel WRONG (Milestone 4, step 7).
# A child of GhostAI.
#   - EYES: two pin-points of white light under her hood. They glow faintly
#     in the dark (so far away you might only see two eyes watching you),
#     and GLINT brightly when your flashlight beam lands on her.
#   - MIST: dark smoke that drifts and curls around her feet and trails
#     behind her as she moves. You see it best in your flashlight.
extends Node3D

## Eye glow in the dark, and when your flashlight hits her.
@export var eye_glow_dark: float = 0.8
@export var eye_glow_lit: float = 6.0

# Where her eyes are, measured from her Head bone (found by testing).
const EYE_OFFSET := Vector3(0.031, 0.08, 0.104)

var ghost: GhostAI
var eye_material: StandardMaterial3D
var glow: float = 0.0


func _ready() -> void:
	ghost = get_parent() as GhostAI
	# Wait one frame so her body (model + skeleton) is ready.
	await get_tree().process_frame
	make_eyes()
	make_mist()


# New concept: a BoneAttachment3D follows one bone of a skeleton, so
# anything inside it (her eyes) moves with her head as she twitches.
func make_eyes() -> void:
	var skeleton := ghost.body.get_node_or_null("Model/Armature/GeneralSkeleton") as Skeleton3D
	if skeleton == null:
		return
	var attach := BoneAttachment3D.new()
	attach.bone_name = "Head"
	skeleton.add_child(attach)

	eye_material = StandardMaterial3D.new()
	eye_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	eye_material.albedo_color = Color(0.9, 0.95, 1.0)
	eye_material.emission_enabled = true
	eye_material.emission = Color(0.85, 0.92, 1.0)
	var eye_mesh := SphereMesh.new()
	eye_mesh.radius = 0.011
	eye_mesh.height = 0.016
	eye_mesh.radial_segments = 8
	eye_mesh.rings = 4
	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		eye.mesh = eye_mesh
		eye.material_override = eye_material
		eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		eye.position = Vector3(EYE_OFFSET.x * side, EYE_OFFSET.y, EYE_OFFSET.z)
		attach.add_child(eye)


# Dark mist: lots of soft dark puffs (particles) rising slowly at her feet.
# CPUParticles3D works in the web build too.
func make_mist() -> void:
	var mist := CPUParticles3D.new()
	mist.amount = 26
	mist.lifetime = 3.0
	mist.local_coords = false            # puffs stay behind when she moves (a trail)
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	mist.emission_sphere_radius = 0.55
	mist.direction = Vector3.UP
	mist.spread = 180.0
	mist.initial_velocity_min = 0.03
	mist.initial_velocity_max = 0.15
	mist.gravity = Vector3(0, 0.06, 0)
	mist.scale_amount_min = 0.6
	mist.scale_amount_max = 1.4
	# Each puff fades in, then fades out.
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.add_point(0.3, Color(1, 1, 1, 1))
	fade.set_color(fade.get_point_count() - 1, Color(1, 1, 1, 0))
	mist.color_ramp = fade

	# A soft round puff picture, made in code: white in the middle, clear at the edge.
	var puff := GradientTexture2D.new()
	puff.fill = GradientTexture2D.FILL_RADIAL
	puff.fill_from = Vector2(0.5, 0.5)
	puff.fill_to = Vector2(1.0, 0.5)
	var soft := Gradient.new()
	soft.set_color(0, Color(1, 1, 1, 1))
	soft.set_color(1, Color(1, 1, 1, 0))
	puff.gradient = soft

	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.05, 0.05, 0.06, 0.55)
	material.albedo_texture = puff
	material.vertex_color_use_as_albedo = true     # lets the fade above work
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.roughness = 1.0
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	quad.material = material
	mist.mesh = quad
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mist.position.y = 0.25
	add_child(mist)


func _process(delta: float) -> void:
	if eye_material == null:
		return
	var target := eye_glow_dark
	if in_flashlight():
		target = eye_glow_lit
	glow = lerpf(glow, target, minf(1.0, 10.0 * delta))
	eye_material.emission_energy_multiplier = glow


# Is the player's flashlight on and pointing at her face?
func in_flashlight() -> bool:
	var player := get_tree().get_first_node_in_group("player")
	if player == null or not player.flashlight.is_on:
		return false
	var light: SpotLight3D = player.flashlight.light
	var face := ghost.global_position + Vector3(0, 1.7, 0)
	var to_face := face - light.global_position
	if to_face.length() > light.spot_range:
		return false
	var beam_direction := -light.global_transform.basis.z   # lights shine along -Z
	return beam_direction.angle_to(to_face) < deg_to_rad(light.spot_angle)
