# footsteps.gd
# Plays a footstep sound every time the player's foot lands (the player
# script fires its "footstep" signal once per head-bob wave).
# The sound depends on what you're standing on: gravel, grass,
# stone, wood or water.
# Crouching is quiet, sprinting is loud.
extends Node

# Each surface has a few recordings; we pick a random one every step,
# and change the pitch a tiny bit, so it never sounds like a loop.
const SOUNDS := {
	"grass": ["grass_1", "grass_2", "grass_3", "grass_4", "grass_5", "grass_6"],
	"gravel": ["gravel_1", "gravel_2", "gravel_3", "gravel_4"],
	"stone": ["stone_1", "stone_2", "stone_3", "stone_4", "stone_5", "stone_6"],
	"wood": ["wood_1", "wood_2", "wood_3", "wood_4", "wood_5", "wood_6"],
	"water": ["water_1", "water_2", "water_3", "water_4", "water_5", "water_6"],
}
const FOLDER := "res://assets/audio/sfx/footsteps/"

@export var walk_volume_db: float = -14.0
@export var sprint_volume_db: float = -8.0
@export var crouch_volume_db: float = -26.0
# Some recordings are louder than others, so each surface gets a nudge.
@export var surface_volume_db := {"grass": 0.0, "gravel": 1.0, "stone": -2.0, "wood": -1.0, "water": 3.0}

var player: CharacterBody3D
var audio: AudioStreamPlayer
var streams := {}          # surface name -> list of loaded sounds
var last_sound: AudioStream


func _ready() -> void:
	player = get_parent()
	player.footstep.connect(_on_footstep)
	# AudioStreamPlayer (not 3D): our own feet are always right under us.
	audio = AudioStreamPlayer.new()
	audio.bus = "World"
	add_child(audio)
	for surface in SOUNDS:
		streams[surface] = []
		for file_name in SOUNDS[surface]:
			streams[surface].append(load(FOLDER + file_name + ".ogg"))


func _on_footstep() -> void:
	var surface := find_surface()
	# Pick a random sound, but never the same one twice in a row.
	var choices: Array = streams[surface]
	var sound: AudioStream = choices.pick_random()
	if sound == last_sound and choices.size() > 1:
		sound = choices.pick_random()
	last_sound = sound

	var volume := walk_volume_db
	if player.is_crouching:
		volume = crouch_volume_db
	elif player.is_sprinting:
		volume = sprint_volume_db
	audio.stream = sound
	audio.volume_db = volume + surface_volume_db.get(surface, 0.0)
	audio.pitch_scale = randf_range(0.9, 1.1)
	audio.play()


func find_surface() -> String:
	return surface_under(player)


## Looks straight down from someone's feet to see what they're standing on.
## New concept: a STATIC function belongs to the script itself, not to one
## node, so the ghost's sounds can use it too (ghost_sounds.gd).
static func surface_under(walker: CollisionObject3D) -> String:
	# A ray query asks the physics engine "what does this line hit first?"
	var from := walker.global_position + Vector3.UP * 0.3
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 1.0)
	query.exclude = [walker.get_rid()]
	var hit := walker.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return "grass"

	# 0) Standing in water? Every water surface and puddle is in the group
	#    "water". If the floor here is lower than the water, you splash.
	for water: MeshInstance3D in walker.get_tree().get_nodes_in_group("water"):
		var spot := water.to_local(hit.position)
		var box := water.get_aabb()
		if hit.position.y < water.global_position.y - 0.003 and hit.position.y > water.global_position.y - 2.0 \
				and spot.x > box.position.x and spot.x < box.end.x and spot.z > box.position.z and spot.z < box.end.z:
			return "water"

	# 1) A floor can say what it's made of: a "surface" value in its
	#    Metadata (bottom of the Inspector), e.g. the porch says "wood".
	#    We check the thing we hit and a few of its parents.
	var node: Node = hit.collider
	for i in 4:
		if node == null:
			break
		if node.has_meta("surface"):
			return node.get_meta("surface")
		node = node.get_parent()

	# 2) Otherwise ask the level's SurfaceMap (driveway gravel, courtyard
	#    stone). Anything else outdoors is grass and leaves.
	var surface_map := walker.get_tree().get_first_node_in_group("surface_map")
	if surface_map:
		return surface_map.surface_at(hit.position)
	return "grass"
