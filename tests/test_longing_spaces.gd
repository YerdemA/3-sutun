extends GutTest


func test_school_screen_and_door_contract() -> void:
	var school: Node3D = add_child_autofree(
		preload("res://scenes/longing/school.tscn").instantiate()
	)
	assert_true(school.get_node("Spawn") is Marker3D)
	var exit: InteractiveDoor = school.get_node("Exit")
	assert_true(exit.locked)
	exit.interact(null)
	assert_false(exit.is_physics_processing())
	exit.locked = false
	exit.interact(null)
	assert_true(exit.is_physics_processing())
	for i: int in range(1, 4):
		var room: Node3D = school.get_node("Classroom%d" % i)
		var door: InteractiveDoor = room.get_node("Door")
		assert_false(door.locked)
		var screen: MeshInstance3D = room.get_node("Board/Screen")
		var quad: QuadMesh = screen.mesh
		assert_eq(quad.get_surface_count(), 1)
		assert_almost_eq(quad.size.aspect(), 16.0 / 9, .0001)
		assert_false(room.get_node("Board/Glow").visible)
	var figure: Marker3D = school.get_node("Classroom3/Figure")
	assert_true(figure.basis.z.z < 0)


func test_segments_share_a_floor_and_local_origin() -> void:
	var space: Node3D = add_child_autofree(
		preload("res://scenes/longing/storage_corridor.tscn").instantiate()
	)
	assert_true(space.get_node("Entry/Door") is InteractiveDoor)
	var segments: Node3D = space.get_node("Segments")
	assert_eq(segments.get_child_count(), 9)
	var z: float = 0
	for segment: StaticBody3D in segments.get_children():
		var floor_shape: CollisionShape3D = segment.get_node("Floor")
		var box: BoxShape3D = floor_shape.shape
		assert_eq(segment.position, Vector3(0, 0, z))
		assert_eq(box.size.z, 6.0)
		assert_eq(floor_shape.position, Vector3(0, -box.size.y * .5, -3))
		assert_true(segment.get_node("Lamps").get_child(0) is Light3D)
		z -= box.size.z
	assert_true(segments.get_node("Remains/Photo") is Node3D)
	assert_true(segments.get_node("Bed/HairSpot") is Marker3D)
	assert_true(segments.get_node("End/DoorView").final_door)


func test_the_store_opens_into_a_walkable_passage() -> void:
	var store: Node3D = add_child_autofree(
		preload("res://scenes/lobby/linen_store.tscn").instantiate()
	)
	var player: CharacterBody3D = add_child_autofree(
		preload("res://scenes/room/player.tscn").instantiate()
	)
	player.set_physics_process(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var door: InteractiveDoor = store.get_node("LongingDoor")
	assert_false(store.get_node("HallDoor").locked)
	assert_true(door.locked)
	var start: Transform3D = Transform3D(Basis.IDENTITY, Vector3(0, .02, -1.6))
	await wait_physics_frames(2)
	door.interact(player)
	assert_true(player.test_move(start, Vector3.FORWARD * 2.6))
	door.locked = false
	door.interact(player)
	await wait_seconds(.8)
	assert_false(player.test_move(start, Vector3.FORWARD * 2.6))
	assert_true(player.test_move(start, Vector3.FORWARD * 5))
	start.origin.z = -3.9
	assert_true(player.test_move(start, Vector3.DOWN * .1))
