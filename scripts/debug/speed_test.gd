# speed_test.gd
# TEMPORARY tool (debug runs only): finds out what makes the game slow.
# Stand still somewhere slow and press B. It switches one effect off at a time
# for a moment, measures the FPS, puts everything back, and shows a list.
# The list is also written to user://playtest_log.txt.
#
# "GPU" is the time the graphics chip needs for the 3D picture, "CPU" the time the
# processor needs to prepare it. 60 FPS means a whole frame in under 16.7 ms.
extends CanvasLayer

const SETTLE := 0.6      # seconds to wait after a switch...
const MEASURE := 1.5     # ...and to measure

var label := Label.new()
var running := false


func _ready() -> void:
	if not OS.is_debug_build():
		queue_free()
		return
	layer = 50
	label.position = Vector2(28, 70)
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.visible = false
	add_child(label)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_B:
		if running:
			return
		if label.visible:
			label.visible = false      # second press: hide the list
		else:
			run()


func run() -> void:
	running = true
	label.visible = true
	label.text = "Speed test: stand still for about 20 seconds..."
	var screen := get_viewport()
	var world: WorldEnvironment = get_tree().current_scene.get_node("WorldEnvironment")
	var env := world.environment
	RenderingServer.viewport_set_measure_render_time(screen.get_viewport_rid(), true)
	# VSync makes the picture wait for the monitor. Off, or we'd never see more than 60.
	var vsync := DisplayServer.window_get_vsync_mode()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)

	var lamps: Array[Light3D] = []        # lamps that throw shadows right now
	for light: Light3D in get_tree().current_scene.find_children("*", "Light3D", true, false):
		if light.shadow_enabled and light.is_visible_in_tree():
			lamps.append(light)

	var quality: String = ["Low", "Medium", "High"][Settings.quality]
	var lines: Array[String] = ["SPEED TEST  %s, window %d x %d  (B hides this)" % [quality, get_window().size.x, get_window().size.y]]
	lines.append(await measure("Everything on"))

	var fog := env.volumetric_fog_enabled
	env.volumetric_fog_enabled = false
	lines.append(await measure("No fog"))
	env.volumetric_fog_enabled = fog

	var ssao := env.ssao_enabled
	env.ssao_enabled = not ssao        # Medium has it off, so there we try it ON
	lines.append(await measure("No corner shadows (SSAO)" if ssao else "WITH corner shadows (SSAO)"))
	env.ssao_enabled = ssao

	var glow := env.glow_enabled
	env.glow_enabled = false
	lines.append(await measure("No glow"))
	env.glow_enabled = glow

	for light in lamps:
		light.shadow_enabled = false
	lines.append(await measure("No lamp shadows (%d lamps)" % lamps.size()))
	for light in lamps:
		light.visible = false
	lines.append(await measure("None of those lamps at all"))
	for light in lamps:
		light.visible = true
		light.shadow_enabled = true

	# Chapter 4: the water draws the whole room a second time (water_mirror.gd).
	var mirrors := get_tree().get_nodes_in_group("water_mirror").filter(func(m): return m.room.is_visible_in_tree())
	if not mirrors.is_empty():
		for mirror in mirrors:
			mirror.switch_off()
		lines.append(await measure("No water mirror"))
		for mirror in mirrors:
			mirror.set_process(true)

		# And without the water itself: its shader looks at the picture behind it.
		for mirror in mirrors:
			mirror.water.visible = false
		lines.append(await measure("No water at all"))
		for mirror in mirrors:
			mirror.water.visible = true

	# The same objects without any light on them: what does lighting cost?
	screen.debug_draw = Viewport.DEBUG_DRAW_UNSHADED
	lines.append(await measure("Flat colours, no lighting"))
	screen.debug_draw = Viewport.DEBUG_DRAW_DISABLED

	# Only what is within 3 m of you: what do all the objects cost?
	var camera := screen.get_camera_3d()
	var far := camera.far
	camera.far = 3.0
	lines.append(await measure("Only things close by"))
	camera.far = far

	var scale_now := screen.scaling_3d_scale
	screen.scaling_3d_scale = 0.5
	lines.append(await measure("Half size picture"))
	screen.scaling_3d_scale = scale_now

	screen.disable_3d = true
	lines.append(await measure("No 3D at all"))
	screen.disable_3d = false
	# Should match the first line. If not, something else was going on: test again.
	lines.append(await measure("Everything on, again"))

	DisplayServer.window_set_vsync_mode(vsync)
	RenderingServer.viewport_set_measure_render_time(screen.get_viewport_rid(), false)
	label.text = "\n".join(lines)
	print(label.text)
	var debug_keys := get_tree().current_scene.get_node_or_null("DebugKeys")
	if debug_keys != null:
		for line in lines:
			debug_keys.log_line(line)
	running = false


# Waits a moment, then counts frames. await = "come back here when it's done".
func measure(what: String) -> String:
	label.text = "Speed test: stand still...\n" + what
	await get_tree().create_timer(SETTLE).timeout
	var rid := get_viewport().get_viewport_rid()
	var start := Time.get_ticks_usec()
	var frames := 0
	var gpu := 0.0
	var cpu := 0.0
	while Time.get_ticks_usec() - start < MEASURE * 1000000.0:
		await get_tree().process_frame
		frames += 1
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid)
	var seconds := (Time.get_ticks_usec() - start) / 1000000.0
	return "%s:  %d FPS   (GPU %.1f ms, CPU %.1f ms)" % [what, roundi(frames / seconds), gpu / frames, cpu / frames]
