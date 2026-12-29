extends GutTest

const DORM: PackedScene = preload("res://scenes/room/dorm_room.tscn")
const Acoustics = preload("res://scripts/atmosphere/acoustics.gd")
const GroundTable = preload("res://scripts/atmosphere/ground_table.gd")
const TABLE: GroundTable = preload("res://data/ground.tres")

var dorm: Node3D
var player: CharacterBody3D
var steps: Node


func before_each() -> void:
	GameState.reset()
	GameState.chapter = GameState.Chapter.STRESS
	dorm = add_child_autofree(DORM.instantiate())
	await wait_physics_frames(4)
	player = dorm.player
	steps = player.get_node("Footsteps")


func after_each() -> void:
	GameState.reset()
	GameSettings.is_head_moving = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## `at` on a floor of the building.
func _stand(storey: int, at: Vector2) -> void:
	var level: Node3D = dorm.get_node("Block").levels[storey]
	player.global_position = level.to_global(Vector3(at.x, 0.05, at.y))
	await wait_physics_frames(12)


func test_every_place_has_its_own_echo() -> void:
	var air: Node = dorm.get_node("Acoustics")
	assert_eq(air.place, &"room")
	for spot: Array in [
		[2, Vector2(9.0, -9.5), &"corridor"],
		[2, Vector2(11.5, -15.0), &"stairs"],
		[0, Vector2(9.0, -9.5), &"basement"],
		[0, Vector2(9.0, -14.0), &"basement"],
	]:
		await _stand(spot[0], spot[1])
		assert_eq(air.place, spot[2], str(spot))
	var looks: Array = TABLE.looks.values()
	for look: Vector3 in looks:
		assert_eq(looks.count(look), 1, "no two places sound the same")


func test_every_echo_of_the_table_is_known() -> void:
	for echo: StringName in TABLE.echoes.values() + TABLE.region_echoes.values():
		assert_has(TABLE.looks, echo)


func test_sounds_of_the_world_go_through_the_echo() -> void:
	assert_eq(dorm.get_node("Night/Click").bus, Acoustics.BUS)
	assert_eq(steps.bus, Acoustics.BUS)
	var late: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	dorm.add_child(late)
	assert_eq(late.bus, Acoustics.BUS)
	for index: int in AudioServer.bus_count:
		var goal: int = AudioServer.get_bus_index(AudioServer.get_bus_send(index))
		assert_true(index == 0 or goal < index, "a bus can only lead to the left")


func test_floors_answer_the_shoe_differently() -> void:
	await _stand(2, Vector2(9.0, -9.5))
	assert_eq(steps._steps_here(), steps.steps)
	await _stand(0, Vector2(9.0, -9.5))
	assert_eq(steps._steps_here(), steps.concrete_steps)
	await _stand(0, Vector2(12.0, -5.0))
	assert_eq(steps._steps_here(), steps.wet_steps, "the laundry")
	await _stand(1, Vector2(10.5, 0.0))
	assert_eq(steps._steps_here(), steps.carpet_steps, "the runner in the entrance")
	player.global_position = dorm.get_node("Interior").to_global(Vector3(-0.9, 0.05, 2.2))
	await wait_physics_frames(12)
	assert_eq(steps._steps_here(), steps.wet_steps, "the own bathroom")


func test_the_head_moves_only_if_it_may() -> void:
	var gait: Node = player.get_node("Gait")
	var eyes: Vector3 = player.camera.position
	gait.set_process(false)
	steps.set_physics_process(false)
	for may: bool in [true, false]:
		GameSettings.is_head_moving = may
		var lowest: float = 0.0
		for index: int in 90:
			steps.phase = fposmod(index / 30.0, 1.0) + 0.001
			gait._process(1.0 / 60.0)
			lowest = minf(lowest, player.camera.v_offset)
		assert_eq(lowest < -0.01, may)
		steps.phase = 0.0
		for index: int in 60:
			gait._process(1.0 / 60.0)
		assert_eq(player.camera.v_offset, 0.0)
	assert_eq(player.camera.position, eyes, "the scenes measure from here")


func test_the_breath_grows_short_on_a_long_way() -> void:
	var gait: Node = player.get_node("Gait")
	gait.set_process(false)
	steps.set_physics_process(false)
	steps.phase = 0.5
	gait._process(gait.config.tire_seconds)
	assert_eq(gait.effort, 1.0)
	steps.phase = 0.0
	gait._process(gait.config.rest_seconds)
	assert_eq(gait.effort, 0.0)


func test_a_held_body_does_not_walk_on() -> void:
	player.velocity = -player.global_basis.z * 2.0
	player.move_and_slide()
	player.set_held(true)
	await wait_physics_frames(10)
	assert_eq(steps.phase, 0.0)


func test_a_place_that_is_gone_leaves_its_echo() -> void:
	var air: Node = dorm.get_node("Acoustics")
	steps.set_physics_process(false)
	var floor_of_before: StaticBody3D = StaticBody3D.new()
	steps.ground = floor_of_before
	floor_of_before.free()
	air._physics_process(0.1)
	assert_eq(air.place, &"room")
