# chapel_ritual.gd
# THE FIVE CANDLES, the heart of Chapter 4. Put the five black candles on the
# altar and light them in the order of Augusta's five nights. Her prayer book
# says which candle belongs to which night (each has something in its wax).
#
#   Explore, Easy   the book lists the nights in order. A wrong candle goes out.
#   Normal, Hard    the book only gives hints about the order. A wrong candle
#                   blows them all out, and she comes.
#
# Every right candle makes the chapel worse:
#   1  something breathes right behind you
#   2  the five dead crows turn their heads, and keep looking at you
#   3  the lights dip, and the figure on the high chair looks at you
#   4  the lights dip again: its chair is empty, and so is the circle
#   5  darkness. A child says "Mother?" One candle comes back on
# Then the altar opens.
extends Node3D

const ORDER := ["tooth", "hair", "feather", "thread", "blood"]
const PROMPTS := {
	"tooth": "Light the candle with the milk tooth", "hair": "Light the candle with the lock of hair",
	"feather": "Light the candle with the crow's feather", "thread": "Light the candle with the red thread",
	"blood": "Light the candle with the bloody thumbprint"}
const EASY_BOOK := """The first night I burned the one with his milk tooth. Nothing came.

The second night, the lock of his hair.

The third night, the feather. A crow had come down the chimney, and I took it for a sign.

The fourth night, the red thread, the same that I had sewn him with.

The fifth night I had nothing left but my own hand. I pressed my thumb into the wax while it bled.

And he answered."""
const HARD_BOOK := """Five nights, five candles, and never the same one twice.

I began with something small and white. He had lost it himself, and he was so proud.

The crow came on the night before I took the red thread.

I had already burned his hair by the time the crow came.

Last of all I had nothing left to give but my own hand. It bled into the wax.

And he answered."""

const FLAME := preload("res://assets/materials/ritual/flame.tres")
const STONE := preload("res://assets/materials/world/castle_stone.tres")
const DARK := preload("res://assets/materials/interior/soot.tres")
const STEPS := preload("res://assets/materials/ritual/blood_steps.tres")
const MATCH := preload("res://assets/audio/sfx/ritual/candle_light.ogg")
const BLOW_OUT := preload("res://assets/audio/sfx/ritual/candles_out.ogg")
const MOTHER := preload("res://assets/audio/sfx/ritual/mother.ogg")
const RIP := preload("res://assets/audio/sfx/ritual/stitches_rip.ogg")
const BREATH := preload("res://assets/audio/ambience/cellar/breathing_loop.ogg")
const CROW := preload("res://assets/audio/sfx/scares/crow_single.ogg")
const WINGS := preload("res://assets/audio/sfx/scares/wings_flap.ogg")
const CREAK := preload("res://assets/audio/sfx/scares/creak.ogg")
const GRIND := preload("res://assets/audio/sfx/puzzles/stone_push.ogg")
const SHRIEK := preload("res://assets/audio/sfx/scares/lady_shriek.ogg")

@export var chapel: Node3D
@export var boy: Node3D                   # the sewn figure
@export var body: Node3D                  # Augusta, in the circle
@export var book: Node3D                  # her prayer book (a note)
@export var seal: Node3D                  # what lies in the altar
## The five little candle stands: their tops, from left to right.
@export var stands: PackedVector3Array = []
## The middle of the altar's front side.
@export var altar_front := Vector3(0, 0.55, -73.87)
@export var hunt_delay: float = 5.0

var whole_altar: PuzzlePart               # "put the candles on the altar"
var candles: Array[PuzzlePart] = []       # from left to right
var marks: Array = []                     # which candle stands where
var flames: Array[Node3D] = []
var lit := 0                              # how many burn, always the first ones of ORDER
var seen := 0                             # which events have happened already
var placed := false
var solved := false
var busy := false
var crows_watch := false
var chair: Transform3D                    # where the figure belongs
var drawer := Node3D.new()
var lamps_off: Array[Node3D] = []


func _ready() -> void:
	placed = GameState.is_done(save_id() + ":placed")
	solved = GameState.is_done(save_id())
	chair = boy.global_transform
	book.body = GameState.by_difficulty(EASY_BOOK, EASY_BOOK, HARD_BOOK, HARD_BOOK)
	marks = ORDER.duplicate()
	while marks == ORDER:                 # never already in the right order
		marks.shuffle()
	whole_altar = PuzzlePart.make("Put the black candles on the altar", Vector3(2.2, 0.5, 0.5))
	whole_altar.name = "CandlePlaces"
	whole_altar.hint_area = "The altar in the chapel has five empty places for candles."
	add_child(whole_altar)
	whole_altar.global_position = stands[2] + Vector3(0, 0.12, 0.05)
	whole_altar.used.connect(put_candles_down)
	for i in 5:
		build_candle(i)
	build_drawer()
	show_candles()
	if solved:
		for flame in flames:
			flame.visible = true
		boy.tear_mouth(true)
		drawer.position.z += 0.42
	HiddenItem.set_reachable.call_deferred(seal, solved)
	GameState.event_reported.connect(_on_event_reported)
	update_hints()


