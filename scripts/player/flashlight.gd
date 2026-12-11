# flashlight.gd
# The player's flashlight: a cool-white SpotLight3D with real-time shadows.
# Press F (or Y on a controller) to switch it on/off.
#
# The light follows the camera with a tiny delay, so it sways a little
# when you turn, like a torch held in your hand.
#
# Battery: drains while the light is on, flickers when low (under 20%),
# and the light dies at 0% until you pick up a new battery.
extends Node3D

# Sent when the light is switched on or off (for sounds/HUD later).
signal toggled(is_on: bool)
# Sent when the battery level changes, so the HUD bar can update.
signal battery_changed(value: float, max_value: float)

@export_group("Battery")
@export var max_battery: float = 100.0
@export var battery_life_seconds: float = 600.0  # a full battery lasts 10 minutes
@export var low_battery_level: float = 20.0      # flickers below this
@export_group("")

@export var follow_speed: float = 14.0   # higher = follows the camera more tightly
@export var hand_offset: Vector3 = Vector3(0.2, -0.2, -0.1)  # right, down, forward of the eye

@onready var light: SpotLight3D = $SpotLight3D

# The camera we follow. The Player scene sets this up through the path below.
@export var follow_target: Node3D

var is_on: bool = true
var battery: float = 100.0
var flicker_timer: float = 0.0


func _ready() -> void:
	# top_level = true means this node ignores its parent's movement, so we
	# can move it ourselves with a slight lag (the "sway").
	top_level = true
	battery = max_battery
	light.visible = is_on
	if follow_target:
		global_transform = follow_target.global_transform


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("flashlight"):
		set_on(not is_on)


func set_on(value: bool) -> void:
	# A dead battery can't be switched on (it just clicks).
	if value and battery <= 0.0:
		print("Flashlight battery is dead. Find a battery!")
		return
	is_on = value
	light.visible = is_on
	toggled.emit(is_on)


# Called by a battery pickup. Returns false if the battery is already full,
# so the pickup stays on the floor for later.
func add_battery(amount: float) -> bool:
	if battery >= max_battery:
		return false
	battery = min(battery + amount, max_battery)
	battery_changed.emit(battery, max_battery)
	return true


func update_battery(delta: float) -> void:
	if not is_on:
		return
	battery -= (max_battery / battery_life_seconds) * delta
	if battery <= 0.0:
		battery = 0.0
		set_on(false)
		print("Flashlight died.")
	battery_changed.emit(battery, max_battery)

	# Low battery: flicker at random moments. The lower the battery,
	# the more often it flickers.
	if battery < low_battery_level and is_on:
		flicker_timer -= delta
		if flicker_timer <= 0.0:
			light.visible = randf() > 0.3   # 30% chance to go dark for a moment
			var calm := battery / low_battery_level  # 1.0 at 20%, 0.0 when empty
			flicker_timer = randf_range(0.05, 0.1 + calm * 1.5)
	else:
		light.visible = is_on


func _process(delta: float) -> void:
	update_battery(delta)
	if follow_target == null:
		return
	var target := follow_target.global_transform
	# Position: stick to the hand position right away (no lag, or it would
	# drift away from the player when walking).
	global_position = target.origin + target.basis * hand_offset
	# Rotation: slerp ("spherical lerp") turns smoothly towards the camera's
	# direction, a bit behind it, which gives the hand-held sway.
	var weight: float = clamp(follow_speed * delta, 0.0, 1.0)
	global_basis = global_basis.slerp(target.basis.orthonormalized(), weight).orthonormalized()
