extends GutTest

const DORM: PackedScene = preload("res://scenes/room/dorm_room.tscn")

var dorm: Node3D
var echoes: Node3D
var player: CharacterBody3D


func before_each() -> void:
	GameState.reset()
	GameState.chapter = GameState.Chapter.LONELINESS
	dorm = add_child_autofree(DORM.instantiate())
	await wait_physics_frames(4)
	echoes = dorm.get_node("Echoes")
	echoes.set_physics_process(false)
	player = dorm.get_node("%Player")
	player.set_physics_process(false)


func after_each() -> void:
	GameState.reset()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _stand(echo: PlaceEcho, away: float) -> void:
	var spot: Vector3 = echoes._source(echo)
	var middle: float = dorm.get_node("Block").to_global(Vector3(0, 0, -9.5)).z
	player.global_position = Vector3(spot.x - signf(echo.spot.x) * away, spot.y - 1.15, middle)


func test_every_floor_keeps_a_memory_of_its_own() -> void:
	var sounds: Array[AudioStream] = []
	var story: Array[Vector3] = []
	for spots: Array in dorm.get_node("LockedRooms").config.open.values():
		story.append_array(spots)
	for echo: PlaceEcho in echoes.echoes:
		assert_false(echo.sound in sounds, "one sound, one place")
		sounds.append(echo.sound)
		assert_false(Vector3(echo.spot.x, echo.storey, echo.spot.y) in story, "a locked room")
	assert_eq(sounds.size(), 10)


func test_it_is_heard_from_afar_and_breaks_off_at_the_door() -> void:
	for echo: PlaceEcho in echoes.echoes.slice(1):
		_stand(echo, 9.0)
		echoes._physics_process(0.1)
		echoes._physics_process(4.0)
		assert_true(echoes._voice.playing, "floor %d" % echo.storey)
		_stand(echo, 0.3)
		echoes._physics_process(0.1)
		assert_false(echoes._voice.playing)
		_stand(echo, 9.0)
		echoes._physics_process(0.1)
		echoes._physics_process(4.0)
		assert_false(echoes._voice.playing, "never again")


func test_one_step_too_many_only_after_a_long_walk() -> void:
	var follower: AudioStreamPlayer3D = player.get_node("Follower")
	follower.set_physics_process(false)
	player.set_physics_process(true)
	follower._rest = 0.0
	follower._walked = 3.0
	follower._physics_process(0.1)
	assert_eq(follower.count, 0)
	follower._walked = 20.0
	follower._physics_process(0.1)
	assert_eq(follower.count, 1)
	follower._walked = 20.0
	follower._physics_process(0.1)
	assert_eq(follower.count, 1, "not twice in a row")
