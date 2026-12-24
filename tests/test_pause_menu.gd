extends GutTest

const DORM: PackedScene = preload("res://scenes/room/dorm_room.tscn")
const OPENING: PackedScene = preload("res://scenes/opening/opening.tscn")


func before_each() -> void:
	SaveSystem.clear()
	GameState.reset()


func after_each() -> void:
	get_tree().paused = false
	SaveSystem.clear()
	GameState.reset()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _open(scene: PackedScene) -> PauseMenu:
	var place: Node3D = add_child_autofree(scene.instantiate())
	await wait_physics_frames(4)
	return place.get_node("PauseMenu")


func _press_escape(menu: PauseMenu) -> void:
	var key: InputEventAction = InputEventAction.new()
	key.action = "ui_cancel"
	key.pressed = true
	menu._input(key)


func test_escape_stops_the_world_and_lets_it_go_on() -> void:
	GameState.chapter = GameState.Chapter.STRESS
	var menu: PauseMenu = await _open(DORM)
	assert_false(menu.visible)
	_press_escape(menu)
	assert_true(menu.visible)
	assert_true(get_tree().paused)
	for id: String in ["Resume", "Save", "Story", "New", "Quit"]:
		assert_true(menu.words.get_node(id).visible, id)
	_press_escape(menu)
	assert_false(menu.visible)
	assert_false(get_tree().paused)


func test_escape_leaves_the_story_page_first() -> void:
	GameState.chapter = GameState.Chapter.STRESS
	var menu: PauseMenu = await _open(DORM)
	menu.open()
	menu.words.get_node("Story").pressed.emit()
	assert_true(menu.page.visible)
	assert_false(menu.sheet.visible)
	_press_escape(menu)
	assert_true(menu.sheet.visible)
	assert_true(get_tree().paused, "back on the sheet, still stopped")
	menu.close()


func test_the_progress_is_saved_from_the_menu() -> void:
	GameState.chapter = GameState.Chapter.STRESS
	var menu: PauseMenu = await _open(DORM)
	GameState.belongings.append(&"page_1")
	assert_false(SaveSystem.has_save())
	menu.open()
	menu.words.get_node("Save").pressed.emit()
	assert_true(SaveSystem.has_save())
	assert_true(menu.get_node("Sheet/Note").visible)
	menu.close()
	GameState.reset()
	assert_true(SaveSystem.load_game())
	assert_true(GameState.has_item(&"page_1"))


func test_a_new_game_is_asked_twice() -> void:
	GameState.chapter = GameState.Chapter.LONELINESS
	GameState.fallen_pillars = 1
	var menu: PauseMenu = await _open(DORM)
	menu.open()
	menu.words.get_node("New").pressed.emit()
	assert_true(menu.is_open, "the first press only asks")
	assert_eq(GameState.chapter, GameState.Chapter.LONELINESS)
	menu.words.get_node("Story").pressed.emit()
	assert_false(menu._is_sure, "asked anew after something else")
	menu.close()


func test_the_world_stays_stopped_until_the_new_game() -> void:
	GameState.chapter = GameState.Chapter.LONELINESS
	GameState.fallen_pillars = 1
	SaveSystem.save_game()
	var menu: PauseMenu = await _open(DORM)
	# A fade that is already there keeps the test runner in its own scene.
	var fade: Node = Node.new()
	fade.name = "SceneFade"
	menu.open()
	get_tree().root.add_child(fade)
	menu.words.get_node("New").pressed.emit()
	menu.words.get_node("New").pressed.emit()
	assert_eq(GameState.came_from, GameState.NEW_GAME)
	assert_eq(GameState.fallen_pillars, 0)
	assert_true(get_tree().paused)
	assert_false(menu.visible)
	assert_true(SaveSystem.has_save(), "the old save stays until the new game reaches a checkpoint")
	fade.free()
	menu.get_parent().free()
	assert_false(get_tree().paused, "the next scene runs")


func test_escape_during_a_fade_opens_the_menu_afterwards() -> void:
	GameState.chapter = GameState.Chapter.STRESS
	var menu: PauseMenu = await _open(DORM)
	var fade: Node = Node.new()
	fade.name = "SceneFade"
	get_tree().root.add_child(fade)
	_press_escape(menu)
	assert_false(menu.is_open)
	fade.free()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_true(menu.is_open)
	menu.close()


func test_a_save_from_the_waking_scene_wakes_up_again() -> void:
	GameState.fall_asleep()
	SaveSystem.save_game()
	GameState.reset()
	assert_true(SaveSystem.load_game())
	assert_eq(GameState.came_from, &"sleep", "without it phone and wallet would be lost")
	GameState.keep(&"phone")
	GameState.came_from = &""
	assert_true(SaveSystem.load_game())
	assert_eq(GameState.came_from, &"")


func test_nothing_can_be_saved_at_the_board() -> void:
	var menu: PauseMenu = await _open(OPENING)
	menu.open()
	assert_false(menu.words.get_node("Save").visible)
	assert_false(menu.words.get_node("New").visible)
	assert_true(menu.words.get_node("Story").visible)
	menu.close()


func test_a_new_game_from_the_menu_skips_the_board() -> void:
	GameState.came_from = GameState.NEW_GAME
	var menu: PauseMenu = await _open(OPENING)
	var arrival: Node3D = menu.get_parent().get_node("Arrival")
	assert_eq(arrival.state, arrival.State.SCENE)
	assert_eq(GameState.chapter, GameState.Chapter.INTRO)
	assert_eq(GameState.came_from, &"")
	assert_false(menu.is_at_board)


func test_no_timer_runs_on_while_the_game_is_stopped() -> void:
	var folders: Array[String] = ["res://scripts"]
	var found: int = 0
	while not folders.is_empty():
		var folder: String = folders.pop_back()
		for inner: String in DirAccess.get_directories_at(folder):
			folders.append(folder.path_join(inner))
		for file: String in DirAccess.get_files_at(folder):
			if file.get_extension() != "gd":
				continue
			for line: String in FileAccess.get_file_as_string(folder.path_join(file)).split("\n"):
				if line.contains("create_timer("):
					found += 1
					assert_true(line.contains(", false)"), "%s: %s" % [file, line.strip_edges()])
	assert_gt(found, 10)
