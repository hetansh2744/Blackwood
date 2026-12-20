# fuse_box.gd
# The Fuse Box in the Caretaker's Shed: Chapter 1's main puzzle.
#
# Milestone 5 step 3 makes it a TIMED TASK (design doc: ~90-120 s once the
# panel is opened):
#   1. With all 3 fuses, press E to open the panel: the pocket watch starts.
#   2. Press E three times to push the fuses in.
#   3. Press E to throw the main switch: the power comes back on (reports
#      "power_restored": porch lights on, the mansion's front door unlocks).
# If the watch runs out first, she hunts you. The panel snaps shut and the
# fuses fall back into your pocket: hide, then come back and try again.
# (Step 4 replaces the main switch with the wiring-diagram switch puzzle.)
extends Interactable

const FUSES := ["fuse_1", "fuse_2", "fuse_3"]
## Seconds on the pocket watch on Normal (Easy gets more, Hard less).
@export var time_limit: float = 100.0

# New concept: an enum to name the steps, so the code reads like the list above.
enum Step { CLOSED, INSERTING, SWITCH, DONE }
var step: Step = Step.CLOSED
var fuses_in: int = 0
var fuse_meshes: Array[MeshInstance3D] = []

@onready var panel: MeshInstance3D = $Panel
@onready var latch: MeshInstance3D = $Latch


func _ready() -> void:
	if GameState.event_count("power_restored") > 0:
		step = Step.DONE
		enabled = false   # already repaired in this save
	make_fuse_meshes()
	# Hear about the pocket watch running out (it lives in the HUD, which
	# may not be ready yet, so wait one frame).
	await get_tree().process_frame
	var watch := get_watch()
	if watch != null:
		watch.time_ran_out.connect(_on_time_ran_out)


func get_watch() -> Node:
	return get_tree().get_first_node_in_group("task_timer")


# The hint system points here while the objective is "Repair the fuse box".
func hint_events() -> Array[String]:
	return ["power_restored"] if enabled else []


func get_prompt() -> String:
	match step:
		Step.CLOSED:
			if fuses_carried() < FUSES.size():
				return "Examine fuse box (%d/3 fuses)" % fuses_carried()
			return "Open the fuse box panel"
		Step.INSERTING:
			return "Push in a fuse (%d/3)" % fuses_in
		Step.SWITCH:
			return "Throw the main switch"
	return ""


func fuses_carried() -> int:
	var count := 0
	for id in FUSES:
		if GameState.has_item(id):
			count += 1
	return count


func interact(_player: Node) -> void:
	match step:
		Step.CLOSED:
			if fuses_carried() < FUSES.size():
				show_message("Three of the fuse slots are empty. I need %d more fuses." % (FUSES.size() - fuses_carried()))
				return
			open_panel()
		Step.INSERTING:
			fuses_in += 1
			fuse_meshes[fuses_in - 1].visible = true
			if fuses_in == FUSES.size():
				step = Step.SWITCH
		Step.SWITCH:
			restore_power()


func open_panel() -> void:
	step = Step.INSERTING
	fuses_in = 0
	swing_panel(true)
	show_message("The panel creaks open... she will have heard that. Be quick.")
	# Opening the rusty panel is noisy: the ghost may come to look.
	get_tree().call_group("ghost", "hear_noise", global_position, 10.0)
	var watch := get_watch()
	if watch != null:
		watch.start_task("Repair the fuse box", time_limit)


func restore_power() -> void:
	step = Step.DONE
	enabled = false
	for id in FUSES:
		GameState.remove_item(id)
	var watch := get_watch()
	if watch != null:
		watch.finish_task()
	show_message("The fuses click in. Somewhere outside, lights flicker on...")
	GameState.report("power_restored")


# Time's up: the panel slams shut and the fuses come back out.
func _on_time_ran_out(_task_name: String) -> void:
	if step != Step.INSERTING and step != Step.SWITCH:
		return
	step = Step.CLOSED
	fuses_in = 0
	for mesh in fuse_meshes:
		mesh.visible = false
	swing_panel(false)


# Open or close the panel door. It turns on its left edge (the hinge),
# so we move its centre around the hinge while turning it.
func swing_panel(open: bool) -> void:
	var angle := -1.7 if open else 0.0
	var hinge := Vector3(-0.21, 0.0, 0.09)
	var tween := create_tween().set_parallel()
	tween.tween_property(panel, "rotation:y", angle, 0.5)
	tween.tween_property(panel, "position", hinge + Vector3(0.21 * cos(angle), 0.0, -0.21 * sin(angle)), 0.5)
	latch.visible = not open


# Three little fuses inside the box, hidden until you push them in.
func make_fuse_meshes() -> void:
	var body := CylinderMesh.new()
	body.top_radius = 0.022
	body.bottom_radius = 0.022
	body.height = 0.075
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.78, 0.74, 0.66)
	body.material = material
	for i in FUSES.size():
		var mesh := MeshInstance3D.new()
		mesh.mesh = body
		mesh.position = Vector3(-0.1 + 0.1 * i, 0.08, 0.06)
		mesh.visible = false
		add_child(mesh)
		fuse_meshes.append(mesh)


func show_message(text: String) -> void:
	get_tree().call_group("hud", "show_message", text, 3.0)
