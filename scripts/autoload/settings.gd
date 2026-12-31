# settings.gd
# AUTOLOAD that stores the player's options. Any script can read them,
# for example: Settings.mouse_sensitivity
#
# Options are saved to "user://settings.cfg".
# New concept: "user://" is a folder Godot gives every game for its own files
# (on Windows it's in AppData, in a browser it's the browser's storage),
# so saving works the same on every platform.
extends Node

# Sent when settings change, so other scripts (like the player) can update.
signal settings_changed

const SAVE_PATH := "user://settings.cfg"

# Volumes from 0.0 (silent) to 1.0 (full).
var master_volume: float = 1.0
var music_volume: float = 0.8
var sfx_volume: float = 1.0
var voice_volume: float = 1.0

# The guide who talks to you (guide_voice.gd): on or off.
var guide_voice: bool = true

# How fast the camera turns when you move the mouse.
var mouse_sensitivity: float = 0.002

# Graphics quality: 0 = Low, 1 = Medium, 2 = High.
var quality: int = 1

# Brightness (gamma), 0.5 = darker ... 1.5 = brighter. Screens differ a lot,
# so players can adjust it. Levels read it in world_quality.gd.
var brightness: float = 1.0


func _ready() -> void:
	load_settings()
	apply_settings()
	print("Settings ready. Mouse sensitivity: ", mouse_sensitivity)


# Push the current values into the engine (audio volumes, graphics).
func apply_settings() -> void:
	_set_bus_volume("Master", master_volume)
	_set_bus_volume("Music", music_volume)
	_set_bus_volume("SFX", sfx_volume)
	_set_bus_volume("Voice", voice_volume)
	_apply_quality()
	settings_changed.emit()


# Audio buses are like channels on a mixing desk (see the Audio tab at the
# bottom of the editor). Volume is set in decibels, so we convert 0–1 to dB.
func _set_bus_volume(bus_name: String, value: float) -> void:
	var bus := AudioServer.get_bus_index(bus_name)
	if bus == -1:
		return  # bus doesn't exist (shouldn't happen)
	AudioServer.set_bus_volume_db(bus, linear_to_db(value))
	AudioServer.set_bus_mute(bus, value <= 0.0)


# For now quality changes the 3D render resolution, anti-aliasing and
# shadows. Fog, SSAO, SSIL and SDFGI are switched per level by
# scripts/environment/world_quality.gd (it listens for settings_changed).
# Easy way to see it: on Low the crate's shadow disappears and edges get blurry.
func _apply_quality() -> void:
	var viewport := get_viewport()
	match quality:
		0:  # Low: render 3D at 60% size, no anti-aliasing, no lamp shadows
			viewport.scaling_3d_scale = 0.6
			viewport.msaa_3d = Viewport.MSAA_DISABLED
			viewport.positional_shadow_atlas_size = 0  # 0 = shadows off
		1:  # Medium: 77% size, smaller (softer, cheaper) shadows
			viewport.scaling_3d_scale = 0.77
			viewport.msaa_3d = Viewport.MSAA_DISABLED
			viewport.positional_shadow_atlas_size = 2048
		2:  # High: full resolution, 2x anti-aliasing (smoother edges), sharp shadows
			viewport.scaling_3d_scale = 1.0
			viewport.msaa_3d = Viewport.MSAA_2X
			viewport.positional_shadow_atlas_size = 4096
	# Two small savings below High that you can hardly see: the glow around
	# lamps is blown up in a simpler way, and shadow edges take fewer samples.
	# (31 Dec: 40 FPS on Medium in the cistern on Hetansh's laptop.)
	RenderingServer.environment_glow_set_use_bicubic_upscale(quality >= 2)
	RenderingServer.positional_soft_shadow_filter_set_quality(
		RenderingServer.SHADOW_QUALITY_SOFT_LOW if quality >= 2 else RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW)
	print("Graphics quality set to ", ["Low", "Medium", "High"][quality])


# ConfigFile reads/writes simple "key = value" text files with [sections].
func save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "master_volume", master_volume)
	config.set_value("audio", "music_volume", music_volume)
	config.set_value("audio", "sfx_volume", sfx_volume)
	config.set_value("audio", "voice_volume", voice_volume)
	config.set_value("audio", "guide_voice", guide_voice)
	config.set_value("controls", "mouse_sensitivity", mouse_sensitivity)
	config.set_value("graphics", "quality", quality)
	config.set_value("graphics", "brightness", brightness)
	config.save(SAVE_PATH)


func load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return  # no file yet (first launch): keep the defaults above
	# The last value in get_value() is the default if the key is missing.
	master_volume = config.get_value("audio", "master_volume", master_volume)
	music_volume = config.get_value("audio", "music_volume", music_volume)
	sfx_volume = config.get_value("audio", "sfx_volume", sfx_volume)
	voice_volume = config.get_value("audio", "voice_volume", voice_volume)
	guide_voice = config.get_value("audio", "guide_voice", guide_voice)
	mouse_sensitivity = config.get_value("controls", "mouse_sensitivity", mouse_sensitivity)
	quality = config.get_value("graphics", "quality", quality)
	brightness = config.get_value("graphics", "brightness", brightness)
