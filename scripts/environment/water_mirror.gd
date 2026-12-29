# water_mirror.gd
# Makes a big water surface mirror the room above it.
#
# New concept: a SubViewport is a second screen that nobody sees, with its own
# camera. We hold that camera upside down below the water, exactly where your
# mirror image would be. What it sees is what the water should show, and
# dark_water.gdshader draws it on the surface.
#
# That means the room is drawn twice, so we keep it cheap: a small picture, no
# shadows, no fog, and only while this room is on screen.
#
# Things that lie UNDER the water are on visual layer 10, which the mirror
# camera doesn't see. Otherwise the bottom would be in its way.
extends Node

const UNDER_WATER := 1 << 9               # visual layer 10

@export var water: MeshInstance3D
@export var room: Node3D

var screen := SubViewport.new()
var eye := Camera3D.new()


func _ready() -> void:
	add_to_group("water_mirror")
	# No shadows in the mirror. (The web version's simpler renderer leaves out
	# every lamp with a shadow if there is no room for them, so it gets a little.)
	var web := RenderingServer.get_current_rendering_method() == "gl_compatibility"
	screen.positional_shadow_atlas_size = 512 if web else 0
	screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(screen)
	eye.cull_mask = 0xFFFFF & ~UNDER_WATER
	# Our own simple surroundings: black, without fog or glow.
	var plain := Environment.new()
	plain.background_mode = Environment.BG_COLOR
	plain.background_color = Color.BLACK
	plain.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	plain.ambient_light_color = Color(0.3, 0.3, 0.36)
	plain.ambient_light_energy = 0.03
	eye.environment = plain
	screen.add_child(eye)
	# Every water surface needs its own copy of the material for its own picture.
	var material: ShaderMaterial = water.material_override.duplicate()
	material.set_shader_parameter("picture", screen.get_texture())
	material.set_shader_parameter("has_picture", true)
	water.material_override = material


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not room.is_visible_in_tree():
		screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	# A sharper picture on High. Same shape as the window, or it won't fit.
	var window := get_viewport().get_visible_rect().size
	var tall: int = [180, 240, 360][clampi(Settings.quality, 0, 2)]
	var size := Vector2i(roundi(tall * window.x / window.y), tall)
	if screen.size != size:
		screen.size = size
	# Mirror your camera in the water: same x and z, as far below as you're above.
	var from := camera.global_transform
	var flip := Vector3(1, -1, 1)
	var place := from.origin
	place.y = 2.0 * water.global_position.y - place.y
	eye.global_transform = Transform3D(from.basis.x * flip, -from.basis.y * flip, from.basis.z * flip, place)
	eye.fov = camera.fov
	eye.far = 40.0


## For the speed test. set_process(true) switches it on again.
func switch_off() -> void:
	set_process(false)
	screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
