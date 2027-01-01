# rain_fall.gd
# Rain you can see, for places under the open sky. The drops start in a flat
# box high above the roof and fall straight down. The box must not stick out
# over the rooms, or it would rain indoors.
# Particles = many tiny copies of one shape that the graphics card moves by itself.
extends GPUParticles3D

@export var drops: int = 1100
@export var box := Vector3(5.6, 0.3, 7.6)   # half the size of the rainy area


func _ready() -> void:
	amount = drops
	lifetime = 0.62                         # long enough to reach the floor
	preprocess = 1.0                        # already raining when you open the door
	visibility_aabb = AABB(Vector3(-10, -12, -10), Vector3(20, 16, 20))
	var how := ParticleProcessMaterial.new()
	how.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	how.emission_box_extents = box
	how.direction = Vector3(0.0, -1, 0.0)
	how.spread = 1.0
	how.initial_velocity_min = 10.0
	how.initial_velocity_max = 13.0
	how.gravity = Vector3.ZERO
	process_material = how
	var drop := QuadMesh.new()
	drop.size = Vector2(0.008, 0.42)
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y   # always turned to you
	look.albedo_color = Color(0.55, 0.62, 0.75, 0.13)
	# Drops right in front of your eyes would look like thick bars: fade them out.
	look.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	look.distance_fade_min_distance = 0.6
	look.distance_fade_max_distance = 2.5
	drop.material = look
	draw_pass_1 = drop
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

