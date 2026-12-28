# settings_menu.gd
# The Settings screen: sliders for volume and mouse sensitivity, and a
# drop-down for graphics quality. Every change is applied and saved at once.
extends Control

# Sent when the player clicks Back, so the pause menu can show itself again.
signal closed

@onready var master_slider: HSlider = $Panel/VBox/MasterRow/Slider
@onready var music_slider: HSlider = $Panel/VBox/MusicRow/Slider
@onready var sfx_slider: HSlider = $Panel/VBox/SfxRow/Slider
@onready var voice_slider: HSlider = $Panel/VBox/VoiceRow/Slider
@onready var guide_switch: CheckButton = $Panel/VBox/GuideRow/Switch
@onready var sensitivity_slider: HSlider = $Panel/VBox/SensitivityRow/Slider
@onready var brightness_slider: HSlider = $Panel/VBox/BrightnessRow/Slider
@onready var quality_option: OptionButton = $Panel/VBox/QualityRow/Option
@onready var back_button: Button = $Panel/VBox/BackButton


func _ready() -> void:
	quality_option.add_item("Low")
	quality_option.add_item("Medium")
	quality_option.add_item("High")

	master_slider.value_changed.connect(_on_master_changed)
	music_slider.value_changed.connect(_on_music_changed)
	sfx_slider.value_changed.connect(_on_sfx_changed)
	voice_slider.value_changed.connect(_on_voice_changed)
	guide_switch.toggled.connect(_on_guide_toggled)
	sensitivity_slider.value_changed.connect(_on_sensitivity_changed)
	brightness_slider.value_changed.connect(_on_brightness_changed)
	quality_option.item_selected.connect(_on_quality_selected)
	back_button.pressed.connect(_on_back_pressed)


# Called by the pause menu each time Settings opens, so the controls
# show the current saved values.
func open() -> void:
	# set_value_no_signal() moves a slider without triggering value_changed.
	master_slider.set_value_no_signal(Settings.master_volume)
	music_slider.set_value_no_signal(Settings.music_volume)
	sfx_slider.set_value_no_signal(Settings.sfx_volume)
	voice_slider.set_value_no_signal(Settings.voice_volume)
	guide_switch.set_pressed_no_signal(Settings.guide_voice)
	sensitivity_slider.set_value_no_signal(Settings.mouse_sensitivity)
	brightness_slider.set_value_no_signal(Settings.brightness)
	quality_option.select(Settings.quality)
	visible = true
	master_slider.grab_focus()


func close() -> void:
	visible = false
	closed.emit()


func _on_master_changed(value: float) -> void:
	Settings.master_volume = value
	_apply_and_save()


func _on_music_changed(value: float) -> void:
	Settings.music_volume = value
	_apply_and_save()


func _on_sfx_changed(value: float) -> void:
	Settings.sfx_volume = value
	_apply_and_save()


func _on_voice_changed(value: float) -> void:
	Settings.voice_volume = value
	_apply_and_save()


func _on_guide_toggled(is_on: bool) -> void:
	Settings.guide_voice = is_on
	if not is_on:
		get_tree().call_group("guide_voice", "be_quiet")
	_apply_and_save()


func _on_sensitivity_changed(value: float) -> void:
	Settings.mouse_sensitivity = value
	_apply_and_save()


func _on_brightness_changed(value: float) -> void:
	Settings.brightness = value
	_apply_and_save()


func _on_quality_selected(index: int) -> void:
	Settings.quality = index
	_apply_and_save()


func _on_back_pressed() -> void:
	close()


func _apply_and_save() -> void:
	Settings.apply_settings()
	Settings.save_settings()
