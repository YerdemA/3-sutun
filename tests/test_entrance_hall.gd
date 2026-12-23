extends GutTest

const RESIDENCE: PackedScene = preload("res://scenes/exterior/courtyard.tscn")
const Player = preload("res://scripts/room/player.gd")
const Door = preload("res://scripts/room/hinged_door.gd")

var residence: Node3D
var player: Player
var block_z: float


func before_each() -> void:
	residence = RESIDENCE.instantiate()
	add_child_autofree(residence)
	block_z = residence.get_node("Block").global_position.z
	player = residence.get_node("%Player")
	await get_tree().physics_frame


func test_check_in_and_cross_both_sensor_entries() -> void:
	block_z = 0.0
	_walk_to(0, 39.4)
	assert_true(_blocked(Vector3.FORWARD * 3))
	player.camera.look_at(Vector3(.86, 1.3, 38))
	player.interact()
	await get_tree().physics_frame
	_walk_to(0, 6.8)
	_walk_to(-10.5, 6.8)
	await _walk_flight(2.0, 1.2)
	await wait_seconds(.6)
	_walk_to(-10.5, -6.2)
	await wait_seconds(.6)
	assert_true(_blocked(Vector3.BACK * 8))
	_walk_to(-10.5, -12.7)
	_walk_to(10.5, -12.7)
	_walk_to(10.5, -9.5)
	await wait_seconds(.6)
	_walk_to(10.5, -1)
	await wait_seconds(.6)
	_walk_to(10.5, 2)
	await _walk_flight(6.8, 0)


func test_stairs_to_room_and_down_to_basement() -> void:
	player.position = Vector3(-11.5, 1.21, block_z - 16)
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
	_walk_to(12.9, -9.5)
	await _use_door(residence.get_node("Block/Level0/Laundry/LaundryDoor"))
	_walk_to(12.9, -4)


func test_cabin_keys_and_threshold() -> void:
	player.position = Vector3(-8.4, 1.21, block_z - 12.5)
	await get_tree().physics_frame
	player.camera.look_at(Vector3(-7, 2.6, block_z - 12.5))
	assert_true(_blocked(Vector3.RIGHT * 2))
	player.interact()
	await wait_seconds(.7)
	_walk_to(-6.82, -12.5)
	player.interact()
	await wait_seconds(.1)
	assert_false(_blocked(Vector3.LEFT))
	_walk_to(-5.92, -12.5)
	await wait_seconds(.1)
	player.interact()
	var cabin: AnimatableBody3D = residence.get_node("Block/WestNear/Cabin")
	assert_false(cabin.has_method("interact"))
	var mode: Input.MouseMode = Input.mouse_mode
	for i: int in 11:
		var button: StaticBody3D = cabin.get_node("Floor%d" % i)
		assert_eq(button.collision_layer, 1)
		player.camera.look_at(button.global_position)
		await get_tree().physics_frame
		assert_eq(player.call("_looked_at"), button)
	var key: StaticBody3D = cabin.get_node("Floor2")
	player.camera.look_at(key.global_position)
	player.interact()
	assert_eq(Input.mouse_mode, mode)
	assert_gt(key.get_node("Cap/Glow").light_energy, 0.0)
	await wait_seconds(1.55)
	assert_between(player.position.y, 1.4, 4.6)
	var above_floor: Transform3D = player.global_transform.translated(Vector3.UP * .12)
	assert_true(player.test_move(above_floor, Vector3.LEFT * 1.5))
	await wait_seconds(2.1)
	assert_almost_eq(player.position.y, 4.8, .02)
	assert_eq(key.get_node("Cap/Glow").light_energy, 0.0)
	_walk_to(-8.4, -12.5)
	_walk_to(-8.4, -9.5)
	_walk_to(1.74, -9.5)
	var door: Door = residence.get_node("Block/Level2/EastRoom/HallDoor")
	assert_true(door.locked, "a room of somebody else")
	door.locked = false
	await _use_door(door)
	_walk_to(1.74, -14)


func test_fire_door_and_highest_landing() -> void:
	player.position = Vector3(-8.8, 30.01, block_z - 15.5)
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
		var start: Transform3D = Transform3D(Basis.IDENTITY, Vector3(-13.3, y, block_z - 9.5))
		assert_eq(player.test_move(start, Vector3.RIGHT * 26.6), index == 0)
		assert_true(player.test_move(start, Vector3.DOWN * .1))
		for side: float in [-1.0, 1.0]:
			start.origin = Vector3(side * 8.8, y, block_z - 15)
			assert_true(player.test_move(start, Vector3.FORWARD * 3))
			start.origin = Vector3(side * 11.5, y, block_z - 16)
			assert_true(player.test_move(start, Vector3.DOWN * .1))


