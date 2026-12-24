extends GutTest

const PencilLoop = preload("res://scripts/exam_hall/presentation/pencil_loop.gd")
const HALL: PackedScene = preload("res://scenes/exam_hall/exam_hall.tscn")
const STUDY: PackedScene = preload("res://scenes/exam_hall/study_hall.tscn")


func after_each() -> void:
	GameState.reset()


func _hall() -> Node3D:
	var hall: Node3D = HALL.instantiate()
	add_child_autofree(hall)
	hall.get_node("ExamLoop").set_process(false)
	return hall


func _choice(hall: Node3D, question: int, value: int) -> StaticBody3D:
	var exam: ExamLoop = hall.get_node("ExamLoop")
	var slot: int = exam.questions[question].choices.find(value)
	var found: Array[Node] = hall.get_node("%AnswerSheet/Print").get_children().filter(
		func(node: Node) -> bool: return node.is_in_group("exam_choice")
	)
	return found[question * 4 + slot]


func _wrong(question: ExamQuestion) -> int:
	return question.choices.filter(func(value: int) -> bool: return value != question.answer)[0]


func test_player_starts_seated_and_leans_over_the_paper() -> void:
	var hall: Node3D = _hall()
	var player: CharacterBody3D = hall.get_node("%Player")
	await wait_physics_frames(2)
	assert_eq(player.seat, hall.get_node("%Seat"))
	var upright: float = player.camera.global_position.y
	player.camera.rotation.x = deg_to_rad(-57)
	await wait_seconds(.6)
	assert_lt(player.camera.global_position.y, upright - .04)
	var target: StaticBody3D = _choice(hall, 1, hall.get_node("ExamLoop").questions[1].answer)
	player.camera.look_at(target.global_position)
	await wait_physics_frames(2)
	player.interact()
	assert_true(hall.get_node("ExamLoop").questions[1].solved)
	assert_true(player.get_node("Camera3D/Arm").visible)
	player.camera.rotation.x = 0
	await wait_seconds(.6)
	assert_almost_eq(player.camera.global_position.y, upright, .01)


func test_player_can_leave_the_chair_and_sit_down_again() -> void:
	var hall: Node3D = _hall()
	var player: CharacterBody3D = hall.get_node("%Player")
	await wait_physics_frames(2)
	player.stand_up()
	await wait_seconds(.7)
	assert_null(player.seat)
	assert_almost_eq(player.camera.position, Vector3(0, 1.62, 0), Vector3.ONE * .01)
	assert_false(player.get_node("CollisionShape3D").disabled)
	player.camera.look_at(hall.get_node("%Seat").global_position + Vector3.UP * .7)
	await wait_physics_frames(2)
	player.interact()
	assert_eq(player.seat, hall.get_node("%Seat"))


func test_sitting_from_the_far_side_turns_to_the_front() -> void:
	var hall: Node3D = _hall()
	var player: CharacterBody3D = hall.get_node("%Player")
	player.stand_up()
	await wait_seconds(.7)
	player.rotation.y = PI
	player.sit(hall.get_node("%Seat"))
	await wait_seconds(.8)
	assert_almost_eq(absf(angle_difference(player.rotation.y, 0)), 0.0, .02)


func test_choices_rest_during_the_break() -> void:
	var hall: Node3D = _hall()
	var exam: ExamLoop = hall.get_node("ExamLoop")
	await wait_physics_frames(2)
	var hit: CollisionShape3D = _choice(hall, 0, exam.questions[0].answer).get_node("Hit")
	assert_false(hit.disabled)
	exam.touch_paper()
	exam.advance(exam.remaining)
	await wait_physics_frames(2)
	assert_true(hit.disabled)


func test_looking_at_the_paper_does_not_count_as_writing() -> void:
	var hall: Node3D = _hall()
	var exam: ExamLoop = hall.get_node("ExamLoop")
	hall.get_node("%Player").camera.rotation.x = deg_to_rad(-57)
	await wait_physics_frames(3)
	exam.advance(exam.config.duration_seconds)
	assert_eq(exam.state, ExamLoop.State.OVERTIME)
	exam.advance(exam.config.extra_time_seconds)
	assert_eq(exam.state, ExamLoop.State.PASSED)
	assert_false(hall.has_node("Building"))
	await wait_seconds(.2)
	assert_false(hall.get_node("Subtitles").words.is_empty())


