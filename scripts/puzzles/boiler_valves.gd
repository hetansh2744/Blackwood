# boiler_valves.gd
# THE BOILER PRESSURE VALVES, the big timed puzzle of Chapter 4. First each of
# the three wheels goes back on its own valve. Then: three valves, three gauges.
# Get all three needles into the green, and the water drains out of the
# Flooded Hall.
#
#   left valve   moves the left needle, and pushes the middle one along
#   middle valve moves the middle needle, and pushes the right one along
#   right valve  moves only the right needle
#
# So you work from LEFT to RIGHT: get a needle green, then leave its valve
# alone. (On Hard the right valve pushes the left needle too, so the three go
# round in a circle and you really have to think.)
#
# A valve has five positions (0 to 4). Every turn goes one further, and after
# the last one it falls shut again. The first turn starts the pocket watch.
# Too late: steam bursts out and she hunts you. On Hard all valves fall shut too.
#
# Where the green is, is chosen by chance every time the chapter starts.
extends Node3D

const SQUEAK := preload("res://assets/audio/sfx/puzzles/valve_squeak.ogg")
const WHEEL_ON := preload("res://assets/audio/sfx/puzzles/wheel_on.ogg")
const STEAM := preload("res://assets/audio/sfx/puzzles/steam_burst.ogg")
const BRASS := preload("res://assets/materials/interior/brass_old.tres")
const FACE := preload("res://assets/materials/interior/china.tres")
const BLACK := preload("res://assets/materials/interior/soot.tres")

const POSITIONS := 5                      # 0, 1, 2, 3, 4
const HIGHEST := 8.0                      # two valves fully open: 4 + 4
const GAUGE_SIZE := 0.23                  # radius in metres

## Where each valve is (the end of its spindle), from left to right.
@export var places: PackedVector3Array = []
## Which wheel fits on which valve: how many spokes it has.
@export var fits: Array[int] = [4, 5, 3]
## Seconds. (The pocket watch gives more on Explore and Easy, less on Hard.)
@export var time_limit: float = 180.0
## The note next to the valves: we write the instructions into it.
@export var note: Node3D
@export var turn_noise: float = 8.0

var valve := [0, 0, 0]                    # how far each valve is open
var green := [0, 0, 0]                    # where each needle must be
var has_wheel := [false, false, false]
var solved := false
var busy := false
var parts: Array[PuzzlePart] = []
var wheels: Array[Node3D] = []            # turn with the valve
var needles: Array[Node3D] = []
var steam: Array[CPUParticles3D] = []
var lamps: Array[StandardMaterial3D] = [] # a little lamp on each gauge
var in_a_circle := false                  # only on Hard
const NAMES := ["left", "middle", "right"]


func _ready() -> void:
	solved = GameState.is_done(save_id())
	in_a_circle = GameState.by_difficulty(false, false, false, true)
	note.body += "\n\nWhen the wheels are back: all three needles must stand in the green.\n"
	if in_a_circle:
		note.body += "Each valve moves its own needle AND the next one. The right one goes round to the left again."
	else:
		note.body += "Each valve moves its own needle, and pushes the next one along. So begin on the LEFT. When a needle is green, leave that valve alone and go one to the right."
	choose_the_green()
	for i in 3:
		has_wheel[i] = solved or GameState.is_done("%s:wheel%d" % [save_id(), i])
		build_valve(i)
		build_gauge(i)
	if solved:
		valve = answer.duplicate()
	for i in 3:
		needles[i].rotation.z = needle_angle(pressure(i))
	show_lamps()
	GameState.event_reported.connect(_on_event_reported)
	update_parts()
	var watch := get_tree().get_first_node_in_group("task_timer")
	if watch == null:                     # the HUD comes a moment later
		await get_tree().process_frame
		watch = get_tree().get_first_node_in_group("task_timer")
	if watch != null:
		watch.time_ran_out.connect(_on_time_ran_out)


func _on_event_reported(_event: String) -> void:
	if is_inside_tree():
		update_parts()


func save_id() -> String:
	return str(get_path())


