# reflection_scare.gd
# In the black water you see her, standing on the surface beside the path.
# Look up, and there is nobody there.
#
# New concept: VISUAL LAYERS. Every object is on one or more of 20 layers, and
# every camera chooses which layers it sees. The figure is on layer 11. Only the
# upside-down camera of water_mirror.gd looks at that layer; yours doesn't.
#
# No collision, no danger: she is gone when you come close.
extends ScareZone

const ONLY_IN_THE_MIRROR := 1 << 10       # visual layer 11
const FIGURE := preload("res://scenes/characters/ghost.tscn")
const WHISPER := preload("res://assets/audio/sfx/whispers/whisper_5.ogg")
const DRIP := preload("res://assets/audio/ambience/cellar/drip_2.ogg")

## Where she stands, and how close you may come before she is gone.
@export var place: Vector3 = Vector3(15.5, -0.55, -72.4)
@export var gone_at: float = 4.9
@export var longest: float = 40.0         # seconds; then she's gone anyway

var figure: Node3D


func scare(player: Node) -> void:
	player.camera.cull_mask &= ~ONLY_IN_THE_MIRROR
	figure = FIGURE.instantiate()
	add_child(figure)
	figure.global_position = place
	for mesh: VisualInstance3D in figure.find_children("*", "VisualInstance3D", true, false):
		mesh.layers = ONLY_IN_THE_MIRROR
	# A little cold light that falls on her and on nothing else.
	var glow := OmniLight3D.new()
	glow.light_cull_mask = ONLY_IN_THE_MIRROR
	glow.layers = ONLY_IN_THE_MIRROR
	glow.light_color = Color(0.78, 0.83, 0.86)
	glow.light_energy = 9.0
	glow.omni_range = 4.0
	glow.light_volumetric_fog_energy = 0.0      # or the mist would give her away
	figure.add_child(glow)
	glow.position = Vector3(0.3, 1.5, 1.6)      # in front of her (she faces +z)
	var time := 0.0
	while is_inside_tree() and time < longest:
		var way: Vector3 = player.global_position - place
		if Vector2(way.x, way.z).length() < gone_at:
			break
		figure.rotation.y = atan2(way.x, way.z)        # she watches you
		await get_tree().process_frame
		time += get_process_delta_time()
	if not is_inside_tree():
		return
	figure.queue_free()
	if time < longest:
		play_sound_at(DRIP, place, 2.0, 25.0)
		play_sound_at(WHISPER, player.global_position + player.global_basis.z * 0.8 + Vector3.UP * 1.5, -9.0, 8.0)
