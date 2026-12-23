extends GutTest

const DORM: PackedScene = preload("res://scenes/room/dorm_room.tscn")


func before_each() -> void:
	GameState.reset()
	GameState.chapter = GameState.Chapter.LONELINESS
	GameState.fallen_pillars = 1


func after_each() -> void:
	GameState.reset()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _open() -> Node3D:
	var dorm: Node3D = add_child_autofree(DORM.instantiate())
	dorm.get_node("%Player").set_physics_process(false)
	await wait_physics_frames(3)
	return dorm


func test_a_lamp_stays_on_over_what_can_be_found() -> void:
	var night: Node = (await _open()).get_node("Night")
	assert_gt(night._kept.size(), 5)
	for lamp: OmniLight3D in night._kept.values():
		assert_true(night.is_lit(lamp))
	var count: int = night._kept.size()
	assert_true(night._kept.has(&"page_4"))
	GameState.traces.collect(&"page_4")
	assert_eq(night._kept.size(), count - 1)


func test_the_washer_runs_until_somebody_comes_in() -> void:
	var dorm: Node3D = await _open()
	var washer: AudioStreamPlayer3D = dorm.get_node("WasherCall")
	assert_true(washer.is_processing())
	dorm.get_node("%Player").global_position = washer._room.to_global(Vector3(0, 0.01, 4))
	washer._process(0.1)
	assert_false(washer.is_processing())


func test_the_washer_is_silent_once_the_scarf_was_found() -> void:
	GameState.traces.collect(&"scarf_1")
	assert_false((await _open()).get_node("WasherCall").is_processing())


func test_every_floor_is_open_after_the_call() -> void:
	GameState.chapter = GameState.Chapter.LONGING
	GameState.fallen_pillars = 2
	GameState.mother_called = true
	var ways: Node = (await _open()).get_node("ClosedWays")
	assert_eq(ways._up.size(), 0)
	assert_eq(ways._down.size(), 0)
