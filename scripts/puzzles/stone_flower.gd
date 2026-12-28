# stone_flower.gd
# Builds one of five carved flowers (about 26 cm wide) out of simple shapes,
# with the last of its old paint. Used by the plates over Augusta's fire.
class_name StoneFlower

const PAINT := {
	"rose": Color(0.42, 0.05, 0.06), "lily": Color(0.75, 0.7, 0.58), "daisy": Color(0.7, 0.68, 0.62),
	"bluebell": Color(0.12, 0.17, 0.42), "ivy": Color(0.09, 0.22, 0.08), "gold": Color(0.65, 0.42, 0.08),
	"green": Color(0.12, 0.2, 0.09), "dark": Color(0.25, 0.025, 0.035)}


## The flower lies flat against the wall and faces +Z.
static func build(kind: String) -> Node3D:
	var art := Node3D.new()
	match kind:
		"rose":     # rings of round petals, darker towards the middle
			for leaf in [-0.5, 0.5]:
				petal(art, "green", 0.12, 0.045, -PI / 2 + leaf * 1.6, 0.075, 0.0)
			petals(art, "rose", 6, 0.085, 0.085, 0.062, 0.006)
			petals(art, "dark", 5, 0.055, 0.06, 0.035, 0.016)
			petals(art, "rose", 3, 0.036, 0.04, 0.014, 0.026)
		"lily":     # six long pointed petals
			petals(art, "lily", 6, 0.13, 0.042, 0.065, 0.006)
			petals(art, "gold", 5, 0.05, 0.007, 0.03, 0.022)
		"daisy":    # many thin petals round a yellow heart
			petals(art, "daisy", 14, 0.085, 0.022, 0.08, 0.006)
			petal(art, "gold", 0.062, 0.062, 0.0, 0.0, 0.014)
		"bluebell": # three bells hanging from a bent stem
			petal(art, "green", 0.24, 0.014, PI / 2, 0.0, 0.004, Vector3(-0.045, 0, 0))
			for bell in [Vector3(0.0, 0.055, 0), Vector3(0.05, 0.0, 0), Vector3(0.005, -0.055, 0)]:
				petal(art, "bluebell", 0.075, 0.05, PI / 2, 0.0, 0.01, bell)
				for tip in [-0.022, 0.0, 0.022]:
					petal(art, "bluebell", 0.026, 0.016, PI / 2, 0.0, 0.014, bell + Vector3(tip, -0.036, 0))
		"ivy":      # one leaf with five points
			petal(art, "green", 0.1, 0.012, -PI / 2, 0.09, 0.004)
			for point in [[PI / 2, 0.15], [0.45, 0.12], [PI - 0.45, 0.12], [-0.6, 0.085], [PI + 0.6, 0.085]]:
				petal(art, "ivy", point[1], 0.062, point[0], point[1] * 0.42, 0.008)
	return art


# "count" petals in a circle.
static func petals(art: Node3D, paint: String, count: int, length: float, width: float, out: float, height: float) -> void:
	for i in count:
		petal(art, paint, length, width, PI / 2 + TAU * i / count, out, height)


# One petal: a ball squashed flat and stretched long, pointing along "angle".
static func petal(art: Node3D, paint: String, length: float, width: float, angle: float, out: float, height: float, middle := Vector3.ZERO) -> void:
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 12
	ball.rings = 6
	var colour := StandardMaterial3D.new()
	colour.albedo_color = PAINT[paint]
	colour.roughness = 0.9
	var part := DiaryBook.add(art, ball, middle + Vector3(cos(angle) * out, sin(angle) * out, height), colour)
	part.rotation.z = angle
	part.scale = Vector3(length, width, 0.022)
