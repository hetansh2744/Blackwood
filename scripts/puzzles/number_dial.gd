# number_dial.gd
# One brass number wheel on a locked box. Look at it and press E to turn it
# to the next number (0-9, then back to 0). lock_box.gd makes three of these.
extends Interactable

const CLICK := preload("res://assets/audio/sfx/ui/watch_tick.ogg")

var place_name: String = "first"   # shown in the prompt: first / second / third
var number: int = 0
var digit := Label3D.new()         # Label3D = text that exists in the 3D world
var click := AudioStreamPlayer3D.new()


func _ready() -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.075, 0.1, 0.05)
	shape.shape = box
	add_child(shape)

	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(0.62, 0.47, 0.22)
	brass.metallic = 0.7
	brass.roughness = 0.4
	var wheel := MeshInstance3D.new()
	wheel.mesh = BoxMesh.new()
	wheel.mesh.size = Vector3(0.06, 0.08, 0.02)
	wheel.mesh.material = brass
	add_child(wheel)

	digit.font_size = 64
	digit.pixel_size = 0.0009       # metres per letter pixel: makes it about 6 cm tall
	digit.modulate = Color(0.08, 0.05, 0.02)
	digit.outline_size = 0
	digit.shaded = true             # needs light to be read, like a real number
	digit.position.z = 0.0115       # just in front of the brass
	add_child(digit)

	click.stream = CLICK
	click.pitch_scale = 0.8
	click.bus = "World"
	add_child(click)
	show_number()


func get_prompt() -> String:
	return "Turn the %s number (now %d)" % [place_name, number]


func interact(_player: Node) -> void:
	number = (number + 1) % 10      # % 10 wraps 10 back round to 0
	click.play()
	show_number()


func show_number() -> void:
	digit.text = str(number)