# Pick a secret answer first, then put the green where the needles would be.
# That way there is always a solution. (And exactly one.)
var answer := [0, 0, 0]
func choose_the_green() -> void:
	while true:
		for i in 3:
			answer[i] = randi_range(0, POSITIONS - 1)
		if not in_a_circle:
			# Every valve needs at least one turn.
			green = [answer[0], answer[1] + answer[0], answer[2] + answer[1]]
			if answer.min() >= 1 and answer[0] + answer[1] + answer[2] >= 6:
				return
			continue
		green = [answer[0] + answer[2], answer[1] + answer[0], answer[2] + answer[1]]
		# Not too easy: at least 6 turns, and three different places.
		if answer[0] + answer[1] + answer[2] >= 6 and green.min() >= 1 and green.max() <= 7 \
				and green[0] != green[1] and green[1] != green[2]:
			return


# The needle's own valve, plus the one before it.
# Needle 0 is moved by valves 0 and (only on Hard) 2, needle 1 by 1 and 0, needle 2 by 2 and 1.
func pressure(gauge: int) -> int:
	if gauge == 0 and not in_a_circle:
		return valve[0]
	return valve[gauge] + valve[(gauge + 2) % 3]


func all_wheels_on() -> bool:
	return has_wheel[0] and has_wheel[1] and has_wheel[2]


func update_parts() -> void:
	for i in 3:
		parts[i].hints.clear()
		wheels[i].visible = has_wheel[i]
		if solved:
			parts[i].set_usable(false)
		elif not has_wheel[i]:
			parts[i].prompt_text = "Put the wheel with %d spokes on" % fits[i] if GameState.has_item(wheel_id(i)) else "Look at the bare spindle"
			parts[i].hints.append("wheel_placed")
		else:
			parts[i].prompt_text = "Turn the %s valve (%d of 4 open)" % [NAMES[i], valve[i]]
			# The arrow (Explore and Easy) goes to the first needle that is wrong.
			if all_wheels_on() and (in_a_circle or i == first_wrong()):
				parts[i].hints.append("hall_drained")


# The first needle from the left that isn't in the green yet (3 = all are).
func first_wrong() -> int:
	for i in 3:
		if pressure(i) != green[i]:
			return i
	return 3


func show_lamps() -> void:
	for i in lamps.size():
		var right: bool = all_wheels_on() and pressure(i) == green[i]
		lamps[i].albedo_color = Color(0.1, 0.8, 0.2) if right else Color(0.25, 0.03, 0.02)
		lamps[i].emission = Color(0.1, 0.9, 0.2) if right else Color(0.3, 0.02, 0.01)
		lamps[i].emission_energy_multiplier = 1.6 if right else 0.3


func wheel_id(i: int) -> String:
	return "valve_wheel_%d" % fits[i]


func use(i: int) -> void:
	if solved or busy:
		return
	if not has_wheel[i]:
		put_wheel_on(i)
		return
	if not all_wheels_on():
		get_tree().call_group("hud", "show_message", "It turns, but nothing happens. Put a wheel on all three valves first.", 3.5)
		WorldSound.play(parts[i], SQUEAK, -6.0)
		return
	turn(i)


func put_wheel_on(i: int) -> void:
	if not GameState.has_item(wheel_id(i)):
		get_tree().call_group("hud", "show_message", what_is_missing(i), 5.5)
		return
	has_wheel[i] = true
	GameState.remove_item(wheel_id(i))
	GameState.mark_done("%s:wheel%d" % [save_id(), i])
	WorldSound.play(parts[i], WHEEL_ON, 0.0)
	get_tree().call_group("ghost", "hear_noise", parts[i].global_position, turn_noise)
	GameState.report("wheel_placed")
	update_parts()


# Each wheel fits only one pipe. (31 Dec: the old text, "The wheel is gone",
# sounded as if the wheel you were carrying had disappeared.)
func what_is_missing(i: int) -> String:
	var others: Array[int] = []         # pipes that do fit a wheel you carry
	for k in 3:
		if not has_wheel[k] and GameState.has_item(wheel_id(k)):
			others.append(k)
	if others.is_empty():
		return "This pipe needs a wheel with %d spokes. You don't have it yet." % fits[i]
	var text := "Your wheel has %d spokes. This pipe needs one with %d." % [fits[others[0]], fits[i]]
	if others.size() > 1:
		text = "None of your wheels fits here. This pipe needs one with %d spokes." % fits[i]
	if not in_a_circle:                 # not on Hard
		text += " Try the %s pipe." % NAMES[others[0]]
	return text


