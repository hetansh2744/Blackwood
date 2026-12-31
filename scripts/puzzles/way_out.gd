# way_out.gd
# THE WAY OUT, the end of Chapter 4. It starts when you take the seal out of
# the altar. Under the seal lies the key to the kitchen stairs.
#
#   - The pocket watch starts, and the water comes back into the long hall.
#   - The lanterns in the hall go out behind you, one by one.
#   - The sewn figure waits at the far end. And then on the stairs.
#   - The stair gate is locked and rusted: turn the key, then pull it open.
#     Every pull is loud.
#   - Up the stairs, through the door: the Kitchen, and the end of the chapter.
extends Node3D

const IRON := preload("res://assets/materials/interior/black_iron.tres")
const BRASS := preload("res://assets/materials/interior/brass_old.tres")
const OAK := preload("res://assets/materials/interior/dark_oak.tres")
const KEY_SOUND := preload("res://assets/audio/sfx/objects/keys.ogg")
const LOCKED_SOUND := preload("res://assets/audio/sfx/objects/door_locked.ogg")
const DOOR_SOUND := preload("res://assets/audio/sfx/objects/door_open.ogg")
const RUSTY := preload("res://assets/audio/sfx/puzzles/valve_squeak.ogg")
const SLAM := preload("res://assets/audio/sfx/scares/gate_slam.ogg")
const WATER := preload("res://assets/audio/sfx/puzzles/hall_drain.ogg")
const BLOW_OUT := preload("res://assets/audio/sfx/ritual/candles_out.ogg")
const KEY_ID := "kitchen_key"
const TASK := "Get up to the kitchen"

@export var hall: Node3D                  # the Flooded Hall (for its lanterns)
@export var hall_water: Node3D
@export var boy: Node3D                   # the sewn figure
## Seconds on the pocket watch (Normal). Easy gets more, Hard gets less.
@export var seconds: float = 100.0
## How high the water comes back. You can still wade through it.
@export var water_height: float = -0.35
@export var gate_hinge := Vector3(-2.72, 0, -31.55)
@export var gate_width: float = 1.3
@export var top_door := Vector3(-6.27, 2.34, -32.2)   # middle of its sill

var gate: PuzzlePart
var door := Node3D.new()                  # the kitchen door, turns on its hinge
var kitchen_light := OmniLight3D.new()
var running := false                      # you have the seal, and you're on your way
var unlocked := false
var open := false
var finished := false
var pulls_left := 3
var busy := false
var lanterns: Array[Node3D] = []
var boy_place := 0                        # 0 chapel, 1 end of the hall, 2 stairs, 3 gone


func _ready() -> void:
	pulls_left = GameState.by_difficulty(2, 2, 3, 4)
	build_gate()
	build_door()
	for light in hall.find_children("LanternLight*", "OmniLight3D", true, false):
		lanterns.append(light)
	GameState.event_reported.connect(_on_event_reported)
	if GameState.event_count("picked:altar_seal") > 0:
		start.call_deferred()             # loaded a game with the seal in your pocket
	await get_tree().process_frame
	var watch := get_tree().get_first_node_in_group("task_timer")
	if watch != null:
		watch.time_ran_out.connect(_on_time_ran_out)


func _on_event_reported(event: String) -> void:
	if event == "picked:altar_seal" and is_inside_tree():
		start()


func player() -> Node3D:
	return get_tree().get_first_node_in_group("player")


func say(text: String, how_long: float = 4.0) -> void:
	get_tree().call_group("hud", "show_message", text, how_long)


# --- You took the seal ---

func start() -> void:
	if running:
		return
	running = true
	if not GameState.has_item(KEY_ID):
		GameState.add_item(KEY_ID, "Kitchen Stairs Key")
	WorldSound.play_at(get_tree(), KEY_SOUND, player().global_position, -4.0)
	var help: Array[String] = ["unlocked:StairGate", "reached:Kitchen"]
	gate.hints = help
	say("A key was lying under the seal. The tag says KITCHEN STAIRS.", 4.5)
	await get_tree().create_timer(4.5).timeout
	if open:
		return
	# The water comes back, slowly, for as long as the watch runs.
	WorldSound.play_at(get_tree(), WATER, hall_water.global_position, 5.0, 0.8, 16.0)
	say("Water is running somewhere. The hall is filling up again.", 4.5)
	create_tween().tween_property(hall_water, "position:y", water_height, seconds * 0.7)
	get_tree().call_group("task_timer", "start_task", TASK, seconds)
	if GameState.by_difficulty(false, false, true, true):
		get_tree().call_group("ghost", "start_hunt")
	put_boy(1)


