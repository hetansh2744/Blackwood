# power_lights.gd
# Lights that only work once the power is back on (after the Fuse Box).
# Every child light/lamp of this node is hidden until "power_restored"
# happens, then they flicker on.
extends Node3D

@export var power_event: String = "power_restored"


func _ready() -> void:
	visible = GameState.event_count(power_event) > 0
	GameState.event_reported.connect(_on_event_reported)


func _on_event_reported(event: String) -> void:
	if event == power_event and not visible:
		flicker_on()


# A few quick on/off blinks, like old wiring waking up.
func flicker_on() -> void:
	var tween := create_tween()
	for i in 4:
		tween.tween_callback(func(): visible = true)
		tween.tween_interval(randf_range(0.05, 0.15))
		tween.tween_callback(func(): visible = false)
		tween.tween_interval(randf_range(0.08, 0.3))
	tween.tween_callback(func(): visible = true)
