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


func test_campus_choreography_stays_grounded_and_out_of_phase() -> void:
	var life: Node3D = add_child_autofree(
		preload("res://scenes/opening/campus_life.tscn").instantiate()
	)
	await wait_physics_frames(2)
	var periods: Array[float] = []
	var phases: Array[float] = []
	for actor: Node3D in life.get_children():
		if actor.get_script() == null:
			continue
		assert_gte(actor.period, 8.0)
		assert_false(periods.has(actor.period))
		assert_false(phases.has(actor.offset))
		periods.append(actor.period)
		phases.append(actor.offset)
	var player: Node3D = life.get_node("Dribble")
	var ball: Node3D = player.get_node("Ball")
	var low: float = INF
	var gap: float = INF
	var caller: Node3D = life.get_node("Caller")
	var shoe_l: MeshInstance3D = caller.get_node("Model/BootL")
	var shoe_r: MeshInstance3D = caller.get_node("Model/BootR")
	var lift: float = 0.0
	for i: int in 1200:
		caller._process(caller.period / 1200)
		lift = maxf(lift, absf(minf(shoe_l.position.y, shoe_r.position.y) - .086))
		player._process(player.period / 1200)
		low = minf(low, ball.position.y)
		gap = minf(gap, ball.position.distance_to(player.get_node("Model/HandR").position))
	assert_lt(lift, .001)
	assert_almost_eq(low, .121, .025)
	assert_between(gap, .15, .16)


func test_handwriting_has_a_distinct_close_up_for_each_trace() -> void:
	var keys: Array[String] = ["note", "plan", "test_sheet"]
	for index: int in range(1, 8):
		keys.append("page_%d" % index)
	for index: int in range(1, 5):
		keys.append("writing_%d" % index)
	var seen: Array[int] = []
	for key: String in keys:
		var texture: Texture2D = load("res://assets/textures/hand/%s.png" % key)
		assert_eq(texture.get_height(), 640 if key == "test_sheet" else 512)
		assert_eq(texture.get_width(), 512 if key == "test_sheet" else 384)
		var pixels: Image = texture.get_image()
		var checksum: int = hash(pixels.get_data())
		assert_false(seen.has(checksum), key)
		seen.append(checksum)
		if key.begins_with("writing"):
			assert_eq(pixels.get_pixel(0, 0).a, 0.0, key)


func test_clock_has_four_independent_digits_on_the_first_desk() -> void:
	var scene: Node3D = add_child_autofree(
		preload("res://scenes/opening/evening_preview.tscn").instantiate()
	)
	var clock: Node3D = scene.get_node("Clock")
	await wait_physics_frames(2)
	assert_eq(clock.digits.size(), 4)
	for part: MeshInstance3D in clock.digits:
		assert_eq(part.mesh.get_surface_count(), 7)
	_check_digits(clock, [6, 111, 102, 7])
	clock.set_time_of_day(12780.0)
	_check_digits(clock, [63, 79, 79, 79])
	clock.set_time_of_day(86400.0)
	_check_digits(clock, [63, 63, 63, 63])
	var desk: Node3D = scene.get_node("Interior/Desk1")
	var table: MeshInstance3D = desk.get_node("writing_top")
	var bounds: AABB = table.global_transform * table.get_aabb()
	var housing: Node3D = clock.get_node("Housing")
	for pad: String in ["left_pad", "right_pad"]:
		var base: MeshInstance3D = housing.get_node(pad)
		var contact: AABB = base.global_transform * base.get_aabb()
		assert_almost_eq(contact.position.y, bounds.end.y, .001)
		assert_true(bounds.grow(.001).has_point(contact.position))


func _check_digits(clock: Node3D, masks: Array[int]) -> void:
	for i: int in 4:
		var mask: int = 0
		for j: int in 7:
			if clock.digits[i].get_surface_override_material(j) == clock.lit:
				mask |= 1 << j
		assert_eq(mask, masks[i])


func test_wallet_window_contains_one_strand_only_in_the_evening() -> void:
	for phase: String in ["opening/evening", "ending/morning"]:
		var scene: Node3D = load("res://scenes/%s.tscn" % phase).instantiate()
		var hands: Node3D = scene.get_node("WalletHands")
		assert_eq(hands.find_children("Hair*", "MeshInstance3D", true, false).size(), 1)
		var strand: MeshInstance3D = hands.get_node("Hair")
		assert_eq(strand.visible, phase == "opening/evening")
		var film: MeshInstance3D = hands.get_node("Window")
		var pane: AABB = film.get_aabb()
		var relative: Transform3D = film.transform.affine_inverse() * strand.transform
		var bounds: AABB = relative * strand.get_aabb()
		assert_true(pane.grow(.003).encloses(bounds))
		assert_lt(bounds.end.y, pane.position.y + .0001)
		scene.free()