# On Normal and Hard she doesn't leave it at one hunt: after a pause the
# watch starts again.
func _on_time_ran_out(task: String) -> void:
	if task != TASK or GameState.by_difficulty(true, true, false, false):
		return
	await get_tree().create_timer(35.0).timeout
	if not open:
		get_tree().call_group("task_timer", "start_task", TASK, seconds * 0.7)


func _process(_delta: float) -> void:
	if not running or finished:
		return
	var you := player()
	if you == null:
		return
	var at := you.global_position
	var in_hall := absf(at.x) < 1.7 and at.z > -56.0 and at.z < -34.0
	if in_hall:
		# The lanterns you have passed go out.
		for lantern in lanterns:
			if lantern.visible and at.z > lantern.global_position.z + 1.2:
				lantern.visible = false
				WorldSound.play_at(get_tree(), BLOW_OUT, lantern.global_position, -4.0, 0.8, 5.0)
		if boy_place == 1 and at.z > -45.5:
			dip(func(): put_boy(2))
	# Whoever goes round him another way still finds him on the stairs.
	if boy_place == 1 and at.z > -33.0:
		put_boy(2)
	if open and at.x < top_door.x + 1.0 and at.y > 1.4 and absf(at.z - top_door.z) < 0.8:
		into_the_kitchen()


# Every light is out for a moment, yours too. In that moment something changes.
func dip(change: Callable) -> void:
	boy_place = -1                        # so this can't start twice
	var torch: Node3D = player().flashlight
	var dark: Array[Node3D] = []
	for lantern in lanterns:
		if lantern.visible:
			lantern.visible = false
			dark.append(lantern)
	torch.light.visible = false
	await get_tree().create_timer(0.45).timeout
	change.call()
	await get_tree().create_timer(0.35).timeout
	torch.light.visible = torch.is_on
	for lantern in dark:
		lantern.visible = true


func put_boy(place: int) -> void:
	boy_place = place
	boy.visible = place < 3
	if boy.get_parent() != self:
		boy.reparent(self)                # or he would be hidden with the chapel
	match place:
		1:
			boy.set_pose("stand")
			boy.global_position = Vector3(-0.35, 0, -35.1)
			boy.global_rotation = Vector3(0, PI, 0)
		2:
			boy.set_pose("sit")
			boy.global_position = Vector3(-3.7, 0.22, -32.2)
			boy.global_rotation = Vector3(0, PI / 2, 0)
			boy.turn_head(Vector3(4, 0, 18))


# --- The gate ---

func use_gate() -> void:
	if busy or open:
		return
	if not unlocked:
		if not GameState.has_item(KEY_ID):
			WorldSound.play(gate, LOCKED_SOUND, -8.0)
			say("Locked. A brass plate says KITCHEN. Somebody took the key down with them.", 4.5)
			GameState.report("tried_locked:StairGate")
			return
		unlocked = true
		GameState.remove_item(KEY_ID)
		WorldSound.play(gate, KEY_SOUND, -2.0)
		gate.prompt_text = "Pull the gate open"
		say("The key turns. But the hinges are full of rust. Pull!", 3.5)
		return
	busy = true
	pulls_left -= 1
	WorldSound.play(gate, RUSTY, 4.0, randf_range(0.6, 0.75))
	get_tree().call_group("ghost", "hear_noise", gate.global_position, 16.0)
	if pulls_left <= 0:
		open_gate()
		return
	var shake := create_tween().set_trans(Tween.TRANS_SINE)
	var angle := gate.rotation.y - deg_to_rad(2.5)
	for wobble: float in [2.0, -1.2, 0.0]:
		shake.tween_property(gate, "rotation:y", angle - deg_to_rad(wobble), 0.16)
	await get_tree().create_timer(1.0).timeout
	say("It moves a little." if pulls_left > 1 else "It moves. Once more!", 2.0)
	busy = false


