extends GutTest

const DORM: PackedScene = preload("res://scenes/room/dorm_room.tscn")
const HALF_PAST: float = 12780.0


func after_each() -> void:
	GameState.reset()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func test_clock_ticks_once_and_bed_four_changes_unseen() -> void:
	GameState.chapter = GameState.Chapter.LONELINESS
	GameState.fallen_pillars = 1
	var dorm: Node3D = add_child_autofree(DORM.instantiate())
	await wait_physics_frames(3)
	var signs: Node3D = dorm.get_node("Signs")
	assert_true(signs.visible)
	assert_true(signs.get_node("Bed/Dent").visible)
	assert_false(signs.get_node("Bed/Pillow").visible)
	assert_false(signs.get_node("Bed/Cover").visible)
	var player: CharacterBody3D = dorm.get_node("%Player")
	player.position = Vector3(0.6, 0, -2.6)
	player.rotation.y = 0.4
	await wait_physics_frames(3)
	assert_eq(signs.clock.seconds, HALF_PAST)
	GameState.finish_chapter(GameState.Chapter.LONELINESS)
	GameState.confirm_pillar_fall(2)
	await wait_seconds(0.6)
	assert_eq(signs.clock.seconds, HALF_PAST + 120.0, "it tries to go on")
	assert_false(signs.get_node("Bed/Cover").visible, "never in view")
	player.rotation.y = PI
	await wait_physics_frames(4)
	assert_true(signs.get_node("Bed/Cover").visible)
	await wait_seconds(1.4)
	assert_eq(signs.clock.seconds, HALF_PAST, "03:33 again")
