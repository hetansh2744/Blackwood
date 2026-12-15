# world_quality.gd
# Put this on a level's WorldEnvironment node. It switches the expensive
# lighting effects on or off to match Settings > Graphics quality:
#   Low    - fog and glow only
#   Medium - + SSAO (soft contact shadows in corners) + volumetric fog
#   High   - + SSIL (light bouncing off nearby surfaces) + SDFGI (global
#            illumination: light bouncing around the whole scene)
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
	environment.tonemap_exposure = base_exposure * Settings.brightness
