# interactable.gd
# The base for EVERY usable object in the game: batteries, keys, notes,
# doors, wardrobes... Each of those scripts "extends Interactable" and
# only has to fill in what happens when you press E.
#
# New concept: class_name gives this script a global name, so other
# scripts can write "extends Interactable" or check "if thing is Interactable".
#
# It extends CollisionObject3D so it works on both StaticBody3D (solid
# things like doors) and Area3D (small things like batteries). The player's
# look-ray needs a collision shape to "see" the object.
class_name Interactable
extends CollisionObject3D

# The text shown on screen when the player looks at this, after "E — ".
@export var prompt_text: String = "Use"

# Turn this off to make the object ignore the player (e.g. a door that's
# jammed until a puzzle is solved).
@export var enabled: bool = true

## Where this is, in words, for the Hard-difficulty hint when the player is
## stuck for 5 minutes, e.g. "Something glinted on top of the woodpile."
## Leave empty for no area hint. (See scripts/hints/hints.gd.)
@export_multiline var hint_area: String = ""


# _enter_tree() runs when the node is added to the scene, before _ready().
# The hint system finds usable objects through this group.
func _enter_tree() -> void:
	add_to_group("interactable")


# The objective events this object helps with, e.g. ["picked:fuse"].
# While one of them is the current objective, the hint system points the
# player here. Scripts override this; most objects return nothing.
func hint_events() -> Array[String]:
	return []


# The player calls this to decide what to show. Scripts can override it
# to change the text, e.g. "Open door" / "Close door".
func get_prompt() -> String:
	return prompt_text


# A name that is unique for this object, used to remember it in the save
# file, e.g. "/root/Main/TestRoom/ClosetDoor". It is the node's PATH: where it
# sits in the scene tree. So don't rename a pickup or door after players
# have save files, or the game will forget it was used.
func save_id() -> String:
	return str(get_path())


# The player calls this when E is pressed while looking at the object.
# Each usable object replaces this with its own behaviour.
func interact(_player: Node) -> void:
	print("Interacted with ", name)
