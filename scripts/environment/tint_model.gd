# tint_model.gd
# Darkens a downloaded model so it suits the house, e.g. a white painted
# chair becomes dark stained wood. Put it on the model's root node.
# It works on copies of the model's materials, so the originals don't change.
extends Node3D

@export var tint: Color = Color(0.35, 0.25, 0.19)

# One tinted copy per material, shared by every chair (saves memory).
static var copies: Dictionary = {}


func _ready() -> void:
	for node in find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var original := mi.mesh.surface_get_material(i) as BaseMaterial3D
			if original == null:
				continue
			var key := str(original.get_rid().get_id()) + tint.to_html()
			if not copies.has(key):
				var copy: BaseMaterial3D = original.duplicate()
				copy.albedo_color = original.albedo_color * tint
				copies[key] = copy
			mi.set_surface_override_material(i, copies[key])
