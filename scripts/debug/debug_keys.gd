# debug_keys.gd
# TEMPORARY testing keys. They only work in debug runs (when you press Play
# in the editor), never in the exported game, because of OS.is_debug_build().
#
#   N = go to the next chapter (pretend we finished one)
#   1 / 2 / 3 = jump straight to the start of that chapter
#   4 = Chapter 3 with the Library already solved (you hold the Bedroom key)
#   5 = the same, with the Bedroom and Study solved too (read the paper in the
#       desk drawer, then turn the portraits)
#   7 = Chapter 4
#   8 = the same, but you already have the three valve wheels
#   9 = the same, but the long hall is drained and you have the chapel key
#   0 = the same, but you stand in the chapel with all five candles
#   - = the same, but the altar is open: take the seal and run (key next to 0)
#   R = pretend we found a Memory Relic
#   K = save the game
#   L = load the game (and reload the level, so picked-up things vanish)
#   P = print the current progress
#   F4 = show/hide what the ghost is thinking (a label above her head)
#   H = make the ghost start a hunt right now
#   G = make the ghost appear behind you ("behind you" scare)
#       (was J, which now opens the journal)
#   X = switch the ghost OFF / back ON (for testing objectives in peace)
#   B = speed test: what makes the game slow here? (speed_test.gd)
#   T = start a 20-second test timer (pocket watch); press again to stop it
#
# PLAYTEST LOG: in debug runs, every game event (picking things up, doors,
# hunts, deaths...) is written with the play time to user://playtest_log.txt
# (Godot: Project > Open User Data Folder). Send it to Claude after a run.
extends Node

# If a chapter has no level yet, the jump keys go here.
const UNFINISHED := "res://scenes/levels/chapter5_attic.tscn"
const LOG_PATH := "user://playtest_log.txt"


func _ready() -> void:
	if not OS.is_debug_build():
		return
	add_child(preload("res://scripts/debug/speed_test.gd").new())
	log_line("--- level loaded: chapter %d, %s, caught %d times so far" % [
		GameState.current_chapter, GameState.difficulty_name(), GameState.times_caught])
	GameState.event_reported.connect(log_line)
	# Hunts aren't game events, so listen to the ghost too.
	await get_tree().process_frame
	var ghost := get_tree().get_first_node_in_group("ghost")
	if ghost != null:
		ghost.hunt_started.connect(func(): log_line("HUNT started: %s" % ghost.hunt_reason))
		ghost.lurk_started.connect(log_line.bind("ghost appeared behind you"))
		ghost.visit_started.connect(log_line.bind("ghost drifts over to you"))


func log_line(text: String) -> void:
	# READ_WRITE keeps what's already in the file; seek_end() adds to the end.
	var file := FileAccess.open(LOG_PATH, FileAccess.READ_WRITE)
	if file == null:
		file = FileAccess.open(LOG_PATH, FileAccess.WRITE)   # first time: create it
	if file == null:
		return
	file.seek_end()
	var seconds := int(GameState.play_time_seconds)
	file.store_line("%d:%02d  %s" % [floori(seconds / 60.0), seconds % 60, text])


# Start a chapter fresh, keeping the difficulty.
func jump_to_chapter(chapter: int) -> void:
	var difficulty := GameState.difficulty
	GameState.reset()
	GameState.difficulty = difficulty
	GameState.current_chapter = chapter
	GameState.remember_chapter_start()
	# Say which difficulty this is, because on Explore there is no ghost.
	# (This node goes away with the old level, so the tree waits for us.)
	var tree := get_tree()
	tree.change_scene_to_file(GameState.CHAPTER_LEVELS.get(chapter, UNFINISHED))
	var text := "Test: Chapter %d on %s" % [chapter, GameState.difficulty_name()]
	if difficulty == GameState.Difficulty.EXPLORE:
		text += ". There is NO ghost on Explore! Start a New Game on another difficulty first."
	tree.create_timer(1.0).timeout.connect(func(): tree.call_group("hud", "show_message", text, 6.0))


# Chapter 3, but with everything up to the Bedroom key done already.
func jump_past_library() -> void:
	jump_to_chapter(3)      # (the level itself loads a moment later)
	for i in 2:
		GameState.report("explored:upper_floor")
	for diary in ["Ring", "Cradle", "Cap", "Candle"]:
		GameState.mark_done("/root/Chapter3/Items/Diary" + diary)
		GameState.report("picked:diary")
	GameState.mark_done("/root/Chapter3/House/Library/DiaryShelf")
	GameState.report("alcove_open")
	GameState.mark_done("/root/Chapter3/Items/BedroomKey")
	GameState.add_item("bedroom_key", "Bedroom Key")
	GameState.report("picked:bedroom_key")
	GameState.remember_chapter_start()      # being caught brings you back to here


# The Bedroom is done too, and you hold the key to the iron gate.
func skip_bedroom() -> void:
	GameState.remove_item("bedroom_key")
	for thing in ["Doors/BedroomDoor", "Doors/BedroomBalconyDoor", "Items/GateKey", "House/MasterBedroom/FlowerLock"]:
		GameState.mark_done("/root/Chapter3/" + thing)
	GameState.add_item("gate_key", "Iron Gate Key")
	for event in ["unlocked:BedroomDoor", "picked:gate_key"]:
		GameState.report(event)
	GameState.remember_chapter_start()


