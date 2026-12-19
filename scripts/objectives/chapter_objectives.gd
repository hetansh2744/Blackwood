# chapter_objectives.gd
# The ordered list of objectives for one chapter. Saved as a .tres file in
# data/objectives/ (e.g. chapter1.tres) and edited in the Inspector.
class_name ChapterObjectives
extends Resource

@export var chapter_title: String = ""
@export var objectives: Array[Objective] = []
