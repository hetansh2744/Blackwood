# merge_meshes.gd
# Speeds up the game by gluing many small meshes into a few big ones.
#
# Why: the graphics card pays a cost for every separate object it draws
# (a "draw call"). The Conservatory's frame is hundreds of small iron bars,
# so that's hundreds of draw calls. Merged, all bars that share a material
# become ONE mesh, so ONE draw call, and it looks exactly the same.
#
# How to use: attach this script to a Node3D. When the level starts, every
# MeshInstance3D below it is merged by material. The originals stay in the
# scene file, so you can still see and edit them in the Godot editor.
#
# Skipped (left alone): meshes in a group (e.g. "mansion_lights", which a
# scare switches on and off), meshes with children, and meshes with no
# material_override.
extends Node3D

## Leave on. Turn off to compare the frame rate before/after merging.
@export var merge_on_start: bool = true


func _ready() -> void:
	if merge_on_start:
		merge()


func merge() -> void:
	# 1. Collect the meshes, sorted into one list per material.
	var by_material := {}   # material -> Array of MeshInstance3D
	for node in find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null or mi.material_override == null:
			continue
		if mi.get_groups().size() > 0 or mi.get_child_count() > 0 or mi.get_script() != null:
			continue
		if not mi.visible:
			continue
		if not by_material.has(mi.material_override):
			by_material[mi.material_override] = []
		by_material[mi.material_override].append(mi)

	# 2. For each material, copy every mesh into one SurfaceTool, moved to
	#    where it sits relative to this node, then make one new MeshInstance3D.
	for material in by_material:
		var list: Array = by_material[material]
		if list.size() < 2:
			continue   # nothing to gain
		var tool := SurfaceTool.new()
		var casts_shadow := false
		for mi in list:
			var to_here: Transform3D = global_transform.affine_inverse() * mi.global_transform
			for s in mi.mesh.get_surface_count():
				tool.append_from(mi.mesh, s, to_here)
			if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				casts_shadow = true
			mi.queue_free()   # the original isn't needed while playing
		var merged := MeshInstance3D.new()
		merged.name = "Merged"
		merged.mesh = tool.commit()
		merged.material_override = material
		if not casts_shadow:
			merged.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(merged)
