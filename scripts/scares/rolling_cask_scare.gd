# rolling_cask_scare.gd
# A wine cask rolls out of the dark between the others, across your path, and
# stops. Nobody pushed it.
#
# The cask is this node's child "Cask" (wine_cask.gd). It lies hidden until its
# moment, and stays where it stopped.
extends ScareZone

const ROLL := preload("res://assets/audio/sfx/scares/cask_roll.ogg")
const STOP := preload("res://assets/audio/sfx/puzzles/cask_full_2.ogg")

@export var stop_x: float = -1.75         # where it comes to rest
@export var roll_seconds: float = 2.6
@export var radius: float = 0.49          # at its fattest: that's what it rolls on

@onready var cask: Node3D = $Cask
@onready var wall: CollisionShape3D = $Cask/Body/Shape


func _ready() -> void:
	cask.visible = false
	wall.disabled = true
	super()


func scare(player: Node) -> void:
	cask.visible = true
	var metres := stop_x - cask.global_position.x
	var speaker := play_sound_at(ROLL, cask.global_position, 5.0, 40.0)
	var roll := create_tween().set_parallel()
	# Fast at first, slower and slower (EASE_OUT).
	roll.tween_property(cask, "global_position:x", stop_x, roll_seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	roll.tween_property(cask, "rotation:z", cask.rotation.z - metres / radius, roll_seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if speaker != null:
		roll.tween_property(speaker, "global_position:x", stop_x, roll_seconds)
	await roll.finished
	play_sound_at(STOP, cask.global_position, -6.0, 25.0)
	player.shake(0.006, 0.2)
	# Solid from now on, but never while you're standing in it.
	while is_inside_tree() and player.global_position.distance_to(cask.global_position) < 1.2:
		await get_tree().create_timer(0.3, false).timeout
	if is_inside_tree():
		make_solid()


func already_done() -> void:
	cask.visible = true
	cask.global_position.x = stop_x
	make_solid()


func make_solid() -> void:
	wall.disabled = false
	var ghost := get_tree().get_first_node_in_group("ghost") as PhysicsBody3D
	if ghost != null:                     # it must never stop HER
		ghost.add_collision_exception_with($Cask/Body)
