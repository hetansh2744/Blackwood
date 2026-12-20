# fuse_box.gd
# The Fuse Box in the Caretaker's Shed: Chapter 1's main puzzle.
#
# Milestone 5 step 3 makes it a TIMED TASK (design doc: ~90-120 s once the
# panel is opened):
#   1. With all 3 fuses, press E to open the panel: the pocket watch starts.
#   2. Press E three times to push the fuses in.
#   3. Set the five switches (1 to 5) up or down to match the caretaker's
#      wiring diagram (a note on the shed workbench), then press E on the
#      box to throw the main switch.
#      Right: the power comes back on (reports "power_restored": porch
#      lights on, the mansion's front door unlocks).
#      Wrong: sparks fly, the bang carries across the yard (she hears it)
#      and the watch loses 10 seconds.
# If the watch runs out first, she hunts you. The panel snaps shut and the
# fuses fall back into your pocket: hide, then come back and try again.
extends Interactable

const FUSES := ["fuse_1", "fuse_2", "fuse_3"]
const SWITCH_SCRIPT := preload("res://scripts/interactables/fuse_switch.gd")
const SPARK_SOUND := preload("res://assets/audio/sfx/ui/short_circuit.ogg")
## The right switch positions, 1 to 5 (true = up). Must match the wiring
## diagram note in caretakers_shed.tscn: up, down, down, up, up.
@export var solution: Array[bool] = [true, false, false, true, true]
## Seconds lost from the watch for throwing the main switch wrongly.
@export var wrong_penalty: float = 10.0
## Seconds on the pocket watch on Normal (Easy gets more, Hard less).
@export var time_limit: float = 100.0

# New concept: an enum to name the steps, so the code reads like the list above.
enum Step { CLOSED, INSERTING, SWITCH, DONE }
var step: Step = Step.CLOSED
var fuses_in: int = 0
var fuse_meshes: Array[MeshInstance3D] = []
var switches: Array = []          # the five fuse_switch.gd nodes
var spark_sound := AudioStreamPlayer3D.new()
var sparks := CPUParticles3D.new()

@onready var panel: MeshInstance3D = $Panel
@onready var latch: MeshInstance3D = $Latch


func _ready() -> void:
	if GameState.event_count("power_restored") > 0:
		step = Step.DONE
		enabled = false   # already repaired in this save
	make_fuse_meshes()
	make_switches()
	make_sparks()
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
			return "Throw the main switch (set switches 1-5 first)"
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
				GameState.report("fusebox:empty")
				return
			open_panel()
		Step.INSERTING:
			fuses_in += 1
			fuse_meshes[fuses_in - 1].visible = true
			if fuses_in == FUSES.size():
				step = Step.SWITCH
				set_switches_enabled(true)
				show_message("Five little switches, all down. The caretaker must have written down how they go.")
		Step.SWITCH:
			if switches_match():
				restore_power()
			else:
				short_circuit()


func open_panel() -> void:
	step = Step.INSERTING
	fuses_in = 0
	swing_panel(true)
	show_message("The panel creaks open... she will have heard that. Be quick.")
	GameState.report("fusebox:opened")
	# Opening the rusty panel is noisy: the ghost may come to look.
	get_tree().call_group("ghost", "hear_noise", global_position, 10.0)
	var watch := get_watch()
	if watch != null:
		watch.start_task("Repair the fuse box", time_limit)


func switches_match() -> bool:
	for i in switches.size():
		if switches[i].is_up != solution[i]:
			return false
	return true


# Wrong switches: a bang, a shower of sparks, lost time, and she hears it.
func short_circuit() -> void:
	sparks.restart()
	# A quick blue-white flash lights up the shed.
	var flash := OmniLight3D.new()
	flash.light_color = Color(0.8, 0.9, 1.0)
	flash.light_energy = 4.0
	flash.omni_range = 4.0
	flash.position = Vector3(0, 0, 0.3)
	add_child(flash)
	var tween := create_tween()
	tween.tween_property(flash, "light_energy", 0.0, 0.35)
	tween.tween_callback(flash.queue_free)
	spark_sound.play()
	get_tree().call_group("ghost", "hear_noise", global_position, 20.0)
	var watch := get_watch()
	if watch != null and watch.is_running():
		watch.time_left = maxf(watch.time_left - wrong_penalty, 1.0)
	show_message("BANG! Sparks spit out of the box. Wrong switches... and that was LOUD.")
	GameState.report("fusebox:sparks")


func restore_power() -> void:
	step = Step.DONE
	enabled = false
	set_switches_enabled(false)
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
	for switch in switches:
		switch.set_up(false)
	set_switches_enabled(false)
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


# Five switches in a row under the fuses, numbered 1 to 5 (left to right).
# They only work (and only show) once the panel is open with the fuses in.
func make_switches() -> void:
	var labels := ["1", "2", "3", "4", "5"]
	for i in labels.size():
		var switch := StaticBody3D.new()
		switch.set_script(SWITCH_SCRIPT)
		switch.name = "Switch" + labels[i]
		switch.label = labels[i]
		switch.position = Vector3(-0.16 + 0.08 * i, -0.1, 0.075)
		add_child(switch)
		switches.append(switch)
	if step == Step.DONE:
		# Already repaired in this save: show them in the right positions.
		for i in switches.size():
			switches[i].set_up(solution[i])
	set_switches_enabled(false)


# Switched off = the look-ray can't see them and E does nothing.
func set_switches_enabled(on: bool) -> void:
	for switch in switches:
		switch.enabled = on
		switch.collision_layer = 1 if on else 0


# A one-shot burst of bright sparks from the front of the box.
func make_sparks() -> void:
	sparks.position = Vector3(0, -0.05, 0.12)
	sparks.emitting = false
	sparks.one_shot = true
	sparks.explosiveness = 0.9
	sparks.amount = 40
	sparks.lifetime = 0.6
	sparks.direction = Vector3(0, 0.3, 1)
	sparks.spread = 60.0
	sparks.initial_velocity_min = 1.5
	sparks.initial_velocity_max = 3.5
	sparks.gravity = Vector3(0, -9.8, 0)
	sparks.scale_amount_min = 0.5
	sparks.scale_amount_max = 1.0
	var dot := QuadMesh.new()
	dot.size = Vector2(0.03, 0.03)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	glow.albedo_color = Color(1.0, 0.85, 0.45)
	dot.material = glow
	sparks.mesh = dot
	add_child(sparks)
	spark_sound.stream = SPARK_SOUND
	spark_sound.bus = "SFX"
	spark_sound.unit_size = 6.0
	add_child(spark_sound)


func show_message(text: String) -> void:
	get_tree().call_group("hud", "show_message", text, 3.0)
