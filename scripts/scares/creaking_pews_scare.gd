# creaking_pews_scare.gd
# The benches creak one after the other, from the back of the chapel to the
# front, as if people are sitting down. The last one is right next to you.
# The creaks come from this node's Marker3D children, in order.
extends ScareZone

const CREAKS: Array[AudioStream] = [
	preload("res://assets/audio/ambience/house/house_creak_1.ogg"),
	preload("res://assets/audio/sfx/scares/creak.ogg"),
	preload("res://assets/audio/ambience/house/house_creak_3.ogg")]

@export var gap: float = 1.15


func scare(player: Node) -> void:
	await get_tree().create_timer(0.8, false).timeout
	var places := get_children().filter(func(child): return child is Marker3D)
	for i in places.size():
		if not is_inside_tree() or player.is_caught:
			return
		play_sound_at(CREAKS[i % 3], places[i].global_position, 1.0, 30.0)
		# Quicker and quicker, until everybody sits.
		await get_tree().create_timer(gap * lerpf(1.0, 0.45, i / float(places.size())), false).timeout
