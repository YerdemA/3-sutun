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


func test_walk_from_garden_to_room_and_back() -> void:
	var entrance: Door = residence.get_node("Interior/Lobby/EastEntry/West")
	var other_leaf: Door = residence.get_node("Interior/Lobby/EastEntry/East")
	var room_door: Door = residence.get_node("Interior/HallDoor")
	_walk_to(0.0, 6.8)
	_walk_to(3.16, 6.8)
	await _walk_flight(2.03, 1.2)
	assert_true(_blocked(Vector3.FORWARD * 3.0))
	await _use_door(entrance)
	assert_almost_eq(absf(other_leaf.rotation.y), PI / 2.0, 0.01)
	_walk_to(3.16, -1.7)
	_walk_to(0.56, -1.7)
	_walk_to(0.56, -6.4)
	await _use_door(residence.get_node("Interior/Stairwell/InnerEntry/West"))
	_walk_to(0.56, -9.1)
	await _walk_flight(-17.0, 4.8)
	_walk_to(0.56, -18.82)
	assert_true(_blocked(Vector3.FORWARD * 3.0))
	await _use_door(room_door)
	_walk_to(0.56, -25.55)
	_walk_to(0.56, -17.0)
	await _walk_flight(-9.1, 1.2)
	_walk_to(0.56, -1.7)
	_walk_to(3.16, -1.7)
	_walk_to(3.16, 2.03)
	await _walk_flight(6.8, 0.0)
	_walk_to(0.0, 6.8)
	_walk_to(0.0, 38.0)


func test_other_entry_opens_and_closes_from_inside() -> void:
	var door: Door = residence.get_node("Interior/Lobby/WestEntry/East")
	_walk_to(0.0, 6.8)
	_walk_to(-3.16, 6.8)
	await _walk_flight(2.03, 1.2)
	await _use_door(door)
	_walk_to(-3.16, -1.28)
	await _use_door(door)
	assert_true(_blocked(Vector3.BACK * 3.0))
	await _use_door(door)
	_walk_to(-3.16, 2.0)


func test_ride_up_and_call_second_cabin_down() -> void:
	player.global_position = Vector3(3.1, 1.21, -11.5)
	await get_tree().physics_frame
	await _call_and_enter(1.2)
	await _ride_to(4.8)
	_walk_to(3.1, -11.5)
	_walk_to(3.1, -17.0)
	_walk_to(0.56, -17.0)
	_walk_to(0.56, -18.82)
	_walk_to(0.56, -17.0)
	_walk_to(3.1, -17.0)
	_walk_to(3.1, -14.5)
	await _call_and_enter(4.8)
	await _ride_to(1.2)
	_walk_to(3.1, -14.5)
	_walk_to(3.1, -9.2)
	_walk_to(0.56, -9.2)


func _call_and_enter(height: float) -> void:
	var z: float = player.global_position.z
	player.camera.look_at(Vector3(4.35, height + 1.4, z))
	assert_true(_blocked(Vector3.RIGHT * 2.0))
	player.call("_try_door")
	await wait_until(func() -> bool: return not _blocked(Vector3.RIGHT * 1.5), 4.0)
	_walk_to(4.52, z)
	player.call("_try_door")
	await wait_seconds(0.6)
	assert_false(_blocked(Vector3.LEFT * 1.0), "Must stay open across the threshold")
	_walk_to(5.42, z)
	await wait_seconds(0.1)


func _ride_to(height: float) -> void:
	player.call("_try_door")
	await wait_seconds(1.55)
	assert_between(player.global_position.y, 1.4, 4.6)
	var above_floor: Transform3D = player.global_transform.translated(Vector3.UP * 0.12)
	assert_true(player.test_move(above_floor, Vector3.LEFT * 1.5))
	await wait_until(func() -> bool: return absf(player.global_position.y - height) < 0.01, 2.0)
	await wait_until(func() -> bool: return not _blocked(Vector3.LEFT * 1.5), 1.0)
	assert_almost_eq(player.global_position.y, height, 0.02)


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