func test_a_wrong_mark_can_be_moved_and_a_new_round_brings_clean_paper() -> void:
	var hall: Node3D = _hall()
	var exam: ExamLoop = hall.get_node("ExamLoop")
	var player: CharacterBody3D = hall.get_node("%Player")
	var question: ExamQuestion = exam.questions[0]
	var wrong: StaticBody3D = _choice(hall, 0, _wrong(question))
	wrong.interact(player)
	assert_false(question.solved)
	assert_eq(wrong.get_child_count(), 3)
	assert_false(hall.get_node("Desks/Desk18/Pencil").visible)
	_choice(hall, 0, question.answer).interact(player)
	assert_true(question.solved)
	exam.advance(exam.remaining)
	exam.advance(exam.config.round_break_seconds)
	assert_eq(exam.round_index, 2)
	assert_true(hall.get_node("Desks/Desk18/Pencil").visible)
	var fresh: Array[Node] = _choice(hall, 0, exam.questions[0].answer).get_children()
	assert_eq(fresh.filter(func(node: Node) -> bool: return node is PencilLoop).size(), 0)


func _count_choices(hall: Node3D) -> int:
	return (
		hall
		. get_node("%AnswerSheet/Print")
		. get_children()
		. filter(func(node: Node) -> bool: return node.is_in_group("exam_choice"))
		. size()
	)


func test_questions_lost_to_the_ink_have_nothing_to_mark() -> void:
	var hall: Node3D = _hall()
	var exam: ExamLoop = hall.get_node("ExamLoop")
	assert_eq(_count_choices(hall), 20)
	for completed: int in exam.config.clean_rounds:
		exam.touch_paper()
		exam.advance(exam.remaining)
		exam.advance(exam.config.round_break_seconds)
	await wait_process_frames(2)
	assert_eq(_count_choices(hall), 16)


func test_paper_waits_for_footsteps_and_overtime_reacts_to_writing() -> void:
	var hall: Node3D = _hall()
	var exam: ExamLoop = hall.get_node("ExamLoop")
	var paper: StaticBody3D = hall.get_node("%AnswerSheet")
	var player: CharacterBody3D = hall.get_node("%Player")
	var start: Vector3 = paper.position
	exam.advance(exam.remaining)
	_choice(hall, 0, exam.questions[0].answer).interact(player)
	assert_eq(exam.state, ExamLoop.State.BREAK)
	exam.advance(exam.config.round_break_seconds)
	while exam.round_index <= exam.config.paper_removal_after_round:
		exam.touch_paper()
		exam.advance(exam.remaining)
		exam.advance(exam.config.round_break_seconds)
	assert_false(exam.paper_available)
	await wait_physics_frames(2)
	assert_eq(_count_choices(hall), 0, "nothing is left that could be marked")
	var delay: float = hall.STYLE.get_meta("paper_delay")
	hall._slide.pause()
	hall._slide.custom_step(delay * .95)
	assert_eq(paper.position, start)
	hall._slide.custom_step(delay * .05 + .4)
	assert_lt(paper.position.z, start.z)
	await wait_seconds(.2)


func test_card_can_be_targeted_under_the_desk() -> void:
	var study: Node3D = STUDY.instantiate()
	add_child_autofree(study)
	await get_tree().physics_frame
	var card: StaticBody3D = study.get_node("Desks/Desk11/StudentCard")
	var player: CharacterBody3D = study.get_node("%Player")
	var eye: Vector3 = Vector3(1.59, 1.62, 4.72)
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		eye, card.global_position, 1
	)
	var hit: Dictionary = study.get_world_3d().direct_space_state.intersect_ray(ray)
	assert_eq(hit.get("collider"), card)
	watch_signals(card)
	card.interact(player)
	assert_signal_emitted_with_parameters(card, "interacted", [player])
	assert_true(GameState.student_card_found)


func test_the_chair_holds_until_the_exam_is_over() -> void:
	var hall: Node3D = _hall()
	var player: CharacterBody3D = hall.get_node("%Player")
	await wait_physics_frames(2)
	watch_signals(player)
	player.try_to_stand()
	assert_eq(player.seat, hall.get_node("%Seat"))
	assert_signal_emit_count(player, "held_back", 1)
	await wait_process_frames(3)
	assert_true(hall.get_node("Subtitles").box.visible, "he knows why")
	hall.get_node("ExamLoop").exam_passed.emit()
	player.try_to_stand()
	assert_null(player.seat)


func test_only_the_own_desk_carries_the_circled_number() -> void:
	var hall: Node3D = _hall()
	var circled: Array[Node] = hall.get_node("Desks").find_children("Ring", "", true, false)
	assert_eq(circled.size(), 1)
	var card: Node3D = circled[0].get_parent()
	assert_eq(card.get_node("Number").text, "306", "the number on the lecture note")
	assert_true(hall.get_node("Desks/Desk18").is_ancestor_of(card))
