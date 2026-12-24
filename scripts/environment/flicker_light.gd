# flicker_light.gd
# An old electric light: it trembles a little all the time, and now and then
# it dies for a few seconds before coming back. Put it on any light.
extends Light3D

@export var tremble: float = 0.25        # how uneven the light is (0 = perfectly steady)
@export var min_gap: float = 20.0        # seconds between blackouts...
@export var max_gap: float = 70.0
@export var blackout_time: float = 2.5   # ...and roughly how long each one lasts
## The glowing bulb mesh, switched off together with the light (can be empty).
@export var bulb: Node3D

var normal_energy: float
var time: float = randf() * 100.0        # each light starts somewhere else, so they differ
var gap_left: float
var dark_left: float = 0.0


func _ready() -> void:
	normal_energy = light_energy
	gap_left = randf_range(min_gap, max_gap)


func _process(delta: float) -> void:
	time += delta
	if dark_left > 0.0:
		dark_left -= delta
		# In the last half second it sputters back to life.
		var on: bool = dark_left <= 0.0 or (dark_left < 0.5 and fmod(dark_left, 0.16) < 0.06)
		light_energy = normal_energy * 0.6 if on else 0.0
	else:
		# Three waves of different speeds added together look random.
		var wave := sin(time * 9.0) * sin(time * 5.3) + 0.5 * sin(time * 23.0)
		light_energy = normal_energy * (1.0 - tremble * 0.4 * (1.0 + wave * 0.6))
		gap_left -= delta
		if gap_left <= 0.0:
			gap_left = randf_range(min_gap, max_gap)
			dark_left = blackout_time * randf_range(0.6, 1.4)
	if bulb != null:
		bulb.visible = light_energy > 0.0
