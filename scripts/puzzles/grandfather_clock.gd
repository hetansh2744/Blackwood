# grandfather_clock.gd
# The Grandfather Clock in the Servants' Parlour: Chapter 2's TIMED TASK.
#
#   1. Unlock the case with the clock key. Three lines are cut inside:
#      HIS FIRST CRY, HIS LAST SUPPER, HIS LAST BREATH. The pocket watch starts.
#   2. Turn the two hands to the first hour and press E on the case to make
#      the clock strike. Then the second, then the third.
#      Each hour is written in a note somewhere in the house.
#      Right: it strikes. Wrong: an ugly clang she can hear, and 10 seconds lost.
#   3. After the third, a drawer in the foot of the clock slides out.
#
# While the watch runs the clock ticks faster and faster (design doc). If time
# runs out she hunts you, and you have to begin again with the first hour.
extends Interactable

const STRIKE := preload("res://assets/audio/sfx/puzzles/clock_strike.ogg")
const CLANG := preload("res://assets/audio/sfx/puzzles/clock_clang.ogg")
const UNLOCK := preload("res://assets/audio/sfx/objects/keys.ogg")
const CREAK := preload("res://assets/audio/sfx/scares/creak.ogg")
const WHISPER := preload("res://assets/audio/sfx/whispers/whisper_3.ogg")
const WOOD := preload("res://assets/materials/interior/dark_oak.tres")
const BRASS := preload("res://assets/materials/interior/brass_old.tres")

const KEY := "clock_key"
const HOURS_CUT_INSIDE: Array[String] = ["his first cry", "his last supper", "his last breath"]

## The three times to set, as hour and minutes: x = hour (1-12), y = minutes.
## They must match the notes in chapter2_house.tscn.
@export var solution: Array[Vector2i] = [Vector2i(5, 20), Vector2i(6, 30), Vector2i(3, 45)]
@export var time_limit: float = 100.0      # seconds on Normal
@export var wrong_penalty: float = 10.0
@export var model: Node3D                  # the clock you see; its hands are turned
@export var tick: AudioStreamPlayer3D      # the ticking
@export var contents: Node3D               # the crest in the drawer
@export var clue_notes: Array[Node3D] = [] # the notes that tell the three times

enum Step { LOCKED, SETTING, DONE }
var step: Step = Step.LOCKED
var hours_right: int = 0      # how many of the three are done
var hour: int = 12
var minute: int = 0           # goes up in fives
var hour_part: PuzzlePart
var minute_part: PuzzlePart
var hour_hand: Node3D
var minute_hand: Node3D
var drawer := Node3D.new()


func _ready() -> void:
	hour_hand = model.find_child("*HourHand*", true, false)
	minute_hand = model.find_child("*MinuteHand*", true, false)
	clean_the_glass()
	hour_part = add_hand_part("HourHand", -0.13)
	minute_part = add_hand_part("MinuteHand", 0.13)
	hour_part.used.connect(func(): turn_hands(1, 0))
	minute_part.used.connect(func(): turn_hands(0, 5))
	set_hands_usable(false)
	build_drawer()
	if GameState.is_done(save_id()):
		hour = solution[-1].x
		minute = solution[-1].y
		drawer.position.z = 0.24
		set_done()
	else:
		HiddenItem.set_reachable(contents, false)
		for note in clue_notes:
			if not GameState.has_read(note.note_id):
				note.helps_with = contents.hint_events()
	show_hands()
	# The pocket watch lives in the HUD, which may not be ready yet.
	await get_tree().process_frame
	var watch := get_watch()
	if watch != null:
		watch.time_ran_out.connect(_on_time_ran_out)


func get_watch() -> Node:
	return get_tree().get_first_node_in_group("task_timer")


# The clock ticks faster as the time runs out.
func _process(delta: float) -> void:
	var watch := get_watch()
	var speed := 1.0
	if step == Step.SETTING and watch != null and watch.is_running():
		speed = lerpf(1.15, 2.4, watch.urgency())
	tick.pitch_scale = move_toward(tick.pitch_scale, speed, delta)


# The hints lead here once you have the key and have read all three notes.
func hint_events() -> Array[String]:
	if step == Step.DONE or not (GameState.has_item(KEY) or step == Step.SETTING):
		return []
	for note in clue_notes:
		if not GameState.has_read(note.note_id):
			return []
	return contents.hint_events() if is_instance_valid(contents) else []


func get_prompt() -> String:
	if step == Step.SETTING:
		return "Strike the hour of %s (%d/3)" % [HOURS_CUT_INSIDE[hours_right], hours_right]
	if GameState.has_item(KEY):
		return "Unlock the clock"
	return "Examine the grandfather clock"


func interact(_player: Node) -> void:
	if step == Step.SETTING:
		strike()
	elif step == Step.LOCKED:
		if GameState.has_item(KEY):
			unlock()
		else:
			show_message("It ticks, but the hands never move. The case is locked with a small brass lock.")
			GameState.report("tried_locked:" + name)


