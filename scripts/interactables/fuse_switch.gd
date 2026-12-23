# fuse_switch.gd
# One small switch inside the Fuse Box. Look at it and press E to flip it
# up or down. The fuse box (fuse_box.gd) makes five of these in code and
# checks them when you throw the main switch.
extends Interactable

const CLICK := preload("res://assets/audio/sfx/ui/watch_tick.ogg")

## Number shown in the prompt, so it matches the wiring diagram note.
var label: String = "1"
var is_up: bool = false
var handle: MeshInstance3D
var click := AudioStreamPlayer3D.new()


func _ready() -> void:
	# The collision shape the look-ray "sees": a little box around the switch.
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.06, 0.1, 0.06)
	shape.shape = box
	add_child(shape)

	# A dark base plate and a brass handle that tilts up or down.
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.08, 0.07, 0.06)
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(0.72, 0.55, 0.25)
	brass.metallic = 0.8
	brass.roughness = 0.35
	var base := MeshInstance3D.new()
	base.mesh = BoxMesh.new()
	base.mesh.size = Vector3(0.045, 0.07, 0.015)
	base.mesh.material = dark
	add_child(base)
	handle = MeshInstance3D.new()
	handle.mesh = CylinderMesh.new()
	handle.mesh.top_radius = 0.006
	handle.mesh.bottom_radius = 0.008
	handle.mesh.height = 0.05
	handle.mesh.material = brass
	add_child(handle)

	click.stream = CLICK
	click.pitch_scale = 0.55     # the watch tick, pitched down, makes a good "clack"
	click.bus = "World"
	add_child(click)
	update_handle()


func get_prompt() -> String:
	return "Flip switch %s (now %s)" % [label, "UP" if is_up else "DOWN"]


func interact(_player: Node) -> void:
	set_up(not is_up)
	click.play()


func set_up(up: bool) -> void:
	is_up = up
	update_handle()


# Tilt the handle: its tip points up-and-out or down-and-out.
func update_handle() -> void:
	# The cylinder stands along its Y axis; turning it about X by "angle"
	# swings its tip toward the front (+Z), tilted up or down.
	var angle := PI / 2.0 - (1.0 if is_up else -1.0)
	handle.rotation = Vector3(angle, 0.0, 0.0)
	# Move it so its base sits on the plate (half its length along its axis).
	handle.position = Vector3(0.0, cos(angle) * 0.025, 0.008 + sin(angle) * 0.025)
