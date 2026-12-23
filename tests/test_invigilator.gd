extends GutTest

const EXAM: PackedScene = preload("res://scenes/exam_hall/exam_hall.tscn")

var hall: Node3D
var exam: ExamLoop
var body: StaticBody3D
var player: CharacterBody3D


func before_each() -> void:
	hall = add_child_autofree(EXAM.instantiate())
	exam = hall.get_node("ExamLoop")
	exam.set_process(false)
	body = hall.get_node("Invigilator")
	body.set_physics_process(false)
	player = hall.get_node("%Player")


func after_each() -> void:
	GameState.reset()


## Bends over the paper with the eyes on it.
func _read_paper() -> void:
	player.camera.rotation.x = deg_to_rad(-57)
	await wait_seconds(0.6)
	player.camera.look_at(hall.get_node("%AnswerSheet").global_position)
	await wait_physics_frames(1)


func test_every_step_leaves_a_print_between_the_desks() -> void:
	var space: PhysicsDirectSpaceState3D = hall.get_world_3d().direct_space_state
	await wait_physics_frames(2)
	for i: int in 90:
		var before: Vector3 = body.position
		body._step()
		assert_lt(before.distance_to(body.position), body.stride + 0.01)
		var query: PhysicsPointQueryParameters3D = PhysicsPointQueryParameters3D.new()
		query.position = body.global_position + Vector3.UP * 0.4
		query.exclude = [body.get_rid()]
		assert_eq(
			space.intersect_point(query).size(), 0, "walks through a desk: %s" % body.position
		)
	assert_eq(body.get_node("Prints").shown(), body.get_node("Prints").count)


func test_nobody_walks_through_it() -> void:
	player.stand_up()
	await wait_seconds(0.7)
	player.global_position = hall.to_global(body.position + Vector3(0, 0.01, 1.2))
	await wait_physics_frames(3)
	var hit: KinematicCollision3D = player.move_and_collide(Vector3(0, 0, -1.2), true)
	assert_not_null(hit)
	assert_eq(hit.get_collider(), body)


func test_it_stops_in_front_of_the_player() -> void:
	player.stand_up()
	await wait_seconds(0.7)
	player.global_position = hall.to_global(body.position + Vector3(0, 0.01, 2.0))
	for i: int in 12:
		body._step()
	assert_gt(body.position.distance_to(hall.to_local(player.global_position)), body.respect - 0.02)


func test_legs_stand_there_only_while_the_eyes_are_on_the_paper() -> void:
	var legs: Node3D = body.get_node("Legs")
	assert_false(legs.visible)
	await _read_paper()
	var seen: Array[Vector3] = []
	for visit: int in 4:
		body._physics_process(0.01)
		body._physics_process(body.comes_after.x + 0.1)
		assert_true(legs.visible)
		assert_does_not_have(seen.slice(-1), body.position, "never twice the same place")
		seen.append(body.position)
		player.camera.rotation.x = 0.0
		await wait_seconds(0.1)
		body._physics_process(0.01)
		await wait_seconds(body.vanish_seconds + 0.1)
		assert_false(legs.visible)
		await _read_paper()


func test_it_waits_beside_the_desk_after_the_paper_is_taken() -> void:
	exam.hint_triggered.emit(&"paper_removal")
	for i: int in 60:
		body._step()
	assert_lt(body.global_position.distance_to(hall.get_node("%Seat").global_position), 1.1)
	exam.round_started.emit(12)
	assert_null(body._visit)


func test_it_leaves_by_the_door_when_the_exam_is_over() -> void:
	exam.exam_passed.emit()
	for i: int in 60:
		body._step()
	assert_lt(body.global_position.distance_to(hall.get_node("WayOut").global_position), 1.2)
	await wait_physics_frames(1)
	assert_true(body.get_node("Shape").disabled)


func test_papers_fall_while_the_own_one_is_left_alone() -> void:
	var sheets: Node = hall.get_node("FallingSheets")
	exam.advance(exam.config.calm_full_seconds)
	sheets._process(0.0)
	assert_eq(sheets.fallen, sheets._sheets.size())
	await wait_seconds(sheets.fall_seconds + 0.2)
	assert_lt(sheets._sheets[0].position.y, 0.05)
	exam.round_started.emit(2)
	assert_almost_eq(sheets._sheets[0].position.y, 0.759, 0.001)


func test_the_player_never_gets_up_into_it() -> void:
	body.position = body._local(player.seat.exit.global_position)
	player.stand_up()
	var feet: Vector3 = body._local(player.global_position)
	assert_gt(body.position.distance_to(feet), body.respect)


func test_a_player_in_front_of_the_door_does_not_lock_it_in() -> void:
	player.stand_up()
	body._on_exam_passed()
	body.set_physics_process(true)
	for i: int in 200:
		if not body.is_physics_processing():
			break
		player.global_position = hall.to_global(body.position.move_toward(body._target(), 0.7))
		body._step()
	assert_false(body.is_physics_processing(), "gone, although the way was blocked")