func unlock() -> void:
	step = Step.SETTING
	hours_right = 0
	set_hands_usable(true)
	WorldSound.play(self, UNLOCK, -6.0)
	show_message("Cut inside the case: HIS FIRST CRY. HIS LAST SUPPER. HIS LAST BREATH. Set each hour in turn.", 6.0)
	GameState.read_note("ch2_clock", "Cut Inside the Clock", "Three lines, cut into the wood with something sharp:\n\n    HIS FIRST CRY\n    HIS LAST SUPPER\n    HIS LAST BREATH\n\nSet the hands to each hour, in that order, and make it strike.")
	var watch := get_watch()
	if watch != null:
		watch.start_task("Set the three hours", time_limit)


# --- The hands ---

func turn_hands(add_hours: int, add_minutes: int) -> void:
	hour = (hour + add_hours - 1) % 12 + 1       # 12 is followed by 1
	minute = (minute + add_minutes) % 60
	WorldSound.play(hour_part, preload("res://assets/audio/sfx/ui/watch_tick.ogg"), -4.0, 0.7)
	show_hands()


# Turn the hands on the model. In the model file the hands point at about
# 10:37, so we turn them by the DIFFERENCE from there (in degrees).
func show_hands() -> void:
	var hour_angle := (hour % 12 + minute / 60.0) * 30.0
	var minute_angle := minute * 6.0
	hour_hand.rotation_degrees.z = 312.8 - hour_angle
	minute_hand.rotation_degrees.z = 222.7 - minute_angle
	hour_part.prompt_text = "Turn the hour hand (%d:%02d)" % [hour, minute]
	minute_part.prompt_text = "Turn the minute hand (%d:%02d)" % [hour, minute]


func set_hands_usable(on: bool) -> void:
	hour_part.set_usable(on)
	minute_part.set_usable(on)


# The model's glass came out solid grey, which hid the hands. Give it a
# see-through material instead (it is the second surface of the clock's body).
func clean_the_glass() -> void:
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.5, 0.55, 0.5, 0.06)
	glass.roughness = 0.6      # not shiny, or the flashlight would blind you
	var clock_body: MeshInstance3D = model.find_child("*Body*", true, false)
	clock_body.set_surface_override_material(1, glass)


# --- Striking the hour ---

func strike() -> void:
	if Vector2i(hour, minute) != solution[hours_right]:
		WorldSound.play(self, CLANG, 0.0)
		get_tree().call_group("ghost", "hear_noise", global_position, 20.0)
		var watch := get_watch()
		if watch != null and watch.is_running():
			watch.time_left = maxf(watch.time_left - wrong_penalty, 1.0)
		show_message("CLANG. That was not the hour of %s. She will have heard that." % HOURS_CUT_INSIDE[hours_right])
		return
	hours_right += 1
	WorldSound.play(self, STRIKE, 0.0)
	if hours_right < solution.size():
		show_message("The clock strikes. Now the hour of %s." % HOURS_CUT_INSIDE[hours_right])
	else:
		solve()


func solve() -> void:
	GameState.mark_done(save_id())
	GameState.remove_item(KEY)
	set_done()
	var watch := get_watch()
	if watch != null:
		watch.finish_task()
	GameState.report("clock_solved")
	show_message("The clock strikes, and then it stops. Something slides out at its foot.")
	contents.visible = true
	WorldSound.play(drawer, CREAK, -2.0, 1.2)
	var tween := create_tween()
	tween.tween_property(drawer, "position:z", 0.24, 1.2).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(HiddenItem.set_reachable.bind(contents, true))
	# In the sudden silence, someone breathes a word.
	await get_tree().create_timer(2.5).timeout
	WorldSound.play(self, WHISPER, 0.0)


func set_done() -> void:
	step = Step.DONE
	enabled = false
	set_collision_layer_value(1, false)   # so your look reaches the drawer
	set_hands_usable(false)
	tick.stop()
	tick.finished.disconnect(tick.play)   # it never ticks again


# Too slow: the lock snaps shut and you start again from the first hour.
func _on_time_ran_out(_task_name: String) -> void:
	if step == Step.SETTING:
		step = Step.LOCKED
		hours_right = 0
		set_hands_usable(false)


# --- Building the parts ---

func add_hand_part(part_name: String, x: float) -> PuzzlePart:
	var part := PuzzlePart.make("", Vector3(0.25, 0.46, 0.62))
	part.name = part_name
	part.position = Vector3(x, 1.99, 0)
	add_child(part)
	return part


# A shallow drawer in the foot of the clock, open at the top.
func build_drawer() -> void:
	drawer.position = Vector3(0, 0.16, 0)
	add_child(drawer)
	add_box(Vector3(0.4, 0.13, 0.02), Vector3(0, 0, 0.29), WOOD)
	add_box(Vector3(0.36, 0.01, 0.24), Vector3(0, -0.055, 0.16), WOOD)
	for side in [-1.0, 1.0]:
		add_box(Vector3(0.012, 0.09, 0.24), Vector3(side * 0.18, -0.015, 0.16), WOOD)
	add_box(Vector3(0.05, 0.02, 0.02), Vector3(0, 0, 0.31), BRASS)


func add_box(size: Vector3, where: Vector3, material: Material) -> void:
	var piece := MeshInstance3D.new()
	piece.mesh = BoxMesh.new()
	piece.mesh.size = size
	piece.material_override = material
	piece.position = where
	drawer.add_child(piece)


func show_message(text: String, seconds: float = 4.0) -> void:
	get_tree().call_group("hud", "show_message", text, seconds)
