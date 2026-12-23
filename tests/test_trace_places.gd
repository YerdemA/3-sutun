extends GutTest

const DORM: PackedScene = preload("res://scenes/room/dorm_room.tscn")


func after_each() -> void:
	GameState.reset()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _ray(node: Node3D, start: Vector3, end: Vector3) -> Object:
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(start, end, 1)
	return node.get_world_3d().direct_space_state.intersect_ray(query).get("collider")


func _key(cabin: Node3D, index: int) -> Object:
	var key: Node3D = cabin.get_node("Floor%d" % index)
	return _ray(cabin, key.to_global(Vector3(0, 0, .6)), key.global_position)


func test_chapter_places_reachable_traces_and_unlocks_all_routes() -> void:
	GameState.reset()
	var dorm: Node3D = add_child_autofree(DORM.instantiate())
	await wait_physics_frames(3)
	assert_null(dorm.find_child("page_1", true, false))
	GameState.chapter = GameState.Chapter.LONELINESS
	GameState.chapter_changed.emit(GameState.chapter)
	await wait_physics_frames(3)
	var player: CharacterBody3D = dorm.get_node("%Player")
	var cabin: Node3D = dorm.get_node("Block/WestNear/Cabin")
	var gates: Array[Node] = dorm.find_children("UpperGate*", "", true, false)
	assert_eq(gates.size(), 8)
	for gate: AreaGate in gates:
		assert_eq(gate.area, &"upper_floors")
	assert_eq(_key(cabin, 2), cabin.get_node("Floor2"))
	assert_ne(_key(cabin, 3), cabin.get_node("Floor3"))
	var traces: TraceProgress = GameState.traces
	var found: Dictionary[StringName, TracePickup] = {}
	for item: StaticBody3D in dorm.find_children("*", "StaticBody3D", true, false):
		if item is TracePickup:
			assert_false(found.has(item.trace_id), "only once in the building")
			found[item.trace_id] = item
	assert_eq_deep(found.size(), traces.config.all_ids().size())
	for id: StringName in traces.config.all_ids():
		assert_has(found, id)
	var order: Array[StringName] = [
		&"scarf_1",
		&"scarf_2",
		&"scarf_3",
		&"writing_1",
		&"writing_2",
		&"writing_3",
		&"page_1",
		&"page_2",
		&"page_3",
		&"page_5",
		&"scarf_4",
		&"writing_4",
		&"page_4",
		&"page_6",
		&"scarf_5"
	]
	for id: StringName in order:
		var item: TracePickup = found[id]
		if id == traces.config.final_scarf_id:
			# The door only appears behind the back of the player.
			var hidden: Node3D = dorm.find_child("HiddenRoom", true, false)
			player.look_at(player.global_position * 2.0 - hidden.global_position * Vector3(1, 0, 1))
			player.rotation = Vector3(0, player.rotation.y, 0)
			await wait_physics_frames(3)
			assert_true(hidden.revealed)
			assert_true(item.is_visible_in_tree())
		var hit: CollisionShape3D = item.find_children("*", "CollisionShape3D", true, false)[0]
		var direction: Vector3 = (
			item.global_basis.y if id in traces.config.page_ids else item.global_basis.z
		)
		if id == &"scarf_2":
			direction = -direction
		var target: Vector3 = hit.global_position
		assert_false(hit.disabled, String(id))
		assert_eq(_ray(item, target + direction * .45, target), item, String(id))
		item.interact(player)
		assert_true(traces.has(id))
		assert_eq(item.visible, id in traces.config.writing_ids)
		await wait_physics_frames(2)
		assert_true(hit.disabled)
		if traces.total() == traces.config.area_thresholds[&"upper_floors"]:
			assert_eq(_key(cabin, 3), cabin.get_node("Floor3"))
			assert_eq(dorm.find_children("UpperGate*", "", true, false).size(), 0)
	GameState.chapter = GameState.Chapter.LONGING
	GameState.chapter_changed.emit(GameState.chapter)
	await wait_physics_frames(2)
	assert_null(dorm.find_child("page_1", true, false))


func test_found_pages_are_read_in_the_hand() -> void:
	GameState.reset()
	GameState.chapter = GameState.Chapter.LONELINESS
	GameState.fallen_pillars = 1
	var dorm: Node3D = add_child_autofree(DORM.instantiate())
	await wait_physics_frames(3)
	var held: Node3D = dorm.get_node("Loneliness/HeldPage")
	held.config = held.config.duplicate()
	held.config.page_seconds = 0.2
	held.config.last_page_seconds = 0.6
	held.config.page_lift_seconds = 0.05
	GameState.traces.collect(&"scarf_1")
	await wait_process_frames(2)
	assert_false(held.visible)
	for id: StringName in GameState.traces.config.page_ids.slice(0, 5):
		GameState.traces.collect(id)
	await wait_seconds(0.15)
	assert_eq(held.shown, 5, "the newest page")
	assert_true(held.visible)
	await wait_seconds(0.4)
	assert_false(held.visible)
	GameState.traces.collect(&"page_6")
	await wait_seconds(0.15)
	assert_eq(held.shown, 6)
	await wait_seconds(0.4)
	assert_eq(held.shown, 7, "the door they make together")
	await wait_seconds(0.8)
	assert_false(held.visible)
