# world_quality.gd
# Put this on a level's WorldEnvironment node. It switches the expensive
# lighting effects on or off to match Settings > Graphics quality:
#   Low    - fog and glow only
#   Medium - + SSAO (soft contact shadows in corners) + volumetric fog
#   High   - + SSIL (light bouncing off nearby surfaces) + SDFGI (global
#            illumination: light bouncing around the whole scene)
#            + moonlight shadows (the moon is so dim they're subtle, but
#            they cost a lot: every tree is drawn again into the shadow map)
# The web build uses the simpler Compatibility renderer, which can't do these,
# so they stay off there.
extends WorldEnvironment

# The level's normal exposure; the Brightness setting multiplies it.
var base_exposure: float = 1.0


func _ready() -> void:
	base_exposure = environment.tonemap_exposure
	Settings.settings_changed.connect(apply)
	apply()


func apply() -> void:
	var q: int = Settings.quality
	var desktop := not OS.has_feature("web")
	environment.ssao_enabled = desktop and q >= 1
	environment.volumetric_fog_enabled = desktop and q >= 1
	environment.ssil_enabled = desktop and q >= 2
	environment.sdfgi_enabled = desktop and q >= 2
	environment.glow_enabled = true
	# On Medium the shadows in corners and the fog are worked out more coarsely.
	# You hardly see it in a house this dark, and a laptop gets more fps.
	if desktop:
		var ssao := RenderingServer.ENV_SSAO_QUALITY_MEDIUM if q >= 2 else RenderingServer.ENV_SSAO_QUALITY_VERY_LOW
		RenderingServer.environment_set_ssao_quality(ssao, true, 0.5, 2 if q >= 2 else 1, 50.0, 300.0)
		var fog_cells := 64 if q >= 2 else 40
		RenderingServer.environment_set_volumetric_fog_volume_size(fog_cells, fog_cells)
	environment.tonemap_exposure = base_exposure * Settings.brightness
	# Moon (any DirectionalLight3D in the level): shadows only on High,
	# and then only 2 shadow "cascades" up to 40 m away instead of 4.
	for node in get_parent().find_children("*", "DirectionalLight3D", true, false):
		var moon := node as DirectionalLight3D
		moon.shadow_enabled = desktop and q >= 2
		moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		moon.directional_shadow_max_distance = 40.0
