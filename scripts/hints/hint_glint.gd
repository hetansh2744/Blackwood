# hint_glint.gd
# A small twinkle of light on an important item, so it can be spotted in the
# dark from further away. The hint system (hints.gd) adds one to each item
# the current objective needs, on Explore, Easy and Normal difficulty.
#
# It pulses every couple of seconds, shines brighter when your flashlight
# beam is on it, and fades out beyond max_distance.
#
# New concept: "billboard" means the flat picture always turns to face the
# camera, like a sticker on the screen. "fixed_size" keeps it the same size
# on screen however far away it is, so a far glint is still visible.
#
# Tall grass would hide a small item completely, so the glint is drawn ON
# TOP of everything ("no depth test"), and we hide it ourselves with a ray
# when a wall, tree or building is in the way. (Grass has no collision, so
# the ray ignores it: you can spot a glint in the grass, not through walls.)
extends MeshInstance3D

@export var max_distance: float = 30.0   # can't see the glint from further than this
@export var pulse_every: float = 2.2     # seconds between twinkles
@export var base_size: float = 0.06      # size on screen (fixed_size units)

var material := StandardMaterial3D.new()
var time: float = randf() * 2.0          # start at a random point so they don't pulse together
var blocked: bool = false                # is something solid between you and the glint?
var ray_timer: float = 0.0


func _ready() -> void:
	# A soft white dot that fades to nothing at the edge (made in code,
	# so there's no image file to manage).
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 0.97, 0.85, 1))
	gradient.set_color(1, Color(1, 0.95, 0.8, 0))
	gradient.add_point(0.18, Color(1, 0.95, 0.8, 0.45))   # small bright core, soft halo
	var dot := GradientTexture2D.new()
	dot.gradient = gradient
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(0.5, 0.0)
	dot.width = 64
	dot.height = 64

	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED   # ignores the darkness
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD            # adds light, like a sparkle
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.billboard_keep_scale = true   # so our pulsing scale still works
	material.fixed_size = true
	material.albedo_texture = dot
	material.no_depth_test = true    # drawn over grass (see the top of this file)

	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = material
	mesh = quad
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scale = Vector3.ONE * base_size


func _process(delta: float) -> void:
	time += delta
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var distance := camera.global_position.distance_to(global_position)
	# 0 = far away, 1 = close. Fade out over the last 5 metres.
	var near := clampf((max_distance - distance) / 5.0, 0.0, 1.0)
	# Check for walls a few times a second (rays every frame would be wasteful).
	ray_timer -= delta
	if ray_timer <= 0.0:
		ray_timer = 0.2
		blocked = distance < max_distance and is_blocked(camera.global_position)
	if blocked:
		near = 0.0

	# A quick twinkle every pulse_every seconds, and a faint glow in between.
	var phase := fmod(time, pulse_every) / pulse_every
	var twinkle := maxf(0.0, 1.0 - absf(phase - 0.1) * 6.0)   # sharp peak near the start
	var strength := 0.25 + 0.75 * twinkle
	if in_flashlight_beam():
		strength = maxf(strength, 0.8)   # shines when you point your light at it
	material.albedo_color = Color(1, 1, 1, strength * near)
	scale = Vector3.ONE * base_size * (0.8 + 0.6 * twinkle)


# Is the player's flashlight switched on and pointing at us?
func in_flashlight_beam() -> bool:
	var player := get_tree().get_first_node_in_group("player")
	if player == null or not player.flashlight.is_on:
		return false
	var light: SpotLight3D = player.flashlight.light
	var to_us := global_position - light.global_position
	if to_us.length() > light.spot_range:
		return false
	var forward := -light.global_transform.basis.z
	return rad_to_deg(forward.angle_to(to_us)) < light.spot_angle


# Cast a ray from the camera to the glint. Layer 1 = the solid world
# (walls, trees, rocks). Items are Areas, so the ray doesn't hit them.
func is_blocked(from: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, global_position, 1)
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		query.exclude = [player.get_rid()]
	return not get_world_3d().direct_space_state.intersect_ray(query).is_empty()
