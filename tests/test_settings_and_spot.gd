extends GutTest

const DORM: PackedScene = preload("res://scenes/room/dorm_room.tscn")
const BOARD: PackedScene = preload("res://scenes/opening/menu_board.tscn")
const OPENING: PackedScene = preload("res://scenes/opening/opening.tscn")
const CREDITS: PackedScene = preload("res://scenes/story/credits.tscn")


func before_each() -> void:
	GameState.reset()


func after_each() -> void:
	get_tree().paused = false
	GameState.reset()
	GameSettings.volume = 1.0
	GameSettings.mouse = 1.0
	GameSettings.brightness = 1.0
	GameSettings.is_head_moving = true
	GameSettings.has_finished = false
	GameSettings.apply_volume()
	if FileAccess.file_exists(GameSettings.path):
		DirAccess.remove_absolute(GameSettings.path)


func _open_dorm(chapter: GameState.Chapter) -> Node3D:
	GameState.chapter = chapter
	GameState.fallen_pillars = maxi(chapter - 1, 0)
	var dorm: Node3D = add_child_autofree(DORM.instantiate())
	await wait_physics_frames(6)
	return dorm


func test_settings_come_back_after_a_restart() -> void:
	GameSettings.volume = 0.35
	GameSettings.mouse = 1.6
	GameSettings.save()
	GameSettings.volume = 1.0
	GameSettings.mouse = 1.0
	GameSettings.read()
	assert_almost_eq(GameSettings.volume, 0.35, 0.001)
	assert_almost_eq(GameSettings.mouse, 1.6, 0.001)


func test_a_broken_settings_file_changes_nothing() -> void:
	var file: ConfigFile = ConfigFile.new()
	file.set_value("player", "volume", "loud")
	file.set_value("player", "mouse", 900.0)
	file.save(GameSettings.path)
	GameSettings.read()
	assert_eq(GameSettings.volume, 1.0)
	assert_eq(GameSettings.mouse, 2.0, "never faster than the slider allows")


func test_the_settings_sheet_changes_sound_and_mouse() -> void:
	var dorm: Node3D = await _open_dorm(GameState.Chapter.STRESS)
	var menu: PauseMenu = dorm.get_node("PauseMenu")
	menu.open()
	menu.words.get_node("Settings").pressed.emit()
	assert_true(menu.settings.visible)
	assert_false(menu.words.visible)
	menu.settings.get_node("Volume/Slider").value = 0.5
	menu.settings.get_node("Mouse/Slider").value = 2.0
	assert_almost_eq(AudioServer.get_bus_volume_db(0), linear_to_db(0.5), 0.01)
	assert_eq(GameSettings.mouse, 2.0)
	var key: InputEventAction = InputEventAction.new()
	key.action = "ui_cancel"
	key.pressed = true
	menu._input(key)
	assert_true(menu.words.visible, "Esc leads back to the sheet first")
	assert_true(FileAccess.file_exists(GameSettings.path))
	menu.close()


func test_a_save_goes_on_in_the_corridor_where_it_was_made() -> void:
	GameState.spot.assign([3, 6.0, -9.5, 1.0])
	var dorm: Node3D = await _open_dorm(GameState.Chapter.STRESS)
	var block: Node3D = dorm.get_node("Block")
	var at: Vector3 = block.levels[3].to_local(dorm.player.global_position)
	assert_lt(at.distance_to(Vector3(6.0, 0.0, -9.5)), 0.2)
	dorm.get_node("LastSpot").remember()
	assert_eq(int(GameState.spot[0]), 3)
	assert_almost_eq(GameState.spot[1], 6.0, 0.1)


func test_a_closed_floor_leads_back_to_the_own_room() -> void:
	GameState.spot.assign([9, 6.0, -9.5, 0.0])
	var dorm: Node3D = await _open_dorm(GameState.Chapter.STRESS)
	assert_lt(dorm.player.global_position.distance_to(Vector3(0.45, 0, 0.68)), 1.0)
	dorm.get_node("LastSpot").remember()
	assert_true(GameState.spot.is_empty(), "the own room needs no spot")


