# fuse_box.gd
# The Fuse Box in the Caretaker's Shed: Chapter 1's main puzzle.
# Step 2 of Milestone 5: put in the 3 fuses you found and the power comes
# back on (reports "power_restored": the porch lights come on and the
# mansion's front door unlocks).
# Steps 3-4 turn this into the TIMED puzzle from the design doc (opening the
# panel starts a 90-120 s countdown, then a switch puzzle).
extends Interactable

const FUSES := ["fuse_1", "fuse_2", "fuse_3"]


func _ready() -> void:
	if GameState.event_count("power_restored") > 0:
		enabled = false   # already repaired in this save


func hint_events() -> Array[String]:
	return ["power_restored"] if enabled else []


func get_prompt() -> String:
	return "Repair fuse box (%d/3 fuses)" % fuses_carried()


func fuses_carried() -> int:
	var count := 0
	for id in FUSES:
		if GameState.has_item(id):
			count += 1
	return count


func interact(_player: Node) -> void:
	if fuses_carried() < FUSES.size():
		get_tree().call_group("hud", "show_message", "Three of the fuse slots are empty. I need %d more fuses." % (FUSES.size() - fuses_carried()))
		return
	for id in FUSES:
		GameState.remove_item(id)
	enabled = false
	get_tree().call_group("hud", "show_message", "The fuses click in. Somewhere outside, lights flicker on...")
	GameState.report("power_restored")
