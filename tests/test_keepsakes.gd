extends GutTest

const Keepsake = preload("res://scripts/atmosphere/keepsake.gd")
const DORM: PackedScene = preload("res://scenes/room/dorm_room.tscn")
const LINES: DialogueResource = preload("res://dialogue/findings.dialogue")

var dorm: Node3D
var player: CharacterBody3D
var things: Array[Keepsake]


func before_each() -> void:
	GameState.reset()
	GameState.chapter = GameState.Chapter.LONELINESS
	dorm = add_child_autofree(DORM.instantiate())
	await wait_physics_frames(4)
	player = dorm.get_node("%Player")
	player.set_physics_process(false)
	things = dorm.get_node("Keepsakes").things


func after_each() -> void:
	GameState.reset()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func test_every_upper_floor_keeps_one_thing_beside_the_door_of_its_sound() -> void:
	var floors: Array[int] = []
	for thing: Keepsake in things:
		floors.append(thing.storey)
		assert_true(thing.visible)
		assert_not_null(thing.sound)
		var lamp: OmniLight3D = dorm.get_node("Night")._kept.get(StringName(thing.name))
		assert_true(lamp != null and lamp.visible, "%s is lit" % thing.name)
		assert_true("keep_%d" % thing.storey in LINES.get_cues())
		for echo: PlaceEcho in dorm.get_node("Echoes").echoes:
			if echo.storey == thing.storey:
				assert_lt(absf(echo.spot.x - thing.position.x), 1.6)
	assert_eq(floors, [2, 3, 4, 5, 6, 7, 8, 9, 10] as Array[int])


func test_a_thing_can_be_reached_and_is_thought_about_once() -> void:
	var thing: Keepsake = things[0]
	assert_false(thing.touched)
	thing.interact(player)
	assert_true(thing.touched)
	assert_true(thing._voice.playing)


func test_the_ball_rolls_away_and_is_back_when_nobody_looks() -> void:
	var ball: Keepsake = dorm.get_node("Keepsakes").things[4]
	var home: Vector3 = ball.position
	player.global_position = ball.global_position + Vector3(1.2, 0, 0.6)
	ball.interact(player)
	await wait_physics_frames(30)
	assert_gt(ball.position.distance_to(home), 0.2)
	player.global_position = ball.get_parent().to_global(home + Vector3(8, 0, 1))
	player.global_rotation.y = -PI / 2.0
	ball._physics_process(5.0)
	assert_true(ball.came_back)
	assert_almost_eq(ball.position.distance_to(home), 0.0, 0.01)


func test_the_morning_finds_tidy_corridors() -> void:
	GameState.chapter = GameState.Chapter.ENDING
	GameState.chapter_changed.emit(GameState.chapter)
	for thing: Keepsake in things:
		assert_false(thing.visible)
