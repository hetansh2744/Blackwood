# objective.gd
# ONE objective, e.g. "Collect the fuses (0/3)".
#
# New concept: a custom RESOURCE. A Resource is a bundle of data that Godot
# can save as a .tres file and show in the Inspector. Making our own
# (class_name Objective) means each chapter's objectives can be typed in
# and edited in the Inspector, with no code.
class_name Objective
extends Resource

## What the player sees, e.g. "Collect the fuses".
@export var text: String = ""
## The game EVENT that completes it, e.g. "picked:fuse". Events come from
## GameState.report(): see the list in objective_tracker.gd.
@export var complete_on: String = ""
## How many times the event must happen (3 for "collect 3 fuses").
@export var count: int = 1
