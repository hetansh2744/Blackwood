# relic_model.gd
# Builds the three small toys of Chapter 3 in code: a paper boat, a spinning
# top and a tin whistle. Put it on the "Model" node of a relic scene; the
# front faces +Z, so it looks right when you hold it.
extends Node3D

@export_enum("boat", "top", "whistle") var kind: String = "boat"


func _ready() -> void:
	if get_child_count() > 0:
		return                # a copy (the one in your hands) has its parts already
	match kind:
		"boat":
			build_boat()
		"top":
			build_top()
		"whistle":
			build_whistle()


func paint(colour: Color, roughness: float = 0.8, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = roughness
	material.metallic = metallic
	material.cull_mode = BaseMaterial3D.CULL_DISABLED      # thin paper: show both sides
	return material


# A sheet of paper folded into a boat, about 20 cm long.
func build_boat() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)      # -1 = every fold stays sharp
	var bow := Vector3(-0.11, 0.062, 0)
	var stern := Vector3(0.11, 0.062, 0)
	var keel_a := Vector3(-0.055, 0, 0)
	var keel_b := Vector3(0.055, 0, 0)
	for side in [-1.0, 1.0]:
		var rim := Vector3(0, 0.04, side * 0.036)
		for corners in [[bow, keel_a, rim], [keel_a, keel_b, rim], [keel_b, stern, rim]]:
			for corner in corners:
				tool.add_vertex(corner)
		# The pointed "sail" in the middle is two layers of paper.
		for corner in [Vector3(-0.055, 0.018, side * 0.02), Vector3(0.055, 0.018, side * 0.02), Vector3(0, 0.092, side * 0.002)]:
			tool.add_vertex(corner)
	tool.generate_normals()
	DiaryBook.add(self, tool.commit(), Vector3.ZERO, paint(Color(0.62, 0.55, 0.4)))
	var name_label := Label3D.new()        # written on the side with a pencil
	name_label.text = "FATHER"
	name_label.font = preload("res://assets/fonts/LaBelleAurore.ttf")
	name_label.font_size = 64
	name_label.pixel_size = 0.00022
	name_label.outline_size = 0
	name_label.shaded = true
	name_label.modulate = Color(0.1, 0.09, 0.09)
	name_label.position = Vector3(0, 0.0235, 0.0235)
	name_label.rotation.x = 0.733
	add_child(name_label)


# A painted wooden top, lying on its side because it stopped spinning.
func build_top() -> void:
	var body := Node3D.new()
	body.position = Vector3(0, 0.043, 0)
	body.rotation = Vector3(0.25, 0, -1.15)
	add_child(body)
	var red := paint(Color(0.36, 0.045, 0.035), 0.5)
	var cream := paint(Color(0.6, 0.5, 0.33), 0.6)
	var blue := paint(Color(0.05, 0.1, 0.2), 0.5)
	# From the point up: height of the ring, lower radius, upper radius, colour.
	for ring in [[0.03, 0.006, 0.026, blue], [0.016, 0.026, 0.044, cream], [0.018, 0.044, 0.048, red],
			[0.01, 0.048, 0.04, cream], [0.012, 0.04, 0.014, blue], [0.034, 0.007, 0.006, cream]]:
		var disc := CylinderMesh.new()
		disc.height = ring[0]
		disc.bottom_radius = ring[1]
		disc.top_radius = ring[2]
		disc.radial_segments = 24
		var y: float = body.get_meta("next", -0.05)
		DiaryBook.add(body, disc, Vector3(0, y + ring[0] / 2.0, 0), ring[3])
		body.set_meta("next", y + ring[0])
	var tip := CylinderMesh.new()           # the iron point it spins on
	tip.height = 0.014
	tip.bottom_radius = 0.001
	tip.top_radius = 0.004
	DiaryBook.add(body, tip, Vector3(0, -0.056, 0), paint(Color(0.2, 0.2, 0.2), 0.4, 0.7))


# A tin whistle with six holes and a red thread round the mouthpiece.
func build_whistle() -> void:
	var tin := paint(Color(0.5, 0.48, 0.42), 0.35, 0.75)
	var tube := CylinderMesh.new()
	tube.top_radius = 0.0085
	tube.bottom_radius = 0.0075
	tube.height = 0.24
	DiaryBook.add(self, tube, Vector3(0.01, 0.01, 0), tin).rotation.z = PI / 2
	var dark := paint(Color(0.01, 0.01, 0.01))
	for i in 6:
		var hole := CylinderMesh.new()
		hole.top_radius = 0.003
		hole.bottom_radius = 0.003
		hole.height = 0.001
		DiaryBook.add(self, hole, Vector3(0.0 + i * 0.02, 0.01, 0.0083), dark).rotation.x = PI / 2
	DiaryBook.box(self, Vector3(0.045, 0.017, 0.02), Vector3(-0.115, 0.01, 0), paint(Color(0.12, 0.06, 0.03), 0.6))
	DiaryBook.box(self, Vector3(0.007, 0.004, 0.012), Vector3(-0.08, 0.01, 0.007), dark)
	var thread := paint(Color(0.4, 0.03, 0.03), 0.9)
	for i in 4:
		var loop := TorusMesh.new()
		loop.inner_radius = 0.008
		loop.outer_radius = 0.0105
		DiaryBook.add(self, loop, Vector3(-0.066 + i * 0.0025, 0.01, 0), thread).rotation.z = PI / 2
