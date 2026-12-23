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
		assert_true(paper.global_basis.z.is_equal_approx(Vector3.BACK))
		var size: Vector2 = paper.get_meta("paper_size")
		for corner: Vector2 in [Vector2.ONE, Vector2(-1, 1), Vector2(1, -1), -Vector2.ONE]:
			var edge: Vector2 = size * corner * .5
			assert_true(
				eye.is_position_in_frustum(paper.to_global(Vector3(edge.x, edge.y, 0))), key
			)
