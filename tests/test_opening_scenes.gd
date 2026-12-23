extends GutTest


func test_the_whole_menu_fits_the_view_from_the_gate() -> void:
	var viewport: SubViewport = add_child_autofree(SubViewport.new())
	viewport.size = Vector2i(1152, 648)
	viewport.own_world_3d = true
	var preview: Node3D = preload("res://scenes/opening/board_preview.tscn").instantiate()
	viewport.add_child(preview)
	await wait_physics_frames(2)
	var menu: Node3D = preview.get_node("MenuBoard")
	var spot: Marker3D = menu.get_node("StandSpot")
	var eye: Camera3D = preview.get_node("Eye")
	assert_true(eye.global_position.is_equal_approx(spot.global_position + Vector3.UP * 1.6))
	for key: String in ["TitlePaper", "PaperContinue", "PaperNew", "PaperQuit", "MissingNotice"]:
		var paper: Node3D = menu.get_node(key)
		assert_true(paper.global_basis.z.is_equal_approx(menu.global_basis.z))
		var size: Vector2 = paper.get_meta("paper_size")
		for corner: Vector2 in [Vector2.ONE, Vector2(-1, 1), Vector2(1, -1), -Vector2.ONE]:
			var edge: Vector2 = size * corner * .5
			assert_true(
				eye.is_position_in_frustum(paper.to_global(Vector3(edge.x, edge.y, 0))), key
			)


func test_walk_cycles_plant_each_shoe_for_half_a_stride() -> void:
	var garden: Node3D = add_child_autofree(
		preload("res://scenes/opening/garden_life.tscn").instantiate()
	)
	for mate: String in ["PasserA", "PasserB"]:
		var actor: Node3D = garden.get_node(mate)
		var animation: AnimationPlayer = actor.get_node("AnimationPlayer")
		for clip: StringName in [&"idle", &"walk"]:
			assert_eq(animation.get_animation(clip).loop_mode, Animation.LOOP_LINEAR)
		var stride: float = actor.get_meta("stride_m")
		animation.play("walk")
		for i: int in 32:
			var phase: float = float(i) / 32
			animation.seek(phase * animation.current_animation_length, true)
			var shoe: MeshInstance3D = actor.get_node("Model/ShoeR" if i < 16 else "Model/ShoeL")
			var bounds: AABB = shoe.transform * shoe.get_aabb()
			assert_almost_eq(bounds.position.y, 0.0, .001)
			var planted: float = shoe.position.z - stride * fposmod(phase, .5)
			assert_almost_eq(planted, -stride * .25, .001)


func test_evening_props_fit_beside_the_wallet_and_match_the_morning() -> void:
	var preview: Node3D = add_child_autofree(
		preload("res://scenes/opening/evening_preview.tscn").instantiate()
	)
	var morning: Node3D = add_child_autofree(
		preload("res://scenes/ending/morning_room.tscn").instantiate()
	)
	var layer: Node3D = preview.get_node("Evening")
	var interior: Node3D = preview.get_node("Interior")
	var wallet: Node3D = morning.get_node("Wallet")
	assert_eq(layer.get_node("WalletSpot").transform, wallet.transform)
	assert_eq(layer.get_node("LieSpot").transform, morning.get_node("WakeSpot").transform)
	for mate: String in ["MateBed", "MateDesk"]:
		assert_eq(layer.get_node(mate).transform, morning.get_node(mate).transform)
	assert_false(layer.has_node("Light/Sun"))
	var display: MeshInstance3D = layer.get_node("Phone/Screen")
	assert_true(display.global_basis.z.is_equal_approx(Vector3.UP))
	var phone: AABB = _bounds(layer.get_node("Phone"))
	var top: AABB = _bounds(interior.get_node("Nightstand2"))
	assert_almost_eq(phone.position.y, top.end.y, .0001)
	assert_gt(phone.position.x, top.position.x)
	assert_lt(phone.end.x, top.end.x)
	assert_gt(phone.position.z, top.position.z)
	assert_lt(phone.end.z, top.end.z)
	assert_false(phone.grow(.002).intersects(_bounds(wallet)))
	for part: MeshInstance3D in interior.get_node("BedItems2").find_children(
		"*", "MeshInstance3D", true, false
	):
		assert_false(
			phone.grow(.002).intersects(part.global_transform * part.get_aabb()), part.name
		)


func _bounds(root: Node3D) -> AABB:
	var result: AABB
	for part: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var box: AABB = part.global_transform * part.get_aabb()
		result = result.merge(box) if result.has_volume() else box
	return result
