# flying_book_scare.gd
# A book shoots off the shelf right in front of you, all the way across the
# aisle. A moment later three more drop, one after the other.
# Marker3D children: "Shelf" = where they come from, "Land" = where the first
# one ends up.
extends ScareZone

const SLAM := preload("res://assets/audio/sfx/scares/book_slam.ogg")
const COVERS: Array[Color] = [Color(0.2, 0.03, 0.03), Color(0.05, 0.08, 0.06), Color(0.16, 0.09, 0.04), Color(0.04, 0.05, 0.09)]

@export var fly_time: float = 0.34

var books: Array[Node3D] = []


func _ready() -> void:
	for i in COVERS.size():
		books.append(build_book(COVERS[i]))
		books[i].visible = false           # until then they are just books on the shelf
	super()


func already_done() -> void:
	for i in books.size():
		books[i].visible = true
		books[i].global_position = landing_place(i)
		books[i].rotation = resting_turn(i)


func scare(player: Node) -> void:
	await throw_book(0, fly_time)
	player.shake(0.012, 0.2)
	await get_tree().create_timer(1.3).timeout
	for i in [1, 2, 3]:
		await throw_book(i, 0.42)
		await get_tree().create_timer(randf_range(0.12, 0.35)).timeout


func throw_book(i: int, seconds: float) -> void:
	var book := books[i]
	var from: Vector3 = $Shelf.global_position + Vector3(0, 0, i * 0.12)
	var to := landing_place(i)
	book.global_position = from
	book.visible = true
	# Sideways at an even speed, down faster and faster: that is how things fall.
	var flight := create_tween().set_parallel()
	flight.tween_property(book, "global_position:x", to.x, seconds)
	flight.tween_property(book, "global_position:z", to.z, seconds)
	flight.tween_property(book, "global_position:y", to.y, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	flight.tween_property(book, "rotation", resting_turn(i), seconds)
	await flight.finished
	play_sound_at(SLAM, to, 5.0 if i == 0 else 0.0, 30.0)
	get_tree().call_group("ghost", "hear_noise", to, 5.0)


func landing_place(i: int) -> Vector3:
	if i == 0:
		return $Land.global_position
	var foot: Vector3 = $Shelf.global_position + ($Land.global_position - $Shelf.global_position) * (0.12 + 0.07 * i)
	return Vector3(foot.x, $Land.global_position.y, foot.z + (i - 2) * 0.33)


func resting_turn(i: int) -> Vector3:
	return Vector3(0, 0.5 + i * 1.9, 0)


func build_book(colour: Color) -> Node3D:
	var book := Node3D.new()
	add_child(book)
	var leather := StandardMaterial3D.new()
	leather.albedo_color = colour
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color(0.4, 0.35, 0.25)
	DiaryBook.box(book, Vector3(0.18, 0.034, 0.25), Vector3.ZERO, paper)
	for side in [-1.0, 1.0]:
		DiaryBook.box(book, Vector3(0.195, 0.006, 0.265), Vector3(0, side * 0.02, 0), leather)
	DiaryBook.box(book, Vector3(0.008, 0.046, 0.265), Vector3(-0.095, 0, 0), leather)
	return book
