# crow_scare.gd
# A flock of crows bursts out of a dead tree, cawing, right above you.
# Put a Marker3D called "Perch" in the tree's crown as a child of this zone.
extends ScareZone

@export var crow_count: int = 6
@export var caw_sound: AudioStream = preload("res://assets/audio/sfx/scares/crow_caws.ogg")
@export var wings_sound: AudioStream = preload("res://assets/audio/sfx/scares/wings_flap.ogg")

@onready var perch: Marker3D = $Perch


func scare(player: Node) -> void:
	play_sound_at(wings_sound, perch.global_position, 4.0)
	play_sound_at(caw_sound, perch.global_position, 3.0)
	if player.has_method("shake"):
		player.shake(0.015, 0.3)
	var bird_mesh := make_bird_mesh()
	var black := StandardMaterial3D.new()
	black.albedo_color = Color(0.02, 0.02, 0.02)
	black.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in crow_count:
		var bird := MeshInstance3D.new()
		bird.mesh = bird_mesh
		bird.material_override = black
		get_parent().add_child(bird)   # add next to the scare zones
		bird.global_position = perch.global_position + Vector3(randf_range(-1, 1), randf_range(-0.5, 0.5), randf_range(-1, 1))
		# Fly up and away in a random direction, flapping, then disappear.
		var away := Vector3(randf_range(-1, 1), randf_range(0.5, 1.0), randf_range(-1, 1)).normalized() * randf_range(30, 45)
		bird.look_at(bird.global_position + away)
		var fly := bird.create_tween()
		fly.tween_property(bird, "global_position", bird.global_position + away, randf_range(2.5, 3.5)).set_ease(Tween.EASE_IN)
		fly.tween_callback(bird.queue_free)
		var flap := bird.create_tween().set_loops(12)
		flap.tween_property(bird, "scale:y", -1.0, 0.09)
		flap.tween_property(bird, "scale:y", 1.0, 0.09)


# A very simple crow: a thin body and two wings, all black. At night and at
# this speed the shape is all you see.
func make_bird_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var body := [Vector3(0, 0, -0.25), Vector3(0.05, 0, 0.2), Vector3(-0.05, 0, 0.2)]
	var wing_l := [Vector3(0, 0, -0.05), Vector3(-0.45, 0.12, 0.05), Vector3(0, 0, 0.12)]
	var wing_r := [Vector3(0, 0, -0.05), Vector3(0.45, 0.12, 0.05), Vector3(0, 0, 0.12)]
	for tri in [body, wing_l, wing_r]:
		for v in tri:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	return st.commit()