func test_room_directory_and_only_one_bare_fourth_bed() -> void:
	var block: Node3D = residence.get_node("Block")
	var labels: Array[Node] = block.find_children("Number", "Label3D", true, false)
	assert_eq(labels.size(), 136)
	var seen: Dictionary[String,bool] = {}
	for plate: Label3D in labels:
		assert_false(seen.has(plate.text))
		seen[plate.text] = true
	for index: int in 11:
		var prefix: String = "B" if index == 0 else str(index)
		var count: int = 2 if index == 0 else (8 if index == 1 else 14)
		for number: int in range(1, count + 1):
			assert_true(seen.has(prefix + "%02d" % number))
	var basement: Node3D = block.get_node("Level0")
	assert_true(basement.has_node("staff_office"))
	assert_true(basement.has_node("linen_store"))
	assert_eq(basement.find_children("Bed*", "", true, false).size(), 0)
	assert_false(residence.get_node("Interior").has_node("Bedding4"))
	assert_eq(block.find_children("Bedding4", "MeshInstance3D", true, false).size(), 133)
	var other: Node3D = block.get_node("Level2/EastRoom")
	player.global_position = other.to_global(Vector3(.45, .01, .68))
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_true(other.get_node("Contents/Bedding4").is_visible_in_tree())
	assert_eq(block.get_node("Level2/Plate6/Number").text, "206")
	var door: Door = other.get_node("HallDoor")
	var contents: Node3D = other.get_node("Contents")
	player.global_position = other.to_global(Vector3(5.5, .01, 5.5))
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_false(contents.visible)
	door.set_open(true)
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_true(contents.is_visible_in_tree())


func test_changing_floors_updates_all_lift_landings_and_room_lights() -> void:
	var block: Node3D = residence.get_node("Block")
	var room: StaticBody3D = block.get_node("Level2/EastRoom")
	var lamp: OmniLight3D = room.get_node("Contents/BathLight")
	var inside: Vector3 = block.to_local(room.to_global(Vector3(.45, .01, .68)))
	block.update_visibility(inside)
	assert_true(lamp.is_visible_in_tree())
	block.update_visibility(inside + Vector3.UP * block.height_step)
	assert_false(lamp.is_visible_in_tree())
	for floor_index: int in [10, 0, 2]:
		block.update_visibility(block.levels[floor_index].position)
		for lift_name: String in ["WestNear", "WestFar", "EastNear", "EastFar"]:
			var lift: Node3D = block.get_node(lift_name)
			for index: int in block.levels.size():
				var stop: StaticBody3D = lift.get_node("Stop%d" % index)
				assert_eq(stop.visible, absi(index - floor_index) <= 1)
	block.update_visibility(inside)
	assert_true(lamp.is_visible_in_tree())


func test_all_room_thresholds_can_be_crossed() -> void:
	var doors: Array[Node] = residence.find_children("HallDoor", "AnimatableBody3D", true, false)
	assert_eq(doors.size(), 136)
	var starts: Array[Transform3D] = []
	for door: Door in doors:
		var panel: CollisionShape3D = door.get_node("Panel")
		var center: Vector3 = panel.global_position
		center.y = door.global_position.y + .02
		var start: Transform3D = Transform3D(Basis.IDENTITY, center - door.global_basis.z * 1.42)
		starts.append(start)
		assert_true(player.test_move(start, door.global_basis.z * 2.84), str(door.get_path()))
		door.locked = false
		door.toggle()
	await wait_seconds(.8)
	for i: int in doors.size():
		var direction: Vector3 = doors[i].get_parent().global_basis.z * -2.84
		assert_false(player.test_move(starts[i], direction), str(doors[i].get_path()))


func test_landing_windows_face_the_same_way() -> void:
	var sashes: Array[Node] = residence.find_children("Sash", "AnimatableBody3D", true, false)
	assert_eq(sashes.size(), 40)
	for sash: Door in sashes:
		var frame: Node3D = sash.get_parent()
		assert_gt(sash.global_position.x, frame.global_position.x)
	var first: Door = sashes[0]
	player.position = first.get_parent().global_position + Vector3(.3, .02, 1.44)
	await get_tree().physics_frame
	await _use_door(first)
	var panel: CollisionShape3D = first.get_node("Panel")
	assert_gt(panel.global_position.z, first.global_position.z + .32)
	await _use_door(first)
	assert_almost_eq(panel.global_position.z, first.global_position.z, .01)


func _walk_flight(z: float, height: float) -> void:
	z += block_z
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
	var destination: Vector3 = Vector3(x, player.global_position.y, block_z + z)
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
		player.interact()
	else:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = KEY_E
		event.pressed = true
		residence.get_viewport().push_input(event, true)
	await wait_seconds(door.swing_seconds + 0.2)
