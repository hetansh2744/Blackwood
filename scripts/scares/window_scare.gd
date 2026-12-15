# window_scare.gd
# As you reach the courtyard, the top turret window flares pale white, as if
# someone up there is holding a lamp and watching you, with whispers. Then
# every lit window in the house goes black at once. A few seconds later the
# red glow comes back, as if nothing happened.
extends ScareZone

@export var watcher_light: OmniLight3D       # light just inside the turret window
@export var dark_seconds: float = 4.0
@export var whisper_sound: AudioStream = preload("res://assets/audio/sfx/scares/whispers.ogg")
@export var sting_sound: AudioStream = preload("res://assets/audio/sfx/scares/sting_piano.ogg")


func scare(_player: Node) -> void:
	watcher_light.visible = true
	play_sound_at(whisper_sound, watcher_light.global_position, 2.0, 80.0)
	await get_tree().create_timer(1.4).timeout
	watcher_light.visible = false
	# Everything in the house goes dark at the same moment.
	play_sound_at(sting_sound, watcher_light.global_position, -2.0, 80.0)
	set_house_lights(false)
	await get_tree().create_timer(dark_seconds).timeout
	set_house_lights(true)


func set_house_lights(on: bool) -> void:
	for node in get_tree().get_nodes_in_group("mansion_lights"):
		node.visible = on
