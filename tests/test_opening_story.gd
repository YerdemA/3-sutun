extends GutTest

const OPENING: PackedScene = preload("res://scenes/opening/opening.tscn")
const DORM: PackedScene = preload("res://scenes/room/dorm_room.tscn")


func before_each() -> void:
	SaveSystem.clear()
	GameState.reset()


func after_each() -> void:
	SaveSystem.clear()
	GameState.reset()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _open(scene: PackedScene) -> Node3D:
	var place: Node3D = add_child_autofree(scene.instantiate())
	await wait_physics_frames(4)
	return place


func test_the_game_starts_at_the_board() -> void:
	assert_eq(ProjectSettings.get_setting("application/run/main_scene"), OPENING.resource_path)


func test_every_paper_can_be_touched_from_the_gate() -> void:
	SaveSystem.save_game()
	var arrival: Node3D = (await _open(OPENING)).get_node("Arrival")
	var player: CharacterBody3D = arrival.player
	assert_true(player.rooted)
	for id: StringName in [&"continue", &"new", &"quit"]:
		player.camera.look_at(arrival.papers[id].global_position)
		assert_eq(player._looked_at(), arrival.papers[id], id)
	player.camera.look_at(arrival.papers[&"title"].global_position)
	assert_null(player._looked_at(), "the title is only read")


func test_continue_needs_a_save() -> void:
	var arrival: Node3D = (await _open(OPENING)).get_node("Arrival")
	assert_false(arrival.get_node("MenuBoard/PaperContinue").visible)
	arrival.player.camera.look_at(arrival.papers[&"continue"].global_position)
	assert_null(arrival.player._looked_at())


func test_the_way_home_looks_as_well_kept_as_the_evening() -> void:
	var opening: Node3D = await _open(OPENING)
	assert_eq(opening.wear, opening.morning_wear)


func test_a_save_that_makes_no_sense_is_not_offered() -> void:
	GameState.fallen_pillars = 3
	SaveSystem.save_game()
	assert_false(SaveSystem.has_save())


func test_a_cleared_save_cannot_be_continued() -> void:
	SaveSystem.save_game()
	assert_true(SaveSystem.has_save())
	SaveSystem.clear()
	assert_false(SaveSystem.has_save())
	SaveSystem.clear()


func test_the_story_begins_on_the_evening_before() -> void:
	GameState.fallen_pillars = 2
	GameState.begin_story()
	assert_eq(GameState.chapter, GameState.Chapter.INTRO)
	assert_eq(GameState.fallen_pillars, 0)
	var dorm: Node3D = await _open(DORM)
	assert_true(dorm.get_node("Evening").visible)
	assert_false(dorm.get_node("Night").begun)
	assert_false(dorm.get_node("Waking").visible)


func test_the_waking_plays_only_after_the_evening() -> void:
	GameState.begin_story()
	GameState.fall_asleep()
	assert_eq(GameState.chapter, GameState.Chapter.STRESS)
	var dorm: Node3D = await _open(DORM)
	assert_true(dorm.get_node("Night").begun)
	assert_true(dorm.get_node("Waking").visible)
	assert_false(dorm.get_node("Evening").visible)
	assert_eq(GameState.came_from, &"", "coming back later does not play it again")
