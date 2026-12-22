extends GutTest

const RESIDENCE: PackedScene = preload("res://scenes/exterior/courtyard.tscn")
const Player = preload("res://scripts/room/player.gd")
const Door = preload("res://scripts/room/hinged_door.gd")

var residence: Node3D
var player: Player


func before_each() -> void:
	residence = RESIDENCE.instantiate()
	add_child_autofree(residence)
	player = residence.get_node("%Player")
	await get_tree().physics_frame


func test_check_in_and_cross_both_sensor_entries() -> void:
	_walk_to(0, 39.4)
	assert_true(_blocked(Vector3.FORWARD * 3))
	player.camera.look_at(Vector3(.86, 1.3, 38))
	player.call("_try_door")
	await get_tree().physics_frame
	_walk_to(0, 6.8)
	_walk_to(-10.5, 6.8)
	await _walk_flight(2.0, 1.2)
	await wait_seconds(.6)
	_walk_to(-10.5, -6.2)
	await wait_seconds(.6)
	assert_true(_blocked(Vector3.BACK * 8))
	_walk_to(-10.5, -9.5)
	_walk_to(10.5, -9.5)
	await wait_seconds(.6)
	_walk_to(10.5, -1)
	await wait_seconds(.6)
	_walk_to(10.5, 2)
	await _walk_flight(6.8, 0)


func test_stairs_to_room_and_down_to_basement() -> void:
	player.position = Vector3(-11.5, 1.21, -16)
	await get_tree().physics_frame
	await _walk_flight(-21, 3.0)
	_walk_to(-13.3, -21)
	await _walk_flight(-16, 4.8)
	_walk_to(-13.3, -9.5)
	_walk_to(-1.74, -9.5)
	await _use_door(residence.get_node("Interior/HallDoor"))
	_walk_to(-1.74, -14)
	_walk_to(-1.74, -9.5)
	_walk_to(13.3, -9.5)
	_walk_to(13.3, -16)
	for height: float in [1.2, -2.4]:
		await _walk_flight(-21, height + 1.8)
		_walk_to(11.5, -21)
		await _walk_flight(-16, height)
		_walk_to(13.3, -16)
	_walk_to(13.3, -9.5)
	_walk_to(10.5, -9.5)
	_walk_to(10.5, -4)


func test_lift_panel_and_threshold() -> void:
	player.position = Vector3(-8.4, 1.21, -12.5)
	await get_tree().physics_frame
	player.camera.look_at(Vector3(-7, 2.6, -12.5))
	assert_true(_blocked(Vector3.RIGHT * 2))
	player.call("_try_door")
	await wait_seconds(.7)
	_walk_to(-6.82, -12.5)
	player.call("_try_door")
	await wait_seconds(.1)
	assert_false(_blocked(Vector3.LEFT))
	_walk_to(-5.92, -12.5)
	await wait_seconds(.1)
	player.call("_try_door")
	var top: Button = residence.find_child("Floor10", true, false)
	assert_not_null(top)
	if not top:
		return
	assert_true(residence.find_child("Floor1", true, false).disabled)
	assert_not_null(residence.find_child("Floor0", true, false))
	var key: Button = residence.find_child("Floor2", true, false)
	key.pressed.emit()
	await wait_seconds(1.55)
	assert_between(player.position.y, 1.4, 4.6)
	var above_floor: Transform3D = player.global_transform.translated(Vector3.UP * .12)
	assert_true(player.test_move(above_floor, Vector3.LEFT * 1.5))
	await wait_seconds(2.1)
	assert_almost_eq(player.position.y, 4.8, .02)
	_walk_to(-8.4, -12.5)
	_walk_to(-8.4, -9.5)
	_walk_to(1.74, -9.5)
	await _use_door(residence.get_node("Block/Level2/EastRoom/HallDoor"))
	_walk_to(1.74, -14)


func test_fire_door_and_highest_landing() -> void:
	player.position = Vector3(-8.8, 30.01, -15.5)
	await get_tree().physics_frame
	var door: Door = residence.get_node("Block/Level9/West/HingedDoor")
	await _use_door(door)
	_walk_to(-8.8, -18)
	_walk_to(-7.9, -18)
	await _walk_flight(-23, 31.8)
	_walk_to(-9.7, -23)
	await _walk_flight(-18, 33.6)
	_walk_to(-7.9, -18)
	assert_true(_blocked(Vector3.FORWARD * 1.6))


func test_all_upper_landings_and_basement() -> void:
	for index: int in 11:
		var y: float = 1.22 + (index - 1) * 3.6
		var start: Transform3D = Transform3D(Basis.IDENTITY, Vector3(-13.3, y, -9.5))
		assert_false(player.test_move(start, Vector3.RIGHT * 26.6))
		assert_true(player.test_move(start, Vector3.DOWN * .1))
		for side: float in [-1.0, 1.0]:
			start.origin = Vector3(side * 8.8, y, -15)
			assert_true(player.test_move(start, Vector3.FORWARD * 3))
			start.origin = Vector3(side * 11.5, y, -16)
			assert_true(player.test_move(start, Vector3.DOWN * .1))


func _walk_flight(z: float, height: float) -> void:
	player.set_physics_process(false)
	var direction: float = signf(z - player.position.z)
	for tick: int in 240:
		await get_tree().physics_frame
		if direction * (z - player.position.z) < 0.04:
			break
		player.velocity = Vector3.BACK * direction * player.settings.walk_speed
		player.move_and_slide()
	player.velocity = Vector3.ZERO
	player.set_physics_process(true)
	assert_almost_eq(player.position.z, z, 0.06)
	assert_almost_eq(player.position.y, height, 0.02)


func _walk_to(x: float, z: float) -> void:
	var destination: Vector3 = Vector3(x, player.global_position.y, z)
	var motion: Vector3 = destination - player.global_position
	player.move_and_collide(motion)
	assert_lt(player.global_position.distance_to(destination), 0.02, str(destination))
	assert_true(_blocked(Vector3.DOWN * 0.1))


func _blocked(motion: Vector3) -> bool:
	return player.test_move(player.global_transform, motion)


func _use_door(door: Door) -> void:
	var panel: CollisionShape3D = door.get_node("Panel")
	player.camera.look_at(panel.global_position)
	if DisplayServer.get_name() == "headless":
		player.call("_try_door")
	else:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = KEY_E
		event.pressed = true
		residence.get_viewport().push_input(event, true)
	await wait_seconds(door.swing_seconds + 0.2)
