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


func _wait_for(done: Callable, frames: int = 1500) -> void:
	for i: int in frames:
		if done.call():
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


func test_the_morning_plays_by_itself_to_the_end() -> void:
	assert_eq(morning.state, Morning.State.WAKING)
	morning.over.disconnect(dorm._on_story_over)
	watch_signals(morning)
	var order: Array[String] = []
	await _wait_for(func() -> bool: return morning.state == Morning.State.WALKING)
	assert_eq(morning.state, Morning.State.WALKING)
	assert_almost_eq(morning.player.global_position.y, 0.0, 0.1, "on the feet")
	assert_true(morning.player.is_processing_unhandled_input(), "the head stays free")
	assert_false(morning.player.is_physics_processing(), "the feet do not")
	await _wait_for(func() -> bool: return morning.wallet_seen)
	order.append("wallet" if not morning.hair_taken else "hair")
	assert_true(morning.wallet.visible, "it is put back")
	await _wait_for(func() -> bool: return morning.hair_taken)
	order.append("hair")
	assert_eq(order, ["wallet", "hair"] as Array[String])
	assert_eq(morning.stroll.jumps, 0, "no chair in the way")
	await _wait_for(func() -> bool: return morning.state == Morning.State.LAST)
	var spot: Vector3 = morning.to_global(morning.config.window_spot)
	assert_lt(morning.player.global_position.distance_to(spot), 0.7, "before the window")
	await wait_for_signal(morning.over, 10.0)
	assert_signal_emitted(morning, "over")


func test_the_lines_exist() -> void:
	for id: String in ["roommate_what", "roommate_slept", "the_end"]:
		assert_not_null(await morning.LINES.get_next_dialogue_line(id), id)
	for id: StringName in [&"roommate_what", &"roommate_slept"]:
		assert_not_null(morning.voices.get(id))
