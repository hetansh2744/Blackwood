# augustas_body.gd
# Augusta herself, dead in the middle of the circle.
#
# It is the ghost's own model, laid down and frozen into one mesh that can't
# move (augusta_body.res), so it costs far less than a second ghost would.
# Her skin and dress are borrowed from the ghost's file when the level starts,
# made duller and paler, because this one has been dead for a while.
# (Colours above 1 make a dark picture brighter.)
extends MeshInstance3D

const GHOST_MODEL := preload("res://assets/characters/ghost/ghost_model.scn")


func _ready() -> void:
	var ghost := GHOST_MODEL.instantiate()
	var model: MeshInstance3D = ghost.find_children("*", "MeshInstance3D", true, false)[0]
	var skin: BaseMaterial3D = model.mesh.surface_get_material(0).duplicate()
	ghost.free()
	skin.emission_enabled = false
	skin.roughness = 0.8
	skin.metallic_specular = 0.3
	skin.albedo_color = Color(1.5, 1.45, 1.35)
	material_override = skin
