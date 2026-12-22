# objective_tracker.gd
# Works out the CURRENT objective of this level and tells the HUD.
# Put one in each chapter's level scene and give it the chapter's
# objectives file (data/objectives/chapterN.tres).
#
# How objectives get completed: things in the world REPORT EVENTS with
# GameState.report("event"). Each objective waits for one event (and how
# many times it must happen). Events built in so far:
#   picked:<item_id>          picking up an item         e.g. picked:fuse
#   unlocked:<door node name> unlocking a door           e.g. unlocked:FrontDoor
#   tried_locked:<door name>  trying a locked door       e.g. tried_locked:FrontDoor
#   reached:<area node name>  walking into an ObjectiveArea
# Events are counted even before their objective is current, so finding a
# fuse early still counts later.
extends Node

## Sent when the current objective changes. text is "" when all are done.
signal objective_changed(text: String)

@export var chapter: ChapterObjectives

var last_text: String = ""


func _ready() -> void:
	add_to_group("objectives")
	GameState.event_reported.connect(_on_event_reported)
	last_text = get_current_text()


func _on_event_reported(_event: String) -> void:
	refresh()


# Work out the current objective text. If it changed, tell the HUD.
func refresh() -> void:
	var text := get_current_text()
	if text != last_text:
		last_text = text
		objective_changed.emit(text)


# An objective is done when its event has happened enough times, OR when
# any LATER objective is done: the player skipped ahead (e.g. never tried
# the locked front door but went straight for the shed key). Without this,
# a skipped objective would stay "current" forever and the chapter could
# never end. (Fix 22 Dec, found in Hetansh's playtest log.)
func is_done(objective: Objective) -> bool:
	if own_event_done(objective):
		return true
	var later := false
	for other in chapter.objectives:
		if later and own_event_done(other):
			return true
		if other == objective:
			later = true
	return false


func own_event_done(objective: Objective) -> bool:
	return GameState.event_count(objective.complete_on) >= objective.count


## The current objective as the player should read it ("" when all done).
func get_current_text() -> String:
	if chapter == null:
		return ""
	for objective in chapter.objectives:
		if not is_done(objective):
			if objective.count > 1:
				var done := mini(GameState.event_count(objective.complete_on), objective.count)
				return "%s (%d/%d)" % [objective.text, done, objective.count]
			return objective.text
	return ""


## The current objective itself (null when all are done).
func get_current_objective() -> Objective:
	if chapter == null:
		return null
	for objective in chapter.objectives:
		if not is_done(objective):
			return objective
	return null


## True once every objective of this chapter is done.
func all_done() -> bool:
	return chapter != null and get_current_text() == ""
