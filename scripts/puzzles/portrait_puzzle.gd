# portrait_puzzle.gd
# PORTRAIT ALIGNMENT, the big puzzle of Chapter 3. Five family portraits hang
# in the Gallery, their faces scratched out. Each one can turn on its hook to
# look at any of the other four. The Family Tree in the Study says who loved
# whom. Who is who? Under each portrait is a small sign (a ring, a soldier's
# cap, a horse, a daisy, a walking stick), and the letters tell the rest.
#
# The first turn starts the pocket watch. All five right in time: the bookcase
# in the Study opens. Too late: they all swing back, and she hunts you.
#
# A candle can light under every portrait that looks the right way. That is a
# big help, so it depends on the difficulty (Hetansh, 28 Dec): always on
# Explore and Easy, on Normal only after you ran out of time once, never on Hard.
extends Node3D

const CREAK := preload("res://assets/audio/sfx/scares/creak.ogg")
const LIGHT_UP := preload("res://assets/audio/sfx/relics/music_box_near.ogg")
const FALL_BACK := preload("res://assets/audio/sfx/scares/picture_crash.ogg")
const BRASS := preload("res://assets/materials/interior/brass_old.tres")
const DARK := preload("res://assets/materials/interior/dark_oak.tres")
const WAX := preload("res://assets/materials/interior/china.tres")
const SIGN_NAMES := {
	"ring": "the ring", "cap": "the soldier's cap", "horse": "the horse",
	"daisy": "the daisy", "stick": "the walking stick"}
const MOST_TURN := 34.0                   # degrees away from the wall

## The five portraits, and the sign that belongs to each (same order).
@export var portraits: Array[Node3D] = []
@export var signs: Array[String] = ["ring", "cap", "horse", "daisy", "stick"]
## Who each of them must look at (0 = the first portrait, 1 = the second...).
@export var right_way: Array[int] = [2, 0, 1, 0, 2]
## Who they look at when you start (all wrong).
@export var start_way: Array[int] = [4, 3, 0, 1, 3]
## Seconds on the pocket watch on Normal (Easy gets more, Hard less).
@export var time_limit: float = 150.0
@export var noise_range: float = 7.0

var way: Array[int] = []
var parts: Array[PuzzlePart] = []
var flames: Array[Node3D] = []
var home: Array[Transform3D] = []         # how each portrait hangs flat on the wall
var solved := false
var failed_once := false                  # ran out of time at least once
var turning: Array[bool] = [false, false, false, false, false]


func _ready() -> void:
	way.assign(start_way)
	for i in portraits.size():
		home.append(portraits[i].transform)
		build_part(i)
	solved = GameState.is_done(save_id())
	if solved:
		way.assign(right_way)
	for i in portraits.size():
		portraits[i].transform = hanging(i)
		if solved:
			parts[i].set_usable(false)
	GameState.event_reported.connect(func(_event): update_parts())
	update_parts()
	var watch := get_tree().get_first_node_in_group("task_timer")
	if watch == null:                     # the HUD comes a moment later
		await get_tree().process_frame
		watch = get_tree().get_first_node_in_group("task_timer")
	if watch != null:
		watch.time_ran_out.connect(_on_time_ran_out)


func save_id() -> String:
	return str(get_path())


# Before you have read the Family Tree they stay still: you couldn't know.
func knows_how() -> bool:
	return GameState.has_read("ch3_family_tree")


# Do the candles give the right ones away? (Explore, Easy, Normal, Hard)
func candles_help() -> bool:
	return GameState.by_difficulty(true, true, failed_once, false)


func is_right(i: int) -> bool:
	return way[i] == right_way[i]


func update_parts() -> void:
	for i in parts.size():
		if not knows_how():
			parts[i].prompt_text = "Look at the portrait with " + SIGN_NAMES[signs[i]]
		else:
			parts[i].prompt_text = "Turn the portrait (it looks at %s)" % SIGN_NAMES[signs[way[i]]]
		# On Easy the arrow leads to the nearest one that is still wrong.
		parts[i].hints.clear()
		if not solved and knows_how() and not is_right(i):
			parts[i].hints.append("portraits_right")
		flames[i].visible = solved or (is_right(i) and knows_how() and candles_help())


func turn(i: int) -> void:
	if solved or turning[i]:
		return
	if not knows_how():
		get_tree().call_group("hud", "show_message", "The face is scratched out. The frame is loose on its hook, as if it could turn. But which way?", 4.5)
		return
	var watch := get_tree().get_first_node_in_group("task_timer")
	if watch != null and not watch.is_running():
		watch.start_task("Turn the portraits", time_limit)
		get_tree().call_group("hud", "show_message", "Somewhere a watch begins to tick. Make them look at the person they loved.", 4.5)
	# On to the next person. Nobody can look at themselves.
	way[i] = (way[i] + 1) % portraits.size()
	if way[i] == i:
		way[i] = (way[i] + 1) % portraits.size()
	WorldSound.play(parts[i], CREAK, -7.0, randf_range(1.2, 1.4))
	get_tree().call_group("ghost", "hear_noise", portraits[i].global_position, noise_range)
	await swing(i, 0.45)
	update_parts()
	if is_right(i) and not solved and candles_help():
		WorldSound.play(parts[i], LIGHT_UP, -10.0, 1.5)
	for other in portraits.size():
		if not is_right(other) or turning[other]:
			return
	if not solved:
		solve()


func swing(i: int, seconds: float) -> void:
	turning[i] = true
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(portraits[i], "transform", hanging(i), seconds)
	await tween.finished
	turning[i] = false


