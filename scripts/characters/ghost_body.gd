# ghost_body.gd
# The ghost's BODY: her 3D model plus her animations. (Her brain, the AI
# that decides when to stalk or hunt, comes in Milestone 4 and will simply
# call play("walk"), play("scream") and so on.)
#
# New concept: RETARGETING. Her model and the Mixamo animations were made
# with different skeletons (different bone names). In each file's Import
# settings, a BoneMap renames both skeletons to Godot's standard humanoid
# bone names ("Hips", "Head", "LeftUpperArm"...), so any humanoid
# animation can play on her. The bone maps are ghost_bone_map.tres and
# animations/mixamo_bone_map.tres.
extends Node3D

# Every animation she knows: name -> file it comes from.
const ANIMATION_FILES := {
	"idle": "res://assets/characters/ghost/animations/zombie_idle.fbx",
	"walk": "res://assets/characters/ghost/animations/mutant_walking.fbx",
	"scream": "res://assets/characters/ghost/animations/zombie_scream.fbx",
	"attack": "res://assets/characters/ghost/animations/zombie_attack.fbx",
	"crawl": "res://assets/characters/ghost/animations/zombie_crawl.fbx",
}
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
func play(anim_name: String, blend_seconds: float = 0.25) -> void:
	anim_player.play("ghost/" + anim_name, blend_seconds)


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


# Copy the animations out of the Mixamo files into one library called
# "ghost" on her AnimationPlayer. (Her own file's fast run is added too.)
func load_animations() -> void:
	var library := AnimationLibrary.new()
	for anim_name in ANIMATION_FILES:
		var source: Node = load(ANIMATION_FILES[anim_name]).instantiate()
		var source_player: AnimationPlayer = source.find_children("*", "AnimationPlayer", true, false)[0]
		var anim: Animation = source_player.get_animation("mixamo_com").duplicate()
		source.free()
		keep_in_place(anim)
		library.add_animation(anim_name, anim)
	var run: Animation = anim_player.get_animation(anim_player.get_animation_list()[0]).duplicate()
	library.add_animation("run", run)
	for anim_name in library.get_animation_list():
		var a := library.get_animation(anim_name)
		a.loop_mode = Animation.LOOP_LINEAR if anim_name in LOOPING else Animation.LOOP_NONE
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
