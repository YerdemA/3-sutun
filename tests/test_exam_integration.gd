extends GutTest

const HALL: PackedScene = preload("res://scenes/exam_hall/exam_hall.tscn")
const STUDY: PackedScene = preload("res://scenes/exam_hall/study_hall.tscn")


func after_each() -> void:
	GameState.reset()


func _hall() -> Node3D:
	var hall: Node3D = HALL.instantiate()
	add_child_autofree(hall)
	hall.get_node("ExamLoop").set_process(false)
	return hall


func test_inspection_does_not_count_as_writing() -> void:
	var hall: Node3D = _hall()
	var exam: ExamLoop = hall.get_node("ExamLoop")
	var form: CanvasLayer = hall.get_node("AnswerForm")
	var player: CharacterBody3D = hall.get_node("%Player")
	await get_tree().physics_frame
	player.camera.look_at(hall.get_node("%AnswerSheet").global_position)
	hall.set("_inspect", true)
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_true(form.visible)
	assert_eq(form.get_node("%Rows").get_child_count(), exam.questions.size())
	form.close()
	exam.advance(exam.config.duration_seconds)
	assert_eq(exam.state, ExamLoop.State.OVERTIME)
	exam.advance(exam.config.extra_time_seconds)
	assert_eq(exam.state, ExamLoop.State.PASSED)
	assert_false(hall.has_node("Building"))
	await wait_seconds(.2)
	assert_false(hall.get_node("Subtitles").caption.text.is_empty())


func test_submit_and_reset_after_failure() -> void:
	var hall: Node3D = _hall()
	var exam: ExamLoop = hall.get_node("ExamLoop")
	var form: CanvasLayer = hall.get_node("AnswerForm")
	hall.get_node("%AnswerSheet").interact(hall.get_node("%Player"))
	var field: LineEdit = form.get_node("%Rows").get_child(0).get_child(1)
	field.text_submitted.emit(str(exam.questions[0].answer + 1))
	assert_true(field.editable)
	field.text_submitted.emit(str(exam.questions[0].answer))
	assert_true(exam.questions[0].solved)
	assert_false(field.editable)
	assert_true(hall.get_node("Bonus").visible)
	exam.advance(exam.remaining)
	assert_false(form.visible)
	exam.advance(exam.config.round_break_seconds)
	assert_eq(exam.round_index, 2)
	assert_false(hall.get_node("Bonus").visible)


func test_paper_waits_for_footsteps_and_overtime_reacts_to_typing() -> void:
	var hall: Node3D = _hall()
	var exam: ExamLoop = hall.get_node("ExamLoop")
	var paper: StaticBody3D = hall.get_node("%AnswerSheet")
	var start: Vector3 = paper.position
	exam.advance(exam.remaining)
	paper.interact(hall.get_node("%Player"))
	var field: LineEdit = hall.get_node("AnswerForm").get_node("%Rows").get_child(0).get_child(1)
	field.text_changed.emit("1")
	assert_eq(exam.state, ExamLoop.State.BREAK)
	exam.advance(exam.config.round_break_seconds)
	while exam.round_index <= exam.config.paper_removal_after_round:
		exam.touch_paper()
		exam.advance(exam.remaining)
		exam.advance(exam.config.round_break_seconds)
	assert_false(exam.paper_available)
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