func turn(i: int) -> void:
	busy = true
	var watch := get_tree().get_first_node_in_group("task_timer")
	if watch != null and not watch.is_running():
		watch.start_task("Set the boiler", time_limit)
		get_tree().call_group("hud", "show_message", "The boiler wakes up. All three needles into the green! When the watch runs out, steam bursts out and she comes." if in_a_circle \
				else "The boiler wakes up. When the watch runs out, steam bursts out and she comes. Start on the left: turn until the needle is in the green.", 6.5)
	var before := first_wrong()
	valve[i] = (valve[i] + 1) % POSITIONS
	WorldSound.play(parts[i], SQUEAK, 0.0, 0.85 + valve[i] * 0.07)
	get_tree().call_group("ghost", "hear_noise", parts[i].global_position, turn_noise)
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tween.tween_property(wheels[i], "rotation:z", -valve[i] * 1.25, 0.5)
	for gauge in 3:
		tween.tween_property(needles[gauge], "rotation:z", needle_angle(pressure(gauge)), 0.5)
	await tween.finished
	busy = false
	update_parts()
	show_lamps()
	say_what_next(before)
	if not solved and range(3).all(func(gauge): return pressure(gauge) == green[gauge]):
		solve()


# Not on Hard: say so when a needle is right, or when you undo one.
func say_what_next(before: int) -> void:
	var now := first_wrong()
	if in_a_circle or now == before or now == 3:
		return
	var text := "Now the %s needle is wrong again. Put that one right first." % NAMES[now]
	if now > before:
		text = "The %s needle is green. Leave that valve now. Next: the %s one." % [NAMES[now - 1], NAMES[now]]
	get_tree().call_group("hud", "show_message", text, 4.0)


func solve() -> void:
	solved = true
	GameState.mark_done(save_id())
	var watch := get_tree().get_first_node_in_group("task_timer")
	if watch != null:
		watch.finish_task()
	update_parts()
	get_tree().call_group("hud", "show_message", "The boiler groans. Far away, a lot of water begins to move.", 5.0)
	GameState.report("hall_drained")      # hall_flood.gd waits for this


func _on_time_ran_out(_task_name: String) -> void:
	if solved or not all_wheels_on() or valve == [0, 0, 0]:
		return
	WorldSound.play(self, STEAM, 3.0)
	for puff in steam:
		puff.restart()
	if not in_a_circle:
		get_tree().call_group("hud", "show_message", "Steam! The valves stay as they are. Hide, and come back.", 4.0)
		return
	valve = [0, 0, 0]
	update_parts()
	show_lamps()
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	for i in 3:
		tween.tween_property(needles[i], "rotation:z", needle_angle(0), 0.8)
		tween.tween_property(wheels[i], "rotation:z", 0.0, 0.8)


# --- Building it. Everything looks towards +Z (south, into the room). ---

# 0 points down left, 8 points down right, like a real gauge.
func needle_angle(value: float) -> float:
	return deg_to_rad(135.0 - 270.0 * value / HIGHEST)


func build_valve(i: int) -> void:
	var part := PuzzlePart.make("Look at the bare spindle", Vector3(0.44, 0.44, 0.2))
	part.name = "Valve%d" % (i + 1)
	part.hint_area = "Three bare spindles stick out of the pipes in the Boiler Room."
	add_child(part)
	part.position = places[i]
	part.used.connect(use.bind(i))
	parts.append(part)
	var wheel := Node3D.new()
	wheel.position.z = 0.04
	part.add_child(wheel)
	var flat := Node3D.new()              # the wheel is built lying down: stand it up
	flat.rotation.x = PI / 2
	wheel.add_child(flat)
	ValveWheel.build(flat, fits[i])
	wheels.append(wheel)
	# The brass plate under it, with as many notches as the wheel has spokes.
	DiaryBook.box(part, Vector3(0.24, 0.09, 0.012), Vector3(0, -0.3, -0.12), BRASS)
	for k in fits[i]:
		DiaryBook.box(part, Vector3(0.014, 0.05, 0.004), Vector3((k - (fits[i] - 1) / 2.0) * 0.038, -0.3, -0.112), BLACK)
	var puff := CPUParticles3D.new()
	puff.emitting = false
	puff.one_shot = true
	puff.amount = 26
	puff.lifetime = 1.8
	puff.explosiveness = 0.55
	puff.direction = Vector3(0, 0.25, 1)
	puff.spread = 22.0
	puff.initial_velocity_min = 1.2
	puff.initial_velocity_max = 2.8
	puff.gravity = Vector3(0, 0.9, 0)
	puff.scale_amount_min = 0.5
	puff.scale_amount_max = 1.3
	puff.mesh = steam_puff()
	part.add_child(puff)
	steam.append(puff)