func save_id() -> String:
	return str(get_path())


func _on_event_reported(_event: String) -> void:
	if is_inside_tree():
		update_hints()


func candles_in_pocket() -> int:
	return ORDER.filter(func(mark): return GameState.has_item("candle_" + mark)).size()


func update_hints() -> void:
	var none: Array[String] = []
	var place: Array[String] = ["candles_placed"]
	var light: Array[String] = ["altar_open"]
	whole_altar.hints = place if candles_in_pocket() == 5 else none
	whole_altar.prompt_text = "Put the black candles on the altar" if candles_in_pocket() > 0 else "Look at the five empty places"
	# First read the book. After that the arrow shows the right candle on
	# Explore, and just the altar on Easy.
	var has_read := GameState.has_read(book.note_id)
	book.helps_with = light if placed and not solved and not has_read else none
	for i in 5:
		var next: bool = lit < 5 and marks[i] == ORDER[lit]
		var help: bool = placed and not solved and has_read and (next or GameState.by_difficulty(false, true, true, true))
		candles[i].hints = light if help else none


# --- Putting them down and lighting them ---

func put_candles_down() -> void:
	var have := candles_in_pocket()
	if have < 5:
		get_tree().call_group("hud", "show_message", "Five empty places. You have %s." % ("none of the five candles" if have == 0 else "only %d of the five candles" % have), 3.5)
		return
	for mark in ORDER:
		GameState.remove_item("candle_" + mark)
	placed = true
	GameState.mark_done(save_id() + ":placed")
	WorldSound.play(whole_altar, MATCH, -14.0, 0.6)
	show_candles()
	get_tree().call_group("hud", "show_message", "Five candles, five nights. Which one did she burn first?", 4.0)
	GameState.report("candles_placed")


func show_candles() -> void:
	whole_altar.set_usable(not placed)
	for i in 5:
		candles[i].visible = placed
		candles[i].set_usable(placed and not solved and not flames[i].visible)


func light_candle(i: int) -> void:
	if busy or solved:
		return
	busy = true
	flames[i].visible = true
	candles[i].set_usable(false)
	WorldSound.play(candles[i], MATCH, -4.0)
	if marks[i] != ORDER[lit]:
		await get_tree().create_timer(1.1).timeout
		wrong_one(i)
		busy = false
		return
	lit += 1
	GameState.report("candle_lit")
	await get_tree().create_timer(1.3).timeout
	if lit > seen:                        # after a mistake we don't repeat them
		seen = lit
		match lit:
			1: await breath_behind_you()
			2: crows_turn()
			3: await figure_looks()
			4: await empty_chair()
	if lit == 5:
		await mother()
	busy = false
	show_candles()
	update_hints()


func wrong_one(i: int) -> void:
	GameState.report("wrong_candle")
	WorldSound.play(candles[i], BLOW_OUT, 0.0)
	if GameState.by_difficulty(true, true, false, false):
		flames[i].visible = false
		get_tree().call_group("ghost", "hear_noise", candles[i].global_position, 9.0)
		get_tree().call_group("hud", "show_message", "It goes out again. That one belongs to another night.", 4.0)
	else:
		lit = 0
		for flame in flames:
			flame.visible = false
		get_tree().call_group("hud", "show_message", "All of them go out. That was not the order of her nights.", 4.0)
		get_tree().call_group("ghost", "start_hunt")
	show_candles()
	update_hints()


# --- What happens ---

func player() -> Node3D:
	return get_tree().get_first_node_in_group("player")


# 1: closer than ever before, and this time you're standing still.
func breath_behind_you() -> void:
	var you := player()
	var speaker := WorldSound.play_at(get_tree(), BREATH, you.global_position + you.global_basis.z * 0.45 + Vector3.UP * 1.55, 3.0, 1.0, 4.0)
	await get_tree().create_timer(3.6).timeout
	if WorldSound.still_playing(speaker, BREATH):
		speaker.stop()


# 2: from now on their heads follow you.
func crows_turn() -> void:
	crows_watch = true
	var middle := body.global_position
	WorldSound.play_at(get_tree(), WINGS, middle, 0.0, 0.8, 8.0)
	get_tree().create_timer(0.7).timeout.connect(func(): WorldSound.play_at(get_tree(), CROW, middle, -2.0, 0.75, 8.0))


