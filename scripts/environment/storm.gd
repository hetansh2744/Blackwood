# storm.gd
# The storm outside the house: rain on the windows all the time, and now and
# then lightning. For a blink, every window glows and the rooms behind them
# light up; the thunder follows a moment later, like the real thing.
#
# The lights are OmniLight3D nodes just inside the windows, in the group
# "lightning_lights". They are off except during a flash.
extends Node

## Sent at the start of every flash. closeness: 1 = right above the house.
signal struck(closeness: float)

const RAIN := preload("res://assets/audio/ambience/house/rain_window_loop.ogg")
const THUNDER: Array[AudioStream] = [
	preload("res://assets/audio/ambience/house/thunder_1.ogg"),
	preload("res://assets/audio/ambience/house/thunder_2.ogg"),
	preload("res://assets/audio/ambience/house/thunder_3.ogg"),
]

@export var rain_volume_db: float = -20.0
@export var min_gap: float = 30.0         # seconds between lightning flashes
@export var max_gap: float = 80.0
@export var flash_energy: float = 2.5
## The material on every window pane: it glows during a flash.
@export var window_material: StandardMaterial3D

var normal_glow: float = 0.0
var rain := AudioStreamPlayer.new()
var thunder := AudioStreamPlayer.new()


func _ready() -> void:
	normal_glow = window_material.emission_energy_multiplier
	set_flash(0.0)
	rain.stream = RAIN
	rain.volume_db = rain_volume_db
	rain.bus = "World"
	add_child(rain)
	rain.finished.connect(rain.play)   # loop forever
	rain.play()
	thunder.bus = "World"
	add_child(thunder)
	storm_loop()


# The material is shared, so put it back when the level closes.
func _exit_tree() -> void:
	window_material.emission_energy_multiplier = normal_glow


func storm_loop() -> void:
	while is_inside_tree():
		await get_tree().create_timer(randf_range(min_gap, max_gap), false).timeout
		await strike()


# One lightning strike: two quick flashes, a pause, then the thunder.
func strike() -> void:
	var closeness := randf()               # 1 = right above the house
	struck.emit(closeness)
	var tween := create_tween()
	tween.tween_method(set_flash, 1.0, 0.1, 0.12)
	tween.tween_method(set_flash, 0.8, 0.0, 0.35)
	await get_tree().create_timer(lerpf(3.0, 0.6, closeness), false).timeout
	thunder.stream = THUNDER.pick_random()
	thunder.volume_db = lerpf(-20.0, -9.0, closeness)
	thunder.pitch_scale = randf_range(0.9, 1.05)
	thunder.play()


# amount: 0 = dark night, 1 = full flash.
func set_flash(amount: float) -> void:
	window_material.emission_energy_multiplier = normal_glow + amount * 2.0
	for light in get_tree().get_nodes_in_group("lightning_lights"):
		light.visible = amount > 0.0
		light.light_energy = flash_energy * amount
