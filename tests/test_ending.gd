extends GutTest

const Morning = preload("res://scripts/ending/morning.gd")

var dorm: Node3D
var morning: Morning


func before_each() -> void:
	GameState.reset()
	GameState.chapter = GameState.Chapter.ENDING
	GameState.fallen_pillars = 3
	dorm = load("res://scenes/room/dorm_room.tscn").instantiate()
	morning = dorm.get_node("Morning")
	var config: Resource = morning.config.duplicate()
	for property: Dictionary in config.get_property_list():
		if String(property.name).ends_with("_seconds") or property.name in ["line_pause"]:
			config.set(property.name, 0.05)
	morning.config = config
	add_child_autofree(dorm)
	await wait_physics_frames(3)


func after_each() -> void:
	GameState.reset()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _wait_until_free() -> void:
	for i: int in 600:
		if morning.state == Morning.State.FREE:
			return
		await wait_process_frames(1)


func test_the_real_room_has_no_night_and_no_fallen_pillar() -> void:
	assert_false(dorm.get_node("Night").begun)
	for index: int in [1, 2, 3]:
		assert_true(dorm.get_node("Grounds/Building/Pillar%d" % index).visible)
		assert_true(morning._outside.get_node("Building/Pillar%d" % index).visible)
	assert_false(dorm.get_node("Signs/Bed").visible, "bed four is a bare mattress")
	assert_true(dorm.get_node("Signs/Clock").is_visible_in_tree())


func test_the_clock_runs() -> void:
	var signs: Node = dorm.get_node("Signs")
	assert_almost_eq(signs._time, 27600.0, 3.0)
	var before: float = signs._time
	await wait_seconds(1.2)
	assert_gt(signs._time, before)


func test_waking_gives_the_controls_back() -> void:
	assert_eq(morning.state, Morning.State.WAKING)
	await _wait_until_free()
	assert_eq(morning.state, Morning.State.FREE)
	assert_true(morning.player.is_physics_processing())
	assert_almost_eq(morning.player.global_position.y, 0.0, 0.1, "on the feet")


func test_both_proofs_come_before_the_last_picture() -> void:
	await _wait_until_free()
	morning.player.set_physics_process(false)
	morning.player.global_position = dorm.to_global(Vector3(0.1, 0.01, -5.6))
	morning.player.rotation.y = 0.0
	await wait_seconds(0.3)
	assert_eq(morning.state, Morning.State.FREE, "nothing happens at the window yet")
	morning.take_hair()
	await _wait_until_free()
	assert_true(morning.hair_taken)
	assert_false(morning.is_processing())
	morning.open_wallet()
	await _wait_until_free()
	assert_true(morning.wallet_seen)
	assert_true(morning.wallet.visible, "it is put back")
	# The same place one floor higher is not the window of this room.
	morning.player.global_position.y += 3.6
	morning.config.window_hold = 0.05
	await wait_seconds(0.3)
	assert_eq(morning.state, Morning.State.FREE)
	morning.player.global_position.y -= 3.6
	morning.over.disconnect(dorm._on_story_over)
	watch_signals(morning)
	morning.player.rotation.y = 0.0
	morning.eyes.camera.rotation.x = 0.0
	await wait_for_signal(morning.over, 8.0)
	assert_signal_emitted(morning, "over")


func test_the_lines_exist() -> void:
	for id: String in ["roommate_what", "roommate_slept", "the_end"]:
		assert_not_null(await morning.LINES.get_next_dialogue_line(id), id)
	for id: StringName in [&"roommate_what", &"roommate_slept"]:
		assert_not_null(morning.voices.get(id))


func test_the_wallet_is_in_reach_from_beside_the_beds() -> void:
	await _wait_until_free()
	morning.player.set_physics_process(false)
	morning.player.global_position = dorm.to_global(Vector3(0.26, 0.01, -0.85))
	var camera: Camera3D = morning.player.get_node("Camera3D")
	morning.player.look_at(Vector3(-5, 0.01, -0.85))
	await wait_physics_frames(2)
	camera.look_at(morning.wallet.global_position)
	assert_eq(morning.player._looked_at(), morning.wallet.get_node("Reach"))
