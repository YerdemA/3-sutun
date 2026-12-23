extends GutTest

const DORM: PackedScene = preload("res://scenes/room/dorm_room.tscn")
const STUDY: PackedScene = preload("res://scenes/exam_hall/study_hall.tscn")

var dorm: Node3D
var player: CharacterBody3D


func before_each() -> void:
	GameState.reset()


func after_each() -> void:
	GameState.reset()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _open_dorm() -> void:
	dorm = add_child_autofree(DORM.instantiate())
	player = dorm.get_node("%Player")
	player.set_physics_process(false)
	await wait_physics_frames(3)


## From one metre in front of the open door to just behind its threshold.
func _walk_through(passage: Passage) -> void:
	passage.near_door.toggle()
	for depth: float in [1.0, 0.3, -0.05]:
		player.global_position = passage._near * Vector3(0.1, 0.01, depth)
		player.global_rotation.y = passage._near.basis.get_euler().y
		await wait_physics_frames(2)


func _way() -> Node:
	return dorm.get_node("Stress/Way")


func _passage() -> Passage:
	return _way().get_children().back()


func test_the_whole_first_chapter_is_walked_without_changing_the_scene() -> void:
	await _open_dorm()
	var stress: Node = dorm.get_node("Stress")
	while stress.calendar.running:
		stress.calendar.touch()
	await _walk_through(_passage())
	assert_lt(player.global_position.distance_to(_way().study.global_position), 9.0)
	_way().study.get_node("Seating")._open()
	await _walk_through(_passage())
	assert_lt(player.global_position.distance_to(_way().exam.global_position), 9.0)
	GameState.finish_chapter(GameState.Chapter.STRESS)
	_way().exam.get_node("Story").way_open.emit()
	await _walk_through(_passage())
	assert_lt(player.global_position.length(), 6.0, "in the own room")
	assert_true(dorm.get_node("Interior").visible)
	assert_true(dorm.get_node("WindowView").is_processing(), "the pillar waits to be seen")


func test_the_view_through_the_door_keeps_every_offset() -> void:
	await _open_dorm()
	var stress: Node = dorm.get_node("Stress")
	while stress.calendar.running:
		stress.calendar.touch()
	var passage: Passage = _passage()
	var shift: Transform3D = passage.shift()
	assert_almost_eq(shift * passage._near.origin, passage._far.origin, Vector3.ONE * 0.001)
	assert_almost_eq(shift.basis.determinant(), 1.0, 0.001)
	assert_almost_eq(shift.basis * Vector3.UP, Vector3.UP, Vector3.ONE * 0.001)


func test_the_door_shuts_behind_the_player_only_unseen() -> void:
	await _open_dorm()
	var stress: Node = dorm.get_node("Stress")
	while stress.calendar.running:
		stress.calendar.touch()
	var passage: Passage = _passage()
	await _walk_through(passage)
	player.global_position = _way().study.to_global(Vector3(-4.0, 0.01, 2.0))
	player.global_rotation.y = PI
	await wait_physics_frames(3)
	assert_false(passage.finished, "the player looks at it")
	player.global_rotation.y = 0.0
	await wait_physics_frames(3)
	assert_true(passage.finished)
	assert_true(passage.far_door.visible)
	assert_false(passage.near_door.is_open())


func test_the_plan_can_be_taken_from_the_front_of_its_desk() -> void:
	var study: Node3D = add_child_autofree(STUDY.instantiate())
	var visitor: CharacterBody3D = study.get_node("%Player")
	visitor.set_physics_process(false)
	var plan: Node3D = study.get_node("Desks/Desk10/Plan")
	for spot: Vector3 in [Vector3(-3.05, 0.01, 5.0), Vector3(-3.3, 0.01, 5.1)]:
		visitor.global_position = spot
		visitor.get_node("Camera3D").look_at(plan.global_position)
		await wait_physics_frames(2)
		assert_eq(visitor._looked_at(), plan)
