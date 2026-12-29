# chapel_hush.gd
# An Area3D that fills the chapel. When you step inside, the dripping of the
# cellar stops dead. All that is left is slow breathing, right behind you.
# It breathes only while you walk. Stand still, and it holds its breath too.
extends Area3D

const BREATHING := preload("res://assets/audio/ambience/cellar/breathing_loop.ogg")
const LOUD := -9.0
const SILENT := -60.0

@export var dripping: AudioStreamPlayer
@export var ambience: Node                  # the creaks and drips (night_ambience.gd)

var player: CharacterBody3D = null
var breath: AudioStreamPlayer3D
var normal_dripping: float = 0.0
var walked_for: float = 0.0                 # seconds
var still_for: float = 0.0


func _ready() -> void:
	normal_dripping = dripping.volume_db
	breath = AudioStreamPlayer3D.new()
	breath.stream = BREATHING
	breath.bus = "World"
	breath.unit_size = 3.0
	breath.volume_db = SILENT
	add_child(breath)
	breath.finished.connect(breath.play)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		player = body
		walked_for = 0.0
		ambience.quiet = true
		fade_dripping(SILENT, 0.6)          # quick, so you notice it
		breath.play()


func _on_body_exited(body: Node3D) -> void:
	if body == player:
		player = null
		ambience.quiet = false
		fade_dripping(normal_dripping, 2.5)
		breath.stop()


func fade_dripping(volume: float, seconds: float) -> void:
	create_tween().tween_property(dripping, "volume_db", volume, seconds)


func _physics_process(delta: float) -> void:
	if player == null:
		return
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	if speed > 0.4:
		walked_for += delta
		still_for = 0.0
	else:
		still_for += delta
	# It stays one step behind you, at the height of your ears.
	var behind := player.global_transform.basis.z
	breath.global_position = player.global_position + behind * 1.1 + Vector3.UP * 1.5
	# It starts after your first two seconds inside, and needs a moment to
	# notice that you stopped.
	var breathing := walked_for > 2.0 and still_for < 0.35
	breath.volume_db = move_toward(breath.volume_db, LOUD if breathing else SILENT, (60.0 if breathing else 160.0) * delta)
