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
	_walk_to(0.0, 4.9)
	_walk_to(3.16, 4.9)
	_walk_to(3.16, 2.03)
	assert_true(_blocked(Vector3.FORWARD * 3.0))
	await _use_door(entrance)
	assert_almost_eq(absf(other_leaf.rotation.y), PI / 2.0, 0.01)
	_walk_to(3.16, -1.7)
	_walk_to(0.56, -1.7)
	_walk_to(0.56, -8.82)
	assert_true(_blocked(Vector3.FORWARD * 3.0))
	await _use_door(room_door)
	_walk_to(0.56, -15.55)
	_walk_to(0.56, -1.7)
	_walk_to(3.16, -1.7)
	_walk_to(3.16, 4.9)
	_walk_to(0.0, 4.9)
	_walk_to(0.0, 38.0)


func test_other_entry_opens_and_closes_from_inside() -> void:
	var door: Door = residence.get_node("Interior/Lobby/WestEntry/East")
	_walk_to(0.0, 4.9)
	_walk_to(-3.16, 4.9)
	_walk_to(-3.16, 2.03)
	await _use_door(door)
	_walk_to(-3.16, -1.28)
	await _use_door(door)
	assert_true(_blocked(Vector3.BACK * 3.0))
	await _use_door(door)
	_walk_to(-3.16, 2.0)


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