func _process(delta: float) -> void:
	var you := player()
	if not crows_watch or you == null:
		return
	for head: Node3D in get_tree().get_nodes_in_group("crow_heads"):
		var to_you := you.global_position - head.global_position
		var wanted := atan2(to_you.x, to_you.z)
		head.global_rotation.y = lerp_angle(head.global_rotation.y, wanted, minf(1.0, 5.0 * delta))


# 3: it's dark for a moment. Then it is looking at you.
func figure_looks() -> void:
	lights(false)
	await get_tree().create_timer(0.7).timeout
	boy.turn_head(Vector3(6, 0, 0) + face_player())
	WorldSound.play_at(get_tree(), CREAK, boy.global_position, 0.0, 1.3, 6.0)
	await get_tree().create_timer(0.5).timeout
	lights(true)


# How far its head must turn to look at you, in degrees.
func face_player() -> Vector3:
	var to_you := boy.global_transform.affine_inverse() * player().global_position
	return Vector3(0, clampf(rad_to_deg(atan2(to_you.x, to_you.z)), -70, 70), 0)


# 4: the high chair is empty. So is the circle. Small feet went past you.
func empty_chair() -> void:
	lights(false)
	WorldSound.play_at(get_tree(), CREAK, boy.global_position, 2.0, 0.9, 6.0)
	await get_tree().create_timer(1.1).timeout
	boy.visible = false
	set_body(false)
	small_steps()
	lights(true)
	await get_tree().create_timer(1.6).timeout
	get_tree().call_group("hud", "show_message", "The chair is empty.", 2.5)


func set_body(on: bool) -> void:
	body.visible = on
	var solid := chapel.get_node_or_null("Solid/Body")
	if solid != null:
		solid.set_deferred("disabled", not on)


# Bloody footprints of a child: down from the altar, round it, and past you.
func small_steps() -> void:
	for place: Array in [[Vector3(1.95, 0.092, -73.6), 0.15], [Vector3(1.55, 0.016, -71.7), -0.5]]:
		var quad := QuadMesh.new()
		quad.size = Vector2(2.2, 0.55)
		var print_ := DiaryBook.add(self, quad, Vector3.ZERO, STEPS)
		print_.global_transform = Transform3D(Basis(Vector3.UP, PI / 2 + place[1]) * Basis(Vector3.RIGHT, -PI / 2), place[0])
		print_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# 5: the end of it.
func mother() -> void:
	var you := player()
	busy = true
	# She may not grab you while you can't see a thing. That would be unfair.
	var ghost := get_tree().get_first_node_in_group("ghost") as GhostAI
	var ghost_was_on := ghost != null and not ghost.is_switched_off()
	if ghost_was_on:
		ghost.set_switched_off(true, false)
	lights(false)
	for flame in flames:
		flame.visible = false
	WorldSound.play_at(get_tree(), BLOW_OUT, stands[2], 2.0)
	await get_tree().create_timer(1.7).timeout
	WorldSound.play_at(get_tree(), MOTHER, you.global_position + you.global_basis.z * 0.6 + Vector3.UP * 1.1, 4.0, 1.0, 5.0)
	get_tree().call_group("hud", "show_message", "\"Mother?\"", 2.0)
	await get_tree().create_timer(2.4).timeout
	# Where does it sit? On the edge of the altar if you're still standing in
	# front of it, or else right before your eyes.
	var look: Vector3 = -you.global_basis.z
	var at_altar := you.global_position.z < -72.4 and look.z < -0.55 and absf(you.global_position.x) < 1.3
	if at_altar:
		boy.set_pose("sit")
		boy.global_position = Vector3(clampf(you.global_position.x, -0.95, 0.95), 0.62, -73.98)
	else:
		boy.set_pose("reach")
		boy.global_position = you.global_position + look * 1.05
	boy.look_at(Vector3(you.global_position.x, boy.global_position.y, you.global_position.z), Vector3.UP, true)
	boy.turn_head(Vector3(-4, 0, 14))
	boy.visible = true
	var face_light := OmniLight3D.new()
	face_light.light_color = Color(1, 0.6, 0.3)
	face_light.light_energy = 0.7
	face_light.omni_range = 2.4
	add_child(face_light)
	face_light.global_position = boy.global_position.lerp(you.global_position, 0.45) * Vector3(1, 0, 1) + Vector3(0.25, 1.25, 0)
	flames[2].visible = true
	WorldSound.play_at(get_tree(), MATCH, stands[2], -2.0)
	await get_tree().create_timer(1.6).timeout
	boy.tear_mouth(true)
	boy.turn_head(Vector3(-16, 0, -6))
	WorldSound.play_at(get_tree(), RIP, boy.global_position + Vector3.UP, 5.0)
	WorldSound.play_at(get_tree(), SHRIEK, boy.global_position + Vector3.UP, 5.0, 1.35)
	you.shake(0.05, 1.1)
	await get_tree().create_timer(1.0).timeout
	# Gone. It sits on its chair again, as if nothing had happened.
	face_light.queue_free()
	flames[2].visible = false
	boy.set_pose("sit")
	boy.global_transform = chair
	boy.turn_head(Vector3(6, 0, 0) + face_player())
	set_body(true)
	await get_tree().create_timer(1.2).timeout
	for flame in flames:
		flame.visible = true
	lights(true)
	if ghost_was_on:
		bring_her_back(ghost)
	open_the_altar()


