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
