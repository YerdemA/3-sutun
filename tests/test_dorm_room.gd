extends GutTest

const ROOM: PackedScene = preload("res://scenes/room/dorm_room.tscn")
const MOVEMENT = preload("res://data/room_movement.tres")


func test_player_spawns_in_center_aisle() -> void:
	var room: Node3D = ROOM.instantiate()
	add_child_autofree(room)
	var player: CharacterBody3D = room.get_node("%Player")
	assert_eq(player.global_position, Vector3(0.45, 0, 0.68))
	assert_eq(-player.global_basis.z, Vector3.FORWARD)


func test_aisle_is_clear_and_fourth_bed_is_bare() -> void:
	var room: Node3D = ROOM.instantiate()
	add_child_autofree(room)
	await get_tree().physics_frame
	var player: CharacterBody3D = room.get_node("%Player")
	var start: Transform3D = player.global_transform
	start.origin.y += 0.01
	assert_false(player.test_move(start, Vector3.FORWARD * 6.5))
	assert_true(player.test_move(start, Vector3.FORWARD * 7.5))
	start.origin.z = 0.0
	assert_true(player.test_move(start, Vector3.LEFT))
	assert_true(player.test_move(start, Vector3.RIGHT * 2.0))
	var interior: StaticBody3D = room.get_node("Interior")
	assert_eq(interior.find_children("Bed?", "Node3D", false).size(), 4)
	assert_eq(interior.find_children("Bedding?", "Node3D", false).size(), 3)
	assert_false(interior.has_node("Bedding4"))
	for index: int in range(1, 4):
		var near_bed: Node3D = interior.get_node("Bed%d" % index)
		var far_bed: Node3D = interior.get_node("Bed%d" % (index + 1))
		assert_gt(near_bed.position.z, far_bed.position.z)


func test_low_resolution_camera_shares_the_room_world() -> void:
	var room: Node3D = ROOM.instantiate()
	add_child_autofree(room)
	var player: CharacterBody3D = room.get_node("%Player")
	var viewport: SubViewport = player.get_viewport()
	assert_eq(viewport.get_camera_3d(), player.get_node("Camera3D"))
	assert_eq(player.get_world_3d(), room.get_world_3d())
	assert_true(room.get_world_3d().environment.fog_enabled)


func test_window_scaling_and_mouse_look() -> void:
	# Isolate game input from the test runner's controls.
	var window: Window = Window.new()
	window.size = Vector2i(1152, 648)
	add_child_autofree(window)
	window.show()
	var room: Node3D = ROOM.instantiate()
	window.add_child(room)
	await get_tree().process_frame
	var player: CharacterBody3D = room.get_node("%Player")
	var viewport: SubViewport = player.get_viewport()
	assert_eq(viewport.size, Vector2i(384, 216))
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		await get_tree().process_frame
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.position = Vector2(window.size) / 2.0
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		window.push_input(click, true)
		click.pressed = false
		window.push_input(click, true)
		assert_eq(Input.mouse_mode, Input.MOUSE_MODE_CAPTURED)
		var start_yaw: float = player.rotation.y
		var motion: InputEventMouseMotion = InputEventMouseMotion.new()
		motion.position = Vector2(window.size) / 2.0
		motion.relative = Vector2(50, 20)
		motion.screen_relative = motion.relative
		window.push_input(motion, true)
		var expected_yaw: float = start_yaw - motion.screen_relative.x * MOVEMENT.radians_per_pixel
		assert_almost_eq(player.rotation.y, expected_yaw, 0.001)
	window.size = Vector2i(1920, 1080)
	await get_tree().process_frame
	assert_eq(viewport.size, Vector2i(384, 216))