func test_other_places_keep_the_last_corridor() -> void:
	var dorm: Node3D = await _open_dorm(GameState.Chapter.STRESS)
	GameState.spot.assign([4, 2.0, -9.0, 0.0])
	dorm.player.global_position = Vector3(1600.0, 0.0, -20.0)
	dorm.get_node("LastSpot").remember()
	assert_eq(GameState.spot, [4.0, 2.0, -9.0, 0.0] as Array[float])


func test_the_spot_survives_the_save_and_a_broken_one_does_not() -> void:
	GameState.chapter = GameState.Chapter.STRESS
	GameState.keep(&"phone")
	GameState.spot.assign([3, 6.0, -9.5, 1.0])
	SaveSystem.save_game()
	GameState.reset()
	assert_true(GameState.spot.is_empty())
	assert_true(SaveSystem.load_game())
	assert_eq(GameState.spot, [3.0, 6.0, -9.5, 1.0] as Array[float])
	var data: Dictionary = GameState.to_save()
	data["spot"] = [3.0, "x", 1.0, 0.0]
	assert_true(GameState.from_save(data))
	assert_true(GameState.spot.is_empty())
	SaveSystem.clear()


func test_a_finished_chapter_goes_on_in_the_own_room() -> void:
	GameState.chapter = GameState.Chapter.STRESS
	GameState.spot.assign([4, 2.0, -9.0, 0.0])
	assert_true(GameState.finish_chapter(GameState.Chapter.STRESS))
	assert_true(GameState.spot.is_empty())


func test_the_credits_wait_for_a_new_key() -> void:
	var credits: Control = add_child_autofree(CREDITS.instantiate())
	var fade: Node = Node.new()
	fade.name = "SceneFade"
	get_tree().root.add_child(fade)
	var key: InputEventKey = InputEventKey.new()
	key.keycode = KEY_SPACE
	key.pressed = true
	credits._input(key)
	assert_false(credits.is_over, "not in the first moment")
	credits.seconds = 5.0
	credits._input(key)
	assert_false(credits.is_over, "the page still fades in")
	fade.free()
	credits._input(key)
	assert_true(credits.is_over)
	get_tree().root.get_node("SceneFade").free()


func test_light_and_head_are_set_on_the_sheet_and_kept() -> void:
	var dorm: Node3D = await _open_dorm(GameState.Chapter.STRESS)
	var menu: PauseMenu = dorm.get_node("PauseMenu")
	menu.open()
	menu.words.get_node("Settings").pressed.emit()
	menu.settings.get_node("Light/Slider").value = 1.4
	menu.settings.get_node("Head/Box").pressed.emit()
	assert_almost_eq(
		float(GameSettings.PICTURE.get_shader_parameter("brightness")), 1.4, 0.001, "it is seen"
	)
	assert_false(GameSettings.is_head_moving)
	menu.close()
	GameSettings.save()
	GameSettings.brightness = 1.0
	GameSettings.is_head_moving = true
	GameSettings.read()
	assert_almost_eq(GameSettings.brightness, 1.4, 0.001)
	assert_false(GameSettings.is_head_moving)


func test_the_photograph_at_the_gate_lets_in_light() -> void:
	var board: Node3D = add_child_autofree(BOARD.instantiate())
	var photo: Node = board.get_node("LightNote/Touch")
	var seen: Array[float] = []
	for touch: int in photo.STEPS.size():
		photo.interact(null)
		seen.append(GameSettings.brightness)
	seen.sort()
	assert_eq(seen, photo.STEPS, "every step once, then from the start")


func test_a_red_thread_hangs_at_the_gate_after_the_end() -> void:
	for finished: bool in [false, true]:
		GameSettings.has_finished = finished
		var start: Node3D = OPENING.instantiate()
		add_child(start)
		await wait_physics_frames(2)
		assert_eq(start.get_node("Arrival/MenuBoard/RedThread").visible, finished)
		start.free()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
