extends SceneTree

# Run with godot --path . --disable-vsync -s tools/benchmark_corridor.gd


func _initialize() -> void:
	_measure.call_deferred()


func _measure() -> void:
	var start: int = Time.get_ticks_msec()
	var scene: Node3D = load("res://scenes/exterior/courtyard.tscn").instantiate()
	root.add_child(scene)
	var player: CharacterBody3D = scene.get_node("%Player")
	player.set_physics_process(false)
	player.set_process_unhandled_input(false)
	var cam: Camera3D = player.get_node("Camera3D")
	print(
		"METRIC init_ms ",
		Time.get_ticks_msec() - start,
		" nodes ",
		get_node_count(),
		" meshes ",
		scene.find_children("*", "MeshInstance3D", true, false).size()
	)
	for route: String in ["stairs", "corridor"]:
		var timings: Array[float] = []
		var calls: int = 0
		var last: int = 0
		# Do not include the warm-up after moving the camera to a new route.
		for i: int in range(-30, 240):
			var t: float = maxf(0, i / 239.0)
			if route == "stairs":
				player.position = Vector3(-12.4, 1.2 + 12.2 * t, -16.4)
				cam.look_at(player.global_position + Vector3(3.3, 1.4, 4))
			else:
				player.position = Vector3(-21 + 42 * t, 4.8, -12.7)
				cam.look_at(player.global_position + Vector3(5, 1.4, -1))
			await RenderingServer.frame_post_draw
			var now: int = Time.get_ticks_usec()
			if i >= 0:
				timings.append((now - last) / 1000.0)
				calls += int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			last = now
		timings.sort()
		print(
			"METRIC ",
			route,
			" frame_ms median ",
			timings[120],
			" p95 ",
			timings[228],
			" max ",
			timings.back(),
			" calls ",
			calls / 240.0
		)
	quit()
