# flashlight.gd
# The player's flashlight: a cool-white SpotLight3D with real-time shadows.
# Press F (or Y on a controller) to switch it on/off.
#
# The light follows the camera with a tiny delay, so it sways a little
# when you turn, like a torch held in your hand.
#
# Battery: drains while the light is on and flickers when low (under 20%).
# At 0% it doesn't go fully dark: it keeps a weak, dim glow (25%) so the player
# is in danger but never completely stuck. A spare battery or the start of
# a new chapter brings it back to full.
extends Node3D

# Sent when the light is switched on or off (for sounds/HUD later).
signal toggled(is_on: bool)
# Sent when the battery level changes, so the HUD bar can update.
signal battery_changed(value: float, max_value: float)

const CLICK_SOUND := preload("res://assets/audio/sfx/objects/flashlight_click.ogg")

@export_group("Battery")
@export var max_battery: float = 100.0
@export var battery_life_seconds: float = 600.0  # a full battery lasts 10 minutes
@export var low_battery_level: float = 20.0      # flickers below this
@export var dead_glow: float = 0.25              # light strength left when empty (25%)
@export_group("")

@export var follow_speed: float = 14.0   # higher = follows the camera more tightly
@export var hand_offset: Vector3 = Vector3(0.2, -0.2, -0.1)  # right, down, forward of the eye

@onready var light: SpotLight3D = $SpotLight3D

# The camera we follow. The Player scene sets this up through the path below.
@export var follow_target: Node3D

var is_on: bool = true
var battery: float = 100.0
var flicker_timer: float = 0.0
var full_energy: float = 1.0     # the light's normal brightness (read from the scene)
var full_range: float = 1.0


func _ready() -> void:
	# top_level = true means this node ignores its parent's movement, so we
	# can move it ourselves with a slight lag (the "sway").
	top_level = true
	battery = max_battery
	full_energy = light.light_energy
	full_range = light.spot_range
	light.visible = is_on
	# Every new chapter starts with a full battery.
	GameState.chapter_started.connect(func(_chapter): refill())
	if follow_target:
		global_transform = follow_target.global_transform


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("flashlight"):
		WorldSound.play(self, CLICK_SOUND, -12.0)
		set_on(not is_on)


func set_on(value: bool) -> void:
	is_on = value
	light.visible = is_on
	toggled.emit(is_on)


# Called by a battery pickup. Returns false if the battery is still nearly
# full, so the pickup stays where it is for later.
func add_battery(amount: float) -> bool:
	# Don't waste a spare while the battery is still nearly full (90%+):
	# the player can come back for it later.
	if battery >= max_battery * 0.9:
		return false
	battery = min(battery + amount, max_battery)
	_set_brightness(1.0)
	battery_changed.emit(battery, max_battery)
	return true


# Back to 100% (called at the start of every chapter).
func refill() -> void:
	battery = max_battery
	_set_brightness(1.0)
	battery_changed.emit(battery, max_battery)


# 1.0 = normal beam, 0.15 = the weak "dead battery" glow.
func _set_brightness(amount: float) -> void:
	light.light_energy = full_energy * amount
	light.spot_range = full_range * max(amount, 0.4)


func update_battery(delta: float) -> void:
	if not is_on or battery <= 0.0:
		return
	# Explore and Easy difficulty: the battery never runs down.
	if GameState.by_difficulty(true, true, false, false):
		return
	var before := battery
	battery -= (max_battery / battery_life_seconds) * delta
	if before >= low_battery_level and battery < low_battery_level:
		GameState.report("battery:low")   # just dropped below 20%
	if battery <= 0.0:
		battery = 0.0
		light.visible = true
		_set_brightness(dead_glow)
		print("Flashlight battery is empty: only a weak glow left. Find a spare!")
	battery_changed.emit(battery, max_battery)

	# Low battery: flicker at random moments. The lower the battery,
	# the more often it flickers.
	if battery > 0.0 and battery < low_battery_level:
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