# Everything up to the open drawer in the Study.
func skip_lullaby_and_study() -> void:
	GameState.remove_item("gate_key")
	for thing in ["Doors/EastGate", "Doors/StudyDoor", "Items/MusicPage1", "Items/MusicPage2", "Items/MusicPage3",
			"Items/StudyKey", "House/MusicRoom/LullabyPiano", "House/PrivateStudy/LetterDrawer"]:
		GameState.mark_done("/root/Chapter3/" + thing)
	for event in ["unlocked:EastGate", "picked:music_page", "picked:music_page", "picked:music_page", "lullaby_played",
			"picked:study_key", "unlocked:StudyDoor", "unlocked:LetterDrawer"]:
		GameState.report(event)
	GameState.remember_chapter_start()


# Chapter 4 with the three valve wheels in your pocket.
func jump_past_wheels() -> void:
	jump_to_chapter(4)
	GameState.report("read:ch4_valves")
	for spokes in [3, 4, 5]:
		GameState.mark_done("/root/Chapter4/Items/Wheel%d" % spokes)
		GameState.add_item("valve_wheel_%d" % spokes, "Valve Wheel, %d Spokes" % spokes)
		GameState.report("picked:valve_wheel")
	GameState.remember_chapter_start()


# Chapter 4 with the long hall drained and the chapel key in your pocket.
func jump_to_chapel() -> void:
	jump_past_wheels()
	for spokes in [3, 4, 5]:
		GameState.remove_item("valve_wheel_%d" % spokes)
		GameState.report("wheel_placed")
	for thing in ["Items/BoilerValves", "Flood", "Items/ChapelKey"]:
		GameState.mark_done("/root/Chapter4/" + thing)
	GameState.add_item("chapel_key", "Chapel Key")
	GameState.report("hall_drained")
	GameState.report("picked:chapel_key")
	GameState.remember_chapter_start()


# Chapter 4, standing in the chapel with all five candles in your pocket.
func jump_to_ritual() -> void:
	var tree := get_tree()
	jump_to_chapel()
	for thing in ["Doors/ChapelDoor", "Items/CandleTooth", "Items/CandleHair", "Items/CandleFeather", "Items/CandleThread", "Items/CandleBlood"]:
		GameState.mark_done("/root/Chapter4/" + thing)
	GameState.remove_item("chapel_key")
	GameState.report("unlocked:ChapelDoor")
	GameState.report("read:ch4_candles")
	for mark in ["tooth", "hair", "feather", "thread", "blood"]:
		GameState.add_item("candle_" + mark, RitualCandle.NAMES[mark])
		GameState.report("picked:ritual_candle")
	GameState.remember_chapter_start()
	await tree.create_timer(0.4).timeout
	tree.get_first_node_in_group("player").global_position = Vector3(0.6, 0.05, -58.5)


# Chapter 4, the altar is open: take the seal and run.
func jump_to_escape() -> void:
	jump_to_ritual()
	for mark in ["tooth", "hair", "feather", "thread", "blood"]:
		GameState.remove_item("candle_" + mark)
	GameState.mark_done("/root/Chapter4/Ritual:placed")
	GameState.mark_done("/root/Chapter4/Ritual")
	GameState.report("candles_placed")
	GameState.report("altar_open")
	GameState.remember_chapter_start()


func _unhandled_input(event: InputEvent) -> void:
	if not OS.is_debug_build():
		return
	# Only react to a key being pressed down (not held or released).
	if not (event is InputEventKey and event.pressed and not event.echo):
		return

	match event.physical_keycode:
		KEY_N:
			GameState.completed_chapters.append(GameState.current_chapter)
			GameState.current_chapter += 1
			print("Debug: now on chapter ", GameState.current_chapter)
		KEY_1, KEY_2, KEY_3:
			jump_to_chapter(event.physical_keycode - KEY_0)
		KEY_4:
			jump_past_library()
		KEY_5:
			jump_past_library()
			skip_bedroom()
			skip_lullaby_and_study()
		KEY_6:
			jump_past_library()
			skip_bedroom()
		KEY_7:
			jump_to_chapter(4)
		KEY_8:
			jump_past_wheels()
		KEY_9:
			jump_to_chapel()
		KEY_0:
			jump_to_ritual()
		KEY_MINUS:                        # the key next to 0
			jump_to_escape()
		KEY_EQUAL:                        # the key next to -
			jump_to_chapter(5)
		KEY_R:
			GameState.relics_found.append("test_relic_%d" % (GameState.relics_found.size() + 1))
			print("Debug: relics found ", GameState.relics_found.size(), "/", GameState.TOTAL_RELICS)
		KEY_K:
			SaveSystem.save_game()
		KEY_L:
			if SaveSystem.load_game():
				# Rebuild the level from scratch so it matches the save:
				# keys you had picked up are gone, unlocked doors stay unlocked.
				get_tree().reload_current_scene()
		KEY_P:
			print("Debug: progress ", GameState.to_dict())
		KEY_F4:
			# call_group() calls a function on every node in a group.
			get_tree().call_group("ghost", "toggle_debug")
		KEY_H:
			get_tree().call_group("ghost", "start_hunt")
		KEY_G:
			get_tree().call_group("ghost", "start_lurk")
		KEY_X:
			get_tree().call_group("ghost", "toggle_switched_off")
		KEY_T:
			var watch = get_tree().get_first_node_in_group("task_timer")
			if watch == null:
				return
			if watch.is_running():
				watch.cancel_task()
			else:
				watch.start_task("Test timer", 20.0)