# A soft white blob that always turns towards you.
func steam_puff() -> Mesh:
	var fade := Gradient.new()
	fade.set_color(0, Color(0.75, 0.75, 0.78, 0.22))
	fade.set_color(1, Color(0.75, 0.75, 0.78, 0.0))
	var picture := GradientTexture2D.new()
	picture.gradient = fade
	picture.fill = GradientTexture2D.FILL_RADIAL
	picture.fill_from = Vector2(0.5, 0.5)
	picture.fill_to = Vector2(0.5, 0.0)
	var look := StandardMaterial3D.new()
	look.albedo_texture = picture
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	look.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	var quad := QuadMesh.new()
	quad.size = Vector2(0.7, 0.7)
	quad.material = look
	return quad


func build_gauge(i: int) -> void:
	var gauge := Node3D.new()
	gauge.name = "Gauge%d" % (i + 1)
	add_child(gauge)
	gauge.position = places[i] + Vector3(0, 0.66, -0.1)
	disc(gauge, GAUGE_SIZE + 0.025, 0.09, -0.03, BRASS)
	# Yellowed with age: a white one was blinding with the flashlight on it.
	var face := FACE.duplicate() as StandardMaterial3D
	face.albedo_color = Color(0.36, 0.31, 0.22)
	face.metallic_specular = 0.2
	disc(gauge, GAUGE_SIZE, 0.01, 0.018, face)
	var mark := StandardMaterial3D.new()  # these glow a tiny bit, to be found in the dark
	mark.albedo_color = Color(0.05, 0.38, 0.1)
	mark.emission_enabled = true
	mark.emission = Color(0.03, 0.3, 0.07)
	mark.emission_energy_multiplier = 0.35
	# Nine small lines, one for every position, and a green field on the right one.
	for k in int(HIGHEST) + 1:
		around(gauge, k, Vector3(0.008, 0.035, 0.003), 0.195, 0.026, BLACK)
	for step: float in [-0.34, -0.17, 0.0, 0.17, 0.34]:
		around(gauge, green[i] + step, Vector3(0.022, 0.05, 0.003), 0.155, 0.0245, mark)
	var needle := Node3D.new()
	needle.position.z = 0.03
	gauge.add_child(needle)
	DiaryBook.box(needle, Vector3(0.011, 0.17, 0.004), Vector3(0, 0.07, 0), BLACK)
	disc(needle, 0.02, 0.008, 0.002, BRASS)
	needles.append(needle)
	var lamp := StandardMaterial3D.new()
	lamp.emission_enabled = true
	lamps.append(lamp)
	var bulb := SphereMesh.new()
	bulb.radius = 0.035
	bulb.height = 0.07
	DiaryBook.add(gauge, bulb, Vector3(0, GAUGE_SIZE + 0.07, 0), lamp)
	# A brass pipe to the next gauge: this valve pushes that needle too.
	if i < 2:
		var pipe := CylinderMesh.new()
		pipe.top_radius = 0.022
		pipe.bottom_radius = 0.022
		pipe.height = places[i + 1].x - places[i].x - 2.0 * GAUGE_SIZE
		DiaryBook.add(gauge, pipe, Vector3((places[i + 1].x - places[i].x) / 2.0, 0, -0.03), BRASS).rotation.z = PI / 2


func disc(parent: Node3D, radius: float, thick: float, z: float, material: Material) -> void:
	var round_plate := CylinderMesh.new()
	round_plate.top_radius = radius
	round_plate.bottom_radius = radius
	round_plate.height = thick
	round_plate.radial_segments = 32
	round_plate.rings = 1
	DiaryBook.add(parent, round_plate, Vector3(0, 0, z), material).rotation.x = PI / 2


# A small box on the edge of the gauge, at the place that belongs to "value".
func around(gauge: Node3D, value: float, size: Vector3, away: float, z: float, material: Material) -> void:
	var angle := needle_angle(value)
	DiaryBook.box(gauge, size, Vector3(-sin(angle) * away, cos(angle) * away, z), material).rotation.z = angle
