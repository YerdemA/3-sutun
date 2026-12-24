extends GutTest

const ROOM: PackedScene = preload("res://scenes/room/dorm_room.tscn")
const Door = preload("res://scripts/room/hinged_door.gd")
const Player = preload("res://scripts/room/player.gd")

var player: Player
var room: Node3D


func before_each() -> void:
	# The spot of a walk into the corridor must not reach the next room.
	GameState.reset()
	room = ROOM.instantiate()
	add_child_autofree(room)
	player = room.get_node("%Player")
	await get_tree().physics_frame


func test_bathroom_passage() -> void:
	await _check_passage(
		Vector3(0.67, 0, 2.59), Vector3.LEFT * 1.76, room.get_node("Interior/BathDoor")
	)
	var shower_path: Transform3D = Transform3D(Basis.IDENTITY, Vector3(-0.86, 0.02, 2.59))
	assert_false(player.test_move(shower_path, Vector3.BACK * 1.11))


func test_corridor_passage() -> void:
	await _check_passage(
		Vector3(0.56, 0, 2.95), Vector3.BACK * 2.83, room.get_node("Interior/HallDoor")
	)
	var hall: Transform3D = Transform3D(Basis.IDENTITY, Vector3(0.56, 0.02, 5.7))
	assert_false(player.test_move(hall, Vector3.RIGHT * 11.6))
	assert_false(player.test_move(hall, Vector3.LEFT * 8.5))


func _check_passage(start: Vector3, path: Vector3, door: Door) -> void:
	player.position = start
	player.look_at(start + path)
	await get_tree().physics_frame
	var from: Transform3D = player.global_transform
	from.origin.y += 0.02
	assert_true(player.test_move(from, path))
	if DisplayServer.get_name() == "headless":
		player.interact()
	else:
		var key: InputEventKey = InputEventKey.new()
		key.physical_keycode = KEY_E
		key.pressed = true
		room.get_viewport().push_input(key, true)
	await wait_seconds(door.swing_seconds + 0.2)
	assert_false(player.test_move(from, path))
	var back: Transform3D = from
	back.origin += path
	assert_false(player.test_move(back, -path))
	door.toggle()
	await wait_seconds(door.swing_seconds + 0.2)
	assert_true(player.test_move(from, path))


func test_door_moves_a_free_player_aside() -> void:
	var door: Door = room.get_node("Interior/HallDoor")
	player.position = Vector3(0.56, 0, 5.3)
	await get_tree().physics_frame
	door.toggle()
	await wait_seconds(door.swing_seconds * 2.0 + 0.4)
	assert_false(door.is_physics_processing(), "fully open")
	assert_gt(player.position.distance_to(Vector3(0.56, 0, 5.3)), 0.02)


func test_door_waits_for_a_player_who_cannot_move() -> void:
	var door: Door = room.get_node("Interior/HallDoor")
	player.set_physics_process(false)
	player.position = Vector3(0.56, 0, 4.88)
	await get_tree().physics_frame
	door.toggle()
	await wait_seconds(door.swing_seconds + 0.2)
	assert_true(door.is_physics_processing())
	player.position = Vector3(0.56, 0, 3.0)
	await wait_seconds(door.swing_seconds + 0.2)
	assert_false(door.is_physics_processing())
