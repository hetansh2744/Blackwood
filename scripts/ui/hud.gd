# hud.gd
# The on-screen HUD (heads-up display): small stamina and battery bars in
# the bottom-left corner. It listens to the player's signals and updates.
#
# The stamina bar fades out when stamina is full, so the screen stays clean
# and scary; it appears as soon as you start running.
extends CanvasLayer

@onready var stamina_bar: ProgressBar = $Bars/StaminaRow/Bar
@onready var stamina_row: Control = $Bars/StaminaRow
@onready var battery_bar: ProgressBar = $Bars/BatteryRow/Bar


func _ready() -> void:
	# Wait one frame so the player has finished setting itself up.
	await get_tree().process_frame
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return
	player.stamina_changed.connect(_on_stamina_changed)
	var flashlight = player.get_node_or_null("Flashlight")
	if flashlight:
		flashlight.battery_changed.connect(_on_battery_changed)
		_on_battery_changed(flashlight.battery, flashlight.max_battery)


func _on_stamina_changed(value: float, max_value: float) -> void:
	stamina_bar.max_value = max_value
	stamina_bar.value = value
	# Fade the bar out when full, in when used. lerp moves smoothly.
	var target_alpha := 0.0 if value >= max_value else 1.0
	stamina_row.modulate.a = lerp(stamina_row.modulate.a, target_alpha, 0.08)


func _on_battery_changed(value: float, max_value: float) -> void:
	battery_bar.max_value = max_value
	battery_bar.value = value
	# Turn the bar red when the battery is low.
	var low := value < 20.0
	battery_bar.modulate = Color(1, 0.35, 0.3) if low else Color(1, 1, 1)
