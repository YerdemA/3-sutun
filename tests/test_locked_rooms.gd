extends GutTest

const DORM: PackedScene = preload("res://scenes/room/dorm_room.tscn")

var dorm: Node3D
var rooms: Node


func before_each() -> void:
	GameState.reset()
	GameState.chapter = GameState.Chapter.LONELINESS
	GameState.fallen_pillars = 1
	dorm = add_child_autofree(DORM.instantiate())
	await wait_physics_frames(4)
	rooms = dorm.get_node("LockedRooms")


func after_each() -> void:
	GameState.reset()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func test_only_the_rooms_of_the_story_open() -> void:
	var open: Array = rooms.doors.filter(func(door: Node3D) -> bool: return not door.locked)
	assert_gt(rooms.doors.size(), 60)
	assert_eq(open.size(), rooms.config.open[GameState.chapter].size())
	for door: Node3D in open:
		assert_true(door.get_parent().has_node("Contents"))


func test_a_locked_door_stays_shut_and_sometimes_answers() -> void:
	var door: Node3D = rooms.doors.filter(func(leaf: Node3D) -> bool: return leaf.locked)[0]
	watch_signals(door)
	door.interact(null)
	assert_signal_emitted(door, "refused")
	assert_false(door.is_open())
	assert_false(rooms.get_node("DoorLight").visible)
	rooms._tries = rooms.config.answers[2] - 1
	door.interact(null)
	assert_true(rooms.get_node("DoorLight").visible, "somebody had light in there")


func test_the_phone_opens_the_way_to_the_scarf() -> void:
	var phone: Node3D = dorm.find_child("PhoneRoom", true, false)
	phone.line_seconds = 0.05
	phone.gap_seconds = 0.05
	assert_true(phone.bath_door.locked)
	assert_true(phone.get_node("Phone/Ring").playing)
	phone.phone.interact(dorm.get_node("%Player"))
	assert_false(phone.get_node("Phone/Ring").playing)
	await wait_for_signal(phone.answered, 20.0)
	assert_true(phone.bath_door.is_open())


func test_hot_water_writes_on_the_mirror() -> void:
	var mirror: Node3D = dorm.find_child("SteamMirror", true, false)
	mirror.fog_seconds = 0.1
	mirror.write_seconds = 0.1
	assert_null(mirror.find_child("writing_3", true, false))
	mirror.tap.interact(dorm.get_node("%Player"))
	await wait_for_signal(mirror.written, 3.0)
	assert_not_null(mirror.get_node("Glass/writing_3"))


func test_the_steps_run_above_and_later_below() -> void:
	var steps: AudioStreamPlayer3D = dorm.find_child("StepsAbove", true, false)
	var block: Node3D = dorm.get_node("Block")
	var player: CharacterBody3D = dorm.get_node("%Player")
	for storey: int in [7, 8]:
		player.global_position = block.levels[storey].to_global(Vector3(0, 0.05, -9.5))
		steps._wait = 0.0
		steps._gone = 0.0
		steps._process(0.1)
		var heard: float = block.to_local(steps.global_position).y
		assert_almost_eq(heard, block.levels[15 - storey].position.y, 0.3)
