extends GutTest

const DORM: PackedScene = preload("res://scenes/room/dorm_room.tscn")


func after_each() -> void:
	GameState.reset()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _ray(node: Node3D, start: Vector3, end: Vector3) -> Object:
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(start, end, 1)
	return node.get_world_3d().direct_space_state.intersect_ray(query).get("collider")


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
	var ways: Node = dorm.get_node("ClosedWays")
	assert_eq(ways.top, 2)
	assert_true(cabin.get_parent()._works(2))
	assert_false(cabin.get_parent()._works(3))
	# The finds that have to be earned.
	dorm.find_child("SteamMirror", true, false).written.emit()
	dorm.find_child("PhoneRoom", true, false).bath_door.locked = false
	var dark: TracePickup = dorm.find_child("writing_2", true, false)
	assert_false(dark.visible, "only shows without light")
	dark.refresh()
	await wait_physics_frames(2)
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
		&"writing_1",
		&"page_1",
		&"page_2",
		&"page_5",
		&"page_3",
		&"scarf_3",
		&"writing_2",
		&"scarf_4",
		&"writing_3",
		&"writing_4",
		&"page_4",
		&"page_6",
		&"scarf_5"
	]
	watch_signals(ways)
	var openings: int = 0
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
		var below: int = ways.top
		item.interact(player)
		if ways.top != below:
			openings += 1
		assert_signal_emit_count(ways, "opened", openings, "heard after %s" % id)
		assert_true(traces.has(id))
		assert_eq(item.visible, id in traces.config.writing_ids)
		await wait_physics_frames(2)
		assert_true(hit.disabled)
		assert_eq(ways.top, traces.top_floor())
		if ways.top != -1:
			var next: StringName = order[order.find(id) + 1]
			var storey: float = (
				dorm.get_node("Block").to_local(found[next].global_position).y / 3.18
			)
			assert_lte(floori(storey + 0.2) + 1, ways.top, "%s can be reached" % next)
	GameState.chapter = GameState.Chapter.LONGING
	GameState.chapter_changed.emit(GameState.chapter)
	await wait_physics_frames(2)
	assert_null(dorm.find_child("page_1", true, false))


func test_small_prints_lead_out_to_the_bench_and_not_back() -> void:
	GameState.reset()
	GameState.chapter = GameState.Chapter.LONELINESS
	var dorm: Node3D = add_child_autofree(DORM.instantiate())
	await wait_physics_frames(8)
	var story: Node3D = dorm.find_child("SmallSteps", true, false)
	var page: Node3D = dorm.find_child("page_5", true, false)
	var player: CharacterBody3D = dorm.get_node("%Player")
	player.set_physics_process(false)
	assert_eq(story.shown, 0, "nobody is near")
	assert_gt(story._prints.size(), 60)
	var last: Transform3D = story._prints.back()
	assert_lt(story.to_global(last.origin).distance_to(page.global_position), 1.6)
	for index: int in story._prints.size() - 1:
		var step: float = story._prints[index + 1].origin.y - story._prints[index].origin.y
		assert_between(step, -0.4, 0.05, "on the ground")
	player.global_position = story.to_global(story._prints[0].origin)
	for index: int in 40:
		story._physics_process(0.2)
	assert_between(story.shown, 5, 20, "only a few steps ahead")