# How portrait i hangs now: turned towards the one it looks at, and a little
# way off the wall so that its corner doesn't go into it.
func hanging(i: int) -> Transform3D:
	var to_them: Vector3 = home[i].affine_inverse() * home[way[i]].origin
	var angle := clampf(atan2(to_them.x, maxf(to_them.z, 0.01)), -deg_to_rad(MOST_TURN), deg_to_rad(MOST_TURN))
	return home[i] * Transform3D(Basis(Vector3.UP, angle), Vector3(0, 0, absf(sin(angle)) * 0.55))


func solve() -> void:
	solved = true
	GameState.mark_done(save_id())
	var watch := get_tree().get_first_node_in_group("task_timer")
	if watch != null:
		watch.finish_task()
	for part in parts:
		part.set_usable(false)
	get_tree().call_group("hud", "show_message", "They all look the right way. Something heavy moves in the Study.", 5.0)
	GameState.report("portraits_right")       # the bookcase in the Study waits for this


func _on_time_ran_out(_task_name: String) -> void:
	if solved or way == start_way:
		return
	failed_once = true
	way.assign(start_way)
	WorldSound.play(self, FALL_BACK, -4.0, 0.8)
	for i in portraits.size():
		swing(i, 0.25)
	update_parts()


# --- Building it ---

# For every portrait: a place to press E, a sign, and a candle on a bracket.
func build_part(i: int) -> void:
	var part := PuzzlePart.make("Look at the portrait", Vector3(1.15, 2.3, 0.16))
	part.name = "Portrait%d" % (i + 1)
	part.hint_area = "The portraits in the gallery hang loose on their hooks."
	add_child(part)
	part.global_transform = portraits[i].global_transform.translated_local(Vector3(0, -0.5, 0.06))
	part.used.connect(turn.bind(i))
	parts.append(part)
	# The sign and the candle are on the panelling under the portrait.
	var low := Vector3(0, -0.85, -0.04)
	DiaryBook.box(part, Vector3(0.3, 0.27, 0.025), low, BRASS)
	DiaryBook.box(part, Vector3(0.265, 0.235, 0.03), low, DARK)
	var picture := sign_picture(signs[i])
	picture.position = low + Vector3(0, 0, 0.018)
	picture.scale = Vector3.ONE * 0.19
	part.add_child(picture)
	DiaryBook.box(part, Vector3(0.09, 0.015, 0.1), low + Vector3(0.27, -0.08, 0.05), BRASS)
	DiaryBook.box(part, Vector3(0.026, 0.13, 0.026), low + Vector3(0.27, -0.01, 0.06), WAX)
	flames.append(make_flame(part, low + Vector3(0.27, 0.085, 0.06)))


func make_flame(part: Node3D, where: Vector3) -> Node3D:
	var flame := Node3D.new()
	flame.position = where
	part.add_child(flame)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1.0, 0.72, 0.3)
	var ball := SphereMesh.new()
	ball.radius = 0.012
	ball.height = 0.055
	DiaryBook.add(flame, ball, Vector3.ZERO, glow)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.65, 0.3)
	light.light_energy = 0.7
	light.omni_range = 2.4
	light.position = Vector3(0, 0.06, 0.12)
	flame.add_child(light)
	return flame


# A flat little gold picture, about 1 x 1 in size.
static func sign_picture(kind: String) -> Node3D:
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(0.85, 0.6, 0.22)
	gold.metallic = 0.35
	gold.roughness = 0.4
	if kind == "ring" or kind == "cap":
		return DiaryBook.picture(kind, gold)      # the same as on her diaries
	var art := Node3D.new()
	match kind:
		"daisy":
			var flower := StoneFlower.build("daisy")
			flower.scale = Vector3.ONE * 4.0
			art.add_child(flower)
		"stick":                                  # a walking stick with a bent handle
			DiaryBook.box(art, Vector3(0.09, 0.95, 0.05), Vector3(0.1, -0.05, 0), gold)
			DiaryBook.box(art, Vector3(0.36, 0.1, 0.05), Vector3(-0.05, 0.42, 0), gold)
			DiaryBook.box(art, Vector3(0.09, 0.16, 0.05), Vector3(-0.2, 0.35, 0), gold)
		"horse":                                  # a toy horse on little wheels
			DiaryBook.box(art, Vector3(0.52, 0.24, 0.05), Vector3(0, 0.02, 0), gold)
			for x in [-0.2, 0.2]:
				DiaryBook.box(art, Vector3(0.08, 0.3, 0.05), Vector3(x, -0.22, 0), gold)
				var wheel := CylinderMesh.new()
				wheel.top_radius = 0.08
				wheel.bottom_radius = 0.08
				wheel.height = 0.05
				DiaryBook.add(art, wheel, Vector3(x, -0.42, 0), gold).rotation.x = PI / 2
			DiaryBook.box(art, Vector3(0.14, 0.38, 0.05), Vector3(0.25, 0.23, 0), gold).rotation.z = -0.35
			DiaryBook.box(art, Vector3(0.3, 0.13, 0.05), Vector3(0.4, 0.36, 0), gold).rotation.z = -0.25
			DiaryBook.box(art, Vector3(0.06, 0.1, 0.05), Vector3(0.29, 0.47, 0), gold)
			DiaryBook.box(art, Vector3(0.07, 0.3, 0.05), Vector3(-0.3, 0.02, 0), gold).rotation.z = -0.4
	return art
