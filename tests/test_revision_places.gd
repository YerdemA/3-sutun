extends GutTest


func test_hill_is_walkable_from_the_board_to_the_reader() -> void:
	var place: Node3D = add_child_autofree(
		preload("res://scenes/opening/board_preview.tscn").instantiate()
	)
	await wait_physics_frames(2)
	var road: Node3D = place.get_node("Grounds/HillRoad")
	var start: Vector3 = road.get_node("Start").position
	var bend: Vector3 = road.get_node("Bend").position
	var gate: Vector3 = road.get_node("Gate").position
	assert_true(start.is_equal_approx(place.get_node("MenuBoard/StandSpot").global_position))
	assert_between((start.distance_to(bend) + bend.distance_to(gate)) / 1.9, 10.0, 15.0)
	assert_between(gate.y - start.y, 2.5, 3.0)
	var space: PhysicsDirectSpaceState3D = place.get_world_3d().direct_space_state
	var prev: Vector3 = start
	for i: int in range(1, 109):
		var t: float = i / 54.0
		var foot: Vector3 = start.lerp(bend, t) if t <= 1.0 else bend.lerp(gate, t - 1.0)
		var hit: Dictionary = space.intersect_ray(
			PhysicsRayQueryParameters3D.create(foot + Vector3.UP, foot + Vector3.DOWN)
		)
		assert_false(hit.is_empty())
		if hit.is_empty():
			return
		var point: Vector3 = hit.position
		assert_between(point.y - prev.y, -.02, .06)
		prev = point
