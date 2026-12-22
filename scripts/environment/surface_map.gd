# surface_map.gd
# Tells footsteps.gd what the open ground is made of at any spot in a level.
# The driveway is painted into the ground with a black-and-white "path mask"
# picture (white = gravel), so we read the same picture here.
# Round paved areas (like the courtyard) are listed as circles.
extends Node

@export var path_mask: Texture2D
@export var mask_origin := Vector2(-80, -95)   # world X/Z of the picture's top-left
@export var mask_size := Vector2(160, 190)     # metres the picture covers
# Paved circles: x, z = centre, and the third number = radius in metres.
@export var stone_circles: Array[Vector3] = []

var mask_image: Image


func _ready() -> void:
	add_to_group("surface_map")
	if path_mask:
		mask_image = path_mask.get_image()
		# Some import settings squash the picture; this makes it readable.
		if mask_image.is_compressed():
			mask_image.decompress()


func surface_at(world_position: Vector3) -> String:
	var spot := Vector2(world_position.x, world_position.z)
	for circle in stone_circles:
		if spot.distance_to(Vector2(circle.x, circle.y)) < circle.z:
			return "stone"
	if mask_image:
		# Turn the world position into a pixel in the picture.
		var uv := (spot - mask_origin) / mask_size
		var pixel := Vector2i(uv * Vector2(mask_image.get_size()))
		if Rect2i(Vector2i.ZERO, mask_image.get_size()).has_point(pixel):
			if mask_image.get_pixelv(pixel).r > 0.5:
				return "gravel"
	return "grass"
