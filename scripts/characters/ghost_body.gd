# ghost_body.gd
# The ghost's BODY: her 3D model plus her animations. (Her brain, the AI
# that decides when to stalk or hunt, comes in Milestone 4 and will simply
# call play("walk"), play("scream") and so on.)
#
# Her files: ghost_model.scn (the model, textures inside) and
# ghost_animations.res (all her moves in one AnimationLibrary). They are
# plain Godot files, so Godot loads them directly with no importing.
# The original .glb/.fbx downloads sit in source/, which has a .gdignore
# file so Godot skips that folder.
#
# New concept: RETARGETING. Her model and the Mixamo animations were made
# with different skeletons (different bone names). A BoneMap renamed both
# skeletons to Godot's standard humanoid bone names ("Hips", "Head"...),
# so any humanoid animation can play on her.
extends Node3D

# All her animations (idle, walk, run, scream, attack, crawl) in one file.
const ANIMATIONS_FILE := "res://assets/characters/ghost/ghost_animations.res"
# These loop forever; the others play once.
const LOOPING := ["idle", "walk", "crawl", "run"]

@export var start_animation: String = "idle"

@onready var model: Node3D = $Model
var anim_player: AnimationPlayer


func _ready() -> void:
	anim_player = model.find_children("*", "AnimationPlayer", true, false)[0]
	make_matte()
	load_animations()
	play(start_animation)


# Play one of her animations by name, blending smoothly from the last one.
# speed: 1.0 = normal, 2.0 = twice as fast.
func play(anim_name: String, blend_seconds: float = 0.25, speed: float = 1.0) -> void:
	anim_player.play("ghost/" + anim_name, blend_seconds, speed)


# The model file came with a built-in glow and a shiny, plastic look.
# Make it matte and unlit, so she only shows up in your flashlight.
func make_matte() -> void:
	for mesh_instance in model.find_children("*", "MeshInstance3D", true, false):
		var mi := mesh_instance as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(i).duplicate() as BaseMaterial3D
			mat.emission_enabled = false
			mat.roughness = 0.85
			mat.metallic_specular = 0.3
			mi.set_surface_override_material(i, mat)


# Load her animation library and add it to her AnimationPlayer as "ghost".
func load_animations() -> void:
	# duplicate(true) gives this ghost her own copy, so changing it below
	# never touches the file on disk.
	var library: AnimationLibrary = load(ANIMATIONS_FILE).duplicate(true)
	for anim_name in library.get_animation_list():
		var anim := library.get_animation(anim_name)
		if anim_name != "run":
			keep_in_place(anim)
		anim.loop_mode = Animation.LOOP_LINEAR if anim_name in LOOPING else Animation.LOOP_NONE
	anim_player.add_animation_library("ghost", library)


# Mixamo walks move the hips forward, so on every loop she'd jump back to
# the start. Her AI will move her instead, so keep the hips in place
# (only up/down movement stays).
func keep_in_place(anim: Animation) -> void:
	for t in anim.get_track_count():
		if anim.track_get_type(t) == Animation.TYPE_POSITION_3D and str(anim.track_get_path(t)).ends_with(":Hips"):
			var first: Vector3 = anim.track_get_key_value(t, 0)
			for k in anim.track_get_key_count(t):
				var p: Vector3 = anim.track_get_key_value(t, k)
				anim.track_set_key_value(t, k, Vector3(first.x, p.y, first.z))
