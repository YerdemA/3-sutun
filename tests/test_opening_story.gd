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


func test_the_night_begins_in_the_same_place() -> void:
	var opening: Node3D = await _open(OPENING)
	GameState.begin_story()
	var evening: Node3D = opening.get_node("Evening")
	assert_true(evening.visible, "the friends are home before the player is")
	assert_false(opening.get_node("Night").begun)
	assert_false(opening.get_node("Loneliness/Mirror").visible)
	GameState.fall_asleep()
	evening.asleep.emit()
	await wait_physics_frames(4)
	assert_eq(GameState.chapter, GameState.Chapter.STRESS)
	assert_true(opening.get_node("Night").begun)
	assert_eq(opening.wear, 1.0)
	assert_null(opening.get_node_or_null("Arrival"), "nobody is left in the garden")
	assert_true(opening.get_node("Waking").visible)
	assert_false(evening.visible)
	assert_true(opening.get_node("Stress").calendar.running)
	assert_eq(opening.get_node("ClosedWays").top, opening.get_node("Stress").config.study_floor)
	assert_eq(opening.player.settings.walk_speed, 3.0, "no longer tired")
	assert_null(get_tree().root.get_node_or_null("SceneFade"), "nothing is cut")


func test_a_save_of_the_first_night_skips_the_waking() -> void:
	GameState.begin_story()
	GameState.fall_asleep()
	GameState.came_from = &""
	var dorm: Node3D = await _open(DORM)
	assert_true(dorm.get_node("Night").begun)
	assert_false(dorm.get_node("Waking").visible)


func test_the_evening_goes_by_itself_and_the_head_stays_free() -> void:
	GameState.begin_story()
	var evening: Node3D = (await _open(DORM)).get_node("Evening")
	var player: CharacterBody3D = evening.player
	assert_false(player.is_physics_processing(), "the feet belong to the scene")
	assert_true(player.is_processing_unhandled_input(), "the mouse still turns the head")
	assert_eq(evening.state, evening.State.HOME)


func test_the_wallet_is_put_down_within_reach() -> void:
	GameState.begin_story()
	var evening: Node3D = (await _open(DORM)).get_node("Evening")
	var spot: Vector3 = evening.wallet.position
	var eyes: Vector3 = evening.BENT + Vector3.UP * evening.player.camera.position.y
	assert_lt(eyes.distance_to(spot), 1.2)


func test_the_feet_find_the_way() -> void:
	GameState.begin_story()
	var evening: Node3D = (await _open(DORM)).get_node("Evening")
	var stroll: Node = evening.stroll
	stroll.begin(evening.player, 3.0)
	var goal: Vector3 = evening.to_global(evening.BESIDE_TABLE)
	stroll.to(goal)
	await wait_for_signal(stroll.reached, 4.0)
	var left: Vector3 = goal - evening.player.global_position
	assert_lt(Vector2(left.x, left.z).length(), 0.15)


func test_the_finger_opens_the_garden() -> void:
	var opening: Node3D = await _open(OPENING)
	var reader: Node3D = opening.get_node("Arrival").reader
	assert_false(reader.get_node("Check").disabled)
	assert_eq(reader.hand, "press")
	opening.player.global_position = reader.to_global(Vector3(0.5, 0.05, 1.0))
	reader.interact(opening.player)
	assert_true(reader.get_node("Check").disabled)


## Nobody can help the character on this way, so all of it has to work.
func test_the_way_home_goes_all_the_way_by_itself() -> void:
	var opening: Node3D = await _open(OPENING)
	GameState.begin_story()
	var evening: Node3D = opening.get_node("Evening")
	var player: CharacterBody3D = opening.player
	player.global_position = opening.get_node("Arrival").to_global(Vector3(0, 0.05, 45))
	var steps: int = Engine.max_physics_steps_per_frame
	Engine.time_scale = 5.0
	Engine.max_physics_steps_per_frame = 40
	opening.get_node("Arrival/Homeward").go(player)
	await wait_until(func() -> bool: return evening.state == evening.State.HOME, 200.0)
	Engine.time_scale = 1.0
	Engine.max_physics_steps_per_frame = steps
	assert_eq(evening.state, evening.State.HOME)
	assert_almost_eq(player.global_position.y, evening.global_position.y, 0.2, "on the own floor")
