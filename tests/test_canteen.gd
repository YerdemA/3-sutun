extends GutTest

const Canteen = preload("res://scripts/loneliness/canteen.gd")
const DORM: PackedScene = preload("res://scenes/room/dorm_room.tscn")
const LAID: int = 4

var dorm: Node3D
var player: CharacterBody3D


func before_each() -> void:
	GameState.reset()
	GameState.chapter = GameState.Chapter.LONELINESS


func after_each() -> void:
	GameState.reset()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _enter() -> Canteen:
	dorm = add_child_autofree(DORM.instantiate())
	await wait_physics_frames(4)
	player = dorm.get_node("%Player")
	player.set_physics_process(false)
	return dorm.get_node("CanteenWay").canteen


func test_one_place_is_laid_and_the_door_stands_open_to_the_player() -> void:
	var canteen: Canteen = await _enter()
	var door: Node3D = dorm.get_node("Block").nearest_door(1, Vector3(20.54, 0, -11))
	assert_false(door.locked)
	assert_eq(canteen.down.count(true), 1)
	assert_true(canteen.down[LAID])
	assert_true(canteen.trays[LAID].visible)
	assert_not_null(canteen.find_child("page_2", true, false))


func test_places_fill_only_where_nobody_looks() -> void:
	var canteen: Canteen = await _enter()
	player.global_position = canteen.to_global(Vector3(-3.3, 0.02, 0.4))
	player.global_rotation.y = 0.0
	await wait_physics_frames(2)
	GameState.traces.collect(&"page_2")
	for step: int in 10:
		canteen._process(0.1)
	var camera: Camera3D = player.get_node("Camera3D")
	assert_gt(canteen.down.count(true), 12, "behind the player")
	for index: int in canteen.chairs.size():
		if not canteen.down[index]:
			continue
		var spot: Vector3 = canteen.to_global(canteen._middle(index))
		assert_true(index == LAID or not camera.is_position_in_frustum(spot))
	player.global_rotation.y = PI
	player.global_position = canteen.to_global(Vector3(4.4, 0.02, 0.5))
	await wait_physics_frames(2)
	for step: int in 10:
		canteen._process(0.1)
	player.global_rotation.y = -PI / 2.0
	await wait_physics_frames(2)
	for step: int in 10:
		canteen._process(0.1)
	assert_false(false in canteen.down, "every place")


func test_a_saved_game_finds_the_full_cafeteria_and_the_end_of_the_chapter_shuts_it() -> void:
	GameState.traces.collect(&"page_2")
	var canteen: Canteen = await _enter()
	assert_false(false in canteen.down)
	GameState.chapter = GameState.Chapter.LONGING
	GameState.chapter_changed.emit(GameState.chapter)
	await wait_physics_frames(3)
	assert_null(dorm.get_node("CanteenWay").canteen)
	assert_true(dorm.get_node("Block").nearest_door(1, Vector3(20.54, 0, -11)).locked)
