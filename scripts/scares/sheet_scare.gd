# sheet_scare.gd
# Somebody is standing among the washing, under a sheet. Walk up to it and the
# sheet drops to the floor. There was nobody under it.
# The sheet is built here in code: rings around a body shape, with folds.
extends ScareZone

const DROP := preload("res://assets/audio/sfx/scares/sheet_drop.ogg")
const WHISPER := preload("res://assets/audio/sfx/whispers/whisper_5.ogg")
const LINEN := preload("res://assets/materials/interior/old_linen.tres")

# The outline from the floor to the top of the head: height, then radius.
const OUTLINE: Array[Vector2] = [
	Vector2(0.03, 0.34), Vector2(0.4, 0.29), Vector2(0.8, 0.25), Vector2(1.1, 0.23), Vector2(1.32, 0.225),
	Vector2(1.42, 0.2), Vector2(1.49, 0.13), Vector2(1.55, 0.105), Vector2(1.63, 0.105), Vector2(1.7, 0.08), Vector2(1.735, 0.03), Vector2(1.74, 0.0)]
const SIDES := 48

@export var drop_time: float = 0.45

var is_heap := false        # true = shape it like cloth on the floor

@onready var figure: MeshInstance3D = $Figure


func _ready() -> void:
	figure.mesh = build_sheet()
	var cloth: BaseMaterial3D = LINEN.duplicate()
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	figure.material_override = cloth
	super()


func already_done() -> void:
	lie_down(1.0)


func scare(_player: Node) -> void:
	play_sound_at(DROP, figure.global_position + Vector3(0, 1, 0), 3.0, 20.0)
	var tween := create_tween()
	tween.tween_method(lie_down, 0.0, 1.0, drop_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_interval(1.2)
	tween.tween_callback(play_sound_at.bind(WHISPER, figure.global_position + Vector3(0, 1.4, 0), 2.0, 12.0))


# 0 = standing, 1 = a heap on the floor: very flat and a bit wider.
func lie_down(amount: float) -> void:
	# Near the floor, swap to a messier shape: the neat folds would look like a star.
	if amount > 0.8 and not is_heap:
		is_heap = true
		figure.mesh = build_sheet()
	figure.scale = Vector3(lerpf(1.0, 1.5, amount), lerpf(1.0, 0.045, amount), lerpf(1.0, 1.25, amount))


func build_sheet() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	for ring in OUTLINE.size() - 1:
		for side in SIDES:
			# Two triangles for each little four-cornered patch.
			for corner in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				tool.set_uv(Vector2(float(side + corner[1]) / SIDES * 2.0, OUTLINE[ring + corner[0]].x))
				tool.add_vertex(point_on_sheet(ring + corner[0], side + corner[1]))
	tool.index()
	tool.generate_normals()
	return tool.commit()


func point_on_sheet(ring: int, side: int) -> Vector3:
	var angle := TAU * (side % SIDES) / SIDES
	var height := OUTLINE[ring].x
	var radius := OUTLINE[ring].y
	# Folds: none on the head, deep ones at the floor.
	var depth := 0.16 * clampf(1.0 - height / 1.35, 0.0, 1.0)
	radius *= 1.0 + depth * (sin(angle * 9.0) + 0.5 * sin(angle * 5.0 + 1.3))
	if is_heap:
		radius = OUTLINE[ring].y * (1.0 + 0.16 * sin(angle * 2.0 + 0.7) + 0.1 * sin(angle * 3.0 + height * 4.0) + 0.05 * sin(angle * 7.0))
		height *= 1.0 + 0.2 * sin(angle * 3.0 + 1.0)      # crumpled (small, so no fold cuts through another)
	# Shoulders are wider than they are deep.
	var wide := 1.35 if height > 0.9 and height < 1.45 else (1.15 if height < 0.9 else 1.0)
	return Vector3(cos(angle) * radius * wide, height, sin(angle) * radius)
