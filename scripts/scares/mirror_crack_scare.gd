# mirror_crack_scare.gd
# You read the letter on her dressing table, look up, and the mirror cracks
# from side to side. Put this node in the middle of the glass, facing the room.
extends ScareZone

const CRACK := preload("res://assets/audio/sfx/scares/mirror_crack.ogg")
const WHISPER := preload("res://assets/audio/sfx/whispers/whisper_3.ogg")

@export var after_note: String = "ch3_bouquet"
## Half the width and height of the glass (metres). It's an oval.
@export var glass: Vector2 = Vector2(0.34, 0.54)
@export var trigger_distance: float = 2.2

var ready_to_crack := false
var cracks: MeshInstance3D


func _ready() -> void:
	cracks = MeshInstance3D.new()
	cracks.mesh = build_cracks()
	cracks.visible = false
	add_child(cracks)
	if GameState.is_done(save_id()):
		cracks.visible = true
	else:
		GameState.event_reported.connect(_on_event)


func _on_event(event: String) -> void:
	if event == "read:" + after_note:
		ready_to_crack = true


# The game is paused while you read, so this goes on when you put it down.
func _process(_delta: float) -> void:
	if not ready_to_crack:
		return
	var player := get_tree().get_first_node_in_group("player") as Node3D
	var to_mirror: Vector3 = global_position - player.camera.global_position
	var looking: Vector3 = -player.camera.global_transform.basis.z
	if to_mirror.length() > trigger_distance or looking.dot(to_mirror.normalized()) < 0.8:
		return
	ready_to_crack = false
	GameState.mark_done(save_id())
	await get_tree().create_timer(0.35, false).timeout
	cracks.visible = true
	play_sound_at(CRACK, global_position, 6.0, 30.0)
	player.shake(0.012, 0.25)
	await get_tree().create_timer(1.6, false).timeout
	play_sound_at(WHISPER, global_position, 0.0, 12.0)


# Thin bright splinters: from the point where it broke to the edge, with a
# few cross lines.
func build_cracks() -> ArrayMesh:
	var random := RandomNumberGenerator.new()
	random.seed = 7                          # the same cracks every time
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var middle := Vector2(0.06, 0.09)
	var rays: Array = []
	for i in 13:
		var angle := TAU * i / 13.0 + random.randf_range(-0.16, 0.16)
		var ray: Array[Vector2] = [middle]
		for step in range(1, 9):
			var bend := angle + random.randf_range(-0.05, 0.05)
			var point := middle + Vector2(cos(bend), sin(bend)) * step * 0.085
			var inside := (point / glass).length()
			if inside > 1.0:                 # stop at the frame
				ray.append(point / inside)
				break
			ray.append(point)
		for k in ray.size() - 1:
			splinter(tool, ray[k], ray[k + 1], 0.0016)
		rays.append(ray)
	for i in rays.size():
		var next: Array = rays[(i + 1) % rays.size()]
		for ring in [1, 2, 4]:
			if ring < rays[i].size() and ring < next.size() and random.randf() < 0.3:
				splinter(tool, rays[i][ring], next[ring], 0.0011)
	var shine := StandardMaterial3D.new()
	shine.albedo_color = Color(0.55, 0.6, 0.62)
	shine.roughness = 0.3
	shine.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.generate_normals()
	tool.set_material(shine)
	return tool.commit()


func splinter(tool: SurfaceTool, a: Vector2, b: Vector2, half: float) -> void:
	var side := (b - a).orthogonal().normalized() * half
	for p in [a - side, a + side, b + side, a - side, b + side, b - side]:
		tool.add_vertex(Vector3(p.x, p.y, 0.0))
