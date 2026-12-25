# place_name.gd
# The name of the room or area you're in, in the top-right corner. It lights
# up when you walk somewhere new, then dims so it doesn't spoil the darkness.
#
# The level itself knows the names: any node in the group "place_names" with a
# place_name_at() function works (house_rooms.gd inside, area_names.gd outside).
extends Label

@export var dim_alpha: float = 0.55      # how visible it stays (0 = gone, 1 = full)

var timer: float = 0.0
var tween: Tween


func _process(delta: float) -> void:
	timer -= delta
	if timer > 0.0:
		return
	timer = 0.25          # four times a second is plenty
	var player := get_tree().get_first_node_in_group("player") as Node3D
	var places := get_tree().get_first_node_in_group("place_names")
	if player == null or places == null:
		text = ""
		return
	# (A little above the feet, so we're never exactly on the floor's edge.)
	var place: String = places.place_name_at(player.global_position + Vector3(0, 0.5, 0))
	# In a doorway there may be no name for a moment: keep showing the last one.
	if place != "" and place != text:
		show_place(place)


func show_place(place: String) -> void:
	text = place
	if tween:
		tween.kill()
	modulate.a = 0.0
	tween = create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.4)
	tween.tween_interval(2.5)
	tween.tween_property(self, "modulate:a", dim_alpha, 1.5)
