# hud.gd
# The on-screen HUD (heads-up display): small stamina and battery bars in
# the bottom-left corner, plus how many spare batteries are hidden in this
# area and how many you've found. It listens to signals and updates.
#
# The stamina bar fades out when stamina is full, so the screen stays clean
# and scary; it appears as soon as you start running.
extends CanvasLayer

@onready var stamina_bar: ProgressBar = $Bars/StaminaRow/Bar
@onready var stamina_row: Control = $Bars/StaminaRow
@onready var battery_bar: ProgressBar = $Bars/BatteryRow/Bar
@onready var sanity_bar: ProgressBar = $Bars/SanityRow/Bar
@onready var objective_label: Label = $Objective
var objective_tween: Tween
@onready var spares_label: Label = $Bars/SparesLabel
@onready var crosshair: Control = $Crosshair
@onready var prompt_label: Label = $Prompt
@onready var message_label: Label = $Message
@onready var inventory_label: Label = $Inventory
@onready var examine_panel: Control = $ExaminePanel
@onready var examine_title: Label = $ExaminePanel/VBox/Title
@onready var examine_text: Label = $ExaminePanel/VBox/Text
@onready var note_paper: Control = $NotePaper
@onready var note_title: Label = $NotePaper/Margin/VBox/Title
@onready var note_body: Label = $NotePaper/Margin/VBox/Body
@onready var hiding_label: Label = $HidingLabel

var message_timer: float = 0.0

var spares_total: int = 0
var spares_found: int = 0


func _ready() -> void:
	# Other scripts reach the HUD with get_tree().call_group("hud", ...).
	add_to_group("hud")
	prompt_label.text = ""
	message_label.text = ""
	examine_panel.visible = false
	note_paper.visible = false
	hiding_label.visible = false
	GameState.inventory_changed.connect(_update_inventory)
	_update_inventory()
	# Wait one frame so the player has finished setting itself up.
	await get_tree().process_frame
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return
	player.stamina_changed.connect(_on_stamina_changed)
	player.interaction_prompt_changed.connect(_on_prompt_changed)
	player.examine_started.connect(_on_examine_started)
	player.examine_ended.connect(_on_examine_ended)
	player.note_opened.connect(_on_note_opened)
	player.note_closed.connect(_on_note_closed)
	player.hiding_changed.connect(_on_hiding_changed)

	# Count the spare batteries hidden in this area (level/chapter).
	var pickups := get_tree().get_nodes_in_group("battery_pickup")
	spares_total = pickups.size()
	for pickup in pickups:
		if GameState.is_done(pickup.save_id()):
			spares_found += 1   # picked up before the save was loaded
		else:
			pickup.picked_up.connect(_on_spare_found)
	_update_spares_label()
	# The current objective (top-left), from the level's ObjectiveTracker.
	var tracker := get_tree().get_first_node_in_group("objectives")
	if tracker:
		tracker.objective_changed.connect(_on_objective_changed)
		show_objective(tracker.get_current_text(), false)

	var sanity = player.get_node_or_null("Sanity")
	if sanity:
		sanity.sanity_changed.connect(_on_sanity_changed)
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


func _on_objective_changed(text: String) -> void:
	show_objective(text, true)


# Show the objective. When it's new, it fades in bright, then settles to a
# dimmer level so it doesn't spoil the darkness.
func show_objective(text: String, is_new: bool) -> void:
	objective_label.text = text
	if objective_tween:
		objective_tween.kill()
	if text == "":
		objective_label.modulate.a = 0.0
		return
	if not is_new:
		objective_label.modulate.a = 0.55
		return
	objective_label.modulate.a = 0.0
	objective_tween = create_tween()
	objective_tween.tween_property(objective_label, "modulate:a", 1.0, 0.8)
	objective_tween.tween_interval(5.0)
	objective_tween.tween_property(objective_label, "modulate:a", 0.55, 2.0)


func _on_sanity_changed(value: float, max_value: float) -> void:
	sanity_bar.max_value = max_value
	sanity_bar.value = value
	# The bar flickers when sanity is low.
	var low := value < max_value * 0.3
	sanity_bar.modulate.a = randf_range(0.4, 1.0) if low else 1.0


func _on_battery_changed(value: float, max_value: float) -> void:
	battery_bar.max_value = max_value
	battery_bar.value = value
	# Turn the bar red when the battery is low.
	var low := value < 20.0
	battery_bar.modulate = Color(1, 0.35, 0.3) if low else Color(1, 1, 1)


func _on_spare_found() -> void:
	spares_found += 1
	_update_spares_label()


func _update_spares_label() -> void:
	spares_label.text = "SPARE BATTERIES  %d / %d" % [spares_found, spares_total]
	spares_label.visible = spares_total > 0


# Show "E — Pick up spare battery" under the dot, and make the dot brighter,
# while looking at something usable.
func _on_prompt_changed(text: String) -> void:
	prompt_label.text = ("E — " + text) if text != "" else ""
	crosshair.modulate.a = 1.0 if text != "" else 0.35


# A short message in the middle-bottom of the screen that fades after a
# few seconds, e.g. "It's locked."
func show_message(text: String, seconds: float = 2.5) -> void:
	message_label.text = text
	message_label.modulate.a = 1.0
	message_timer = seconds


func _process(delta: float) -> void:
	if message_timer > 0.0:
		message_timer -= delta
		if message_timer <= 0.5:
			message_label.modulate.a = max(message_timer / 0.5, 0.0)  # fade out


# A small list of carried items in the bottom-right corner.
func _update_inventory() -> void:
	var names: Array[String] = []
	for item in GameState.inventory:
		names.append(item["name"])
	inventory_label.text = "\n".join(names)


func _on_examine_started(item_name: String, description: String) -> void:
	examine_title.text = item_name
	examine_text.text = description
	# Some things you keep (Memory Relics), others you put back.
	var object: Node = get_tree().get_first_node_in_group("player").examining
	var keep: bool = object != null and object.keeps_it()
	$ExaminePanel/VBox/Hint.text = "Move the mouse to turn it  •  E to %s" % ("keep it" if keep else "put it back")
	examine_panel.visible = true
	crosshair.visible = false


func _on_examine_ended() -> void:
	examine_panel.visible = false
	crosshair.visible = true


func _on_note_opened(title: String, body: String) -> void:
	note_title.text = title
	note_body.text = body
	note_paper.visible = true
	_fit_note_to_window()
	crosshair.visible = false


# A long letter can be taller than a small window (like the one on itch.io).
# Shrink the whole sheet just enough that it always fits.
func _fit_note_to_window() -> void:
	note_paper.scale = Vector2.ONE
	note_paper.size = Vector2(520, 600)     # forget the last note's size...
	await get_tree().process_frame          # ...and wait for the text to be laid out
	note_paper.size = Vector2(520, 600)     # it stays taller by itself if the text needs it
	var window := get_viewport().get_visible_rect().size
	var fit := minf(1.0, (window.y - 24.0) / note_paper.size.y)
	note_paper.pivot_offset = note_paper.size / 2.0   # shrink towards the middle
	note_paper.scale = Vector2(fit, fit)
	note_paper.position = (window - note_paper.size) / 2.0


func _on_note_closed() -> void:
	note_paper.visible = false
	crosshair.visible = true


func _on_hiding_changed(is_hidden: bool) -> void:
	hiding_label.visible = is_hidden
	crosshair.visible = not is_hidden