# She comes back in another room, calm. (31 Dec: she came back where she had
# stood, often in this very room. She watched Hetansh hide, and when the hunt
# began a moment later she went straight to the hiding place.)
func bring_her_back(ghost: GhostAI) -> void:
	var here := player().global_position
	var far: Array = ghost.patrol_points.get_children().filter(func(point): return point.global_position.distance_to(here) > 14.0 and ghost.can_walk(point.global_position, here))
	if not far.is_empty():
		ghost.global_position = far.pick_random().global_position
	ghost.set_switched_off(false, false)
	ghost.calm_down()


func open_the_altar() -> void:
	solved = true
	GameState.mark_done(save_id())
	WorldSound.play_at(get_tree(), GRIND, altar_front, 4.0, 0.8, 8.0)
	HiddenItem.set_reachable(seal, true)
	var tween := create_tween()
	tween.tween_property(drawer, "position:z", drawer.position.z + 0.42, 2.0).set_trans(Tween.TRANS_SINE)
	get_tree().call_group("hud", "show_message", "The altar opens.", 3.0)
	GameState.report("altar_open")
	# Easy: time enough to take the seal AND hide, as the voice tells you to.
	await get_tree().create_timer(GameState.by_difficulty(hunt_delay, 10.0, hunt_delay, hunt_delay)).timeout
	get_tree().call_group("ghost", "start_hunt")


# Every light in the chapel, and yours. Off: also remembers which were on.
func lights(on: bool) -> void:
	var torch: Node3D = player().flashlight
	if on:
		for lamp in lamps_off:
			lamp.visible = true
		lamps_off.clear()
		torch.set_process_unhandled_input(true)
		torch.light.visible = torch.is_on
		return
	for lamp: Node3D in chapel.find_children("*", "OmniLight3D", true, false) + get_tree().get_nodes_in_group("chapel_flames") + flames:
		if lamp.visible:
			lamp.visible = false
			lamps_off.append(lamp)
	torch.set_process_unhandled_input(false)      # it won't switch on now
	torch.light.visible = false


# --- Building it ---

func build_candle(i: int) -> void:
	var part := PuzzlePart.make(PROMPTS[marks[i]], Vector3(0.3, 0.44, 0.2))
	part.name = "Candle%d" % (i + 1)
	part.hint_area = "Her prayer book lies on the one bench that still stands. It tells you the order."
	add_child(part)
	part.global_position = stands[i] + Vector3(0, 0.14, 0)
	part.used.connect(light_candle.bind(i))
	candles.append(part)
	var model := Node3D.new()
	model.position.y = -0.14
	model.scale = Vector3.ONE * 1.25
	part.add_child(model)
	RitualCandle.build(model, marks[i])
	var flame := Node3D.new()
	flame.position = Vector3(0, 0.207, 0)
	flame.visible = false
	model.add_child(flame)
	var drop := SphereMesh.new()
	drop.radius = 0.011
	drop.height = 0.055
	drop.radial_segments = 8
	drop.rings = 4
	DiaryBook.add(flame, drop, Vector3.ZERO, FLAME).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var glow := OmniLight3D.new()
	glow.light_color = Color(1, 0.55, 0.25)
	glow.light_energy = 0.28
	glow.omni_range = 2.6
	flame.add_child(glow)
	flames.append(flame)


# A stone drawer in the front of the altar, with the seal in it.
func build_drawer() -> void:
	add_child(drawer)
	drawer.global_position = altar_front
	DiaryBook.box(drawer, Vector3(0.62, 0.34, 0.05), Vector3(0, 0, 0.0), STONE)
	DiaryBook.box(drawer, Vector3(0.56, 0.03, 0.42), Vector3(0, -0.14, -0.23), STONE)
	for side: float in [-1.0, 1.0]:
		DiaryBook.box(drawer, Vector3(0.04, 0.16, 0.42), Vector3(side * 0.27, -0.07, -0.23), STONE)
	# The dark hole it comes out of (just in front of the solid altar).
	var hole := DiaryBook.box(self, Vector3(0.56, 0.3, 0.012), Vector3.ZERO, DARK)
	hole.global_position = altar_front + Vector3(0, 0, -0.006)
	seal.reparent.call_deferred(drawer, false)
	seal.position = Vector3(0, -0.1, -0.2)