func open_gate() -> void:
	open = true
	gate.set_usable(false)
	get_tree().call_group("task_timer", "finish_task")
	if boy_place != 3:
		dip(func(): put_boy(3))
	var swing := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	swing.tween_property(gate, "rotation:y", PI - deg_to_rad(96), 0.9)
	GameState.report("unlocked:StairGate")


# --- The top of the stairs ---

func into_the_kitchen() -> void:
	finished = true
	# The gate falls shut behind you. She stays down there, for now.
	get_tree().call_group("ghost", "set_switched_off", true, false)
	var shut := create_tween()
	shut.tween_property(gate, "rotation:y", PI, 0.25)
	shut.tween_callback(func(): WorldSound.play(gate, SLAM, 2.0, 1.1))
	WorldSound.play(door, DOOR_SOUND, 0.0, 0.8)
	create_tween().tween_property(door, "rotation:y", -deg_to_rad(75), 1.0).set_trans(Tween.TRANS_SINE)
	create_tween().tween_property(kitchen_light, "light_energy", 1.1, 0.8)
	await get_tree().create_timer(1.1).timeout
	GameState.report("reached:Kitchen")


# --- Building it ---

# The origin of the gate is its hinge; the bars run along its +Z.
func build_gate() -> void:
	gate = PuzzlePart.make("Unlock the stair gate", Vector3(0.08, 2.1, gate_width))
	gate.name = "StairGate"
	gate.hint_area = "The key from the altar belongs to the gate at the service stairs."
	add_child(gate)
	gate.global_position = gate_hinge
	gate.rotation.y = PI
	gate.get_child(0).position = Vector3(0, 1.05, gate_width / 2)
	gate.used.connect(use_gate)
	for i in 9:
		DiaryBook.box(gate, Vector3(0.026, 2.1, 0.026), Vector3(0, 1.05, gate_width * (i + 0.5) / 9.0), IRON)
	for y: float in [0.25, 1.1, 1.95]:
		DiaryBook.box(gate, Vector3(0.045, 0.05, gate_width), Vector3(0, y, gate_width / 2), IRON)
	DiaryBook.box(gate, Vector3(0.08, 0.22, 0.14), Vector3(0, 1.1, gate_width - 0.1), BRASS)
	DiaryBook.box(gate, Vector3(0.05, 0.13, 0.42), Vector3(0, 1.5, gate_width / 2), BRASS)
	var words := Label3D.new()
	words.text = "KITCHEN"
	words.font_size = 56
	words.pixel_size = 0.0013
	words.outline_size = 0
	words.shaded = true
	words.modulate = Color(0.03, 0.02, 0.01)
	words.position = Vector3(-0.027, 1.5, gate_width / 2)
	words.rotation.y = -PI / 2
	gate.add_child(words)


# The kitchen door at the top. Behind it is only light: the next chapter
# starts on the other side.
func build_door() -> void:
	add_child(door)
	door.global_position = top_door + Vector3(0.03, 0, -0.45)
	DiaryBook.box(door, Vector3(0.05, 2.0, 0.9), Vector3(0, 1.0, 0.45), OAK)
	for y: float in [0.5, 1.45]:
		DiaryBook.box(door, Vector3(0.03, 0.7, 0.62), Vector3(0.025, y, 0.45), OAK)
	DiaryBook.box(door, Vector3(0.09, 0.05, 0.05), Vector3(0.05, 0.95, 0.8), BRASS)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(0.32, 0.2, 0.1)
	DiaryBook.box(self, Vector3(0.02, 2.0, 0.9), Vector3.ZERO, glow).global_position = top_door + Vector3(-0.015, 1.0, 0)
	kitchen_light.light_color = Color(1, 0.7, 0.4)
	kitchen_light.light_energy = 0.12     # a little of it comes under the door already
	kitchen_light.omni_range = 4.0
	add_child(kitchen_light)
	kitchen_light.global_position = top_door + Vector3(0.45, 0.5, 0)
