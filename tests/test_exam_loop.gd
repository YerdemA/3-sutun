extends GutTest

var exam: ExamLoop


func before_each() -> void:
	exam = ExamLoop.new()
	exam.rng.seed = 7
	add_child_autofree(exam)
	exam.set_process(false)
	watch_signals(exam)
	exam.start_exam()


func _solve(id: int) -> bool:
	return exam.submit_answer(id, exam.questions[id].answer)


func _fail_current_round() -> void:
	exam.touch_paper()
	exam.advance(exam.config.duration_seconds)
	exam.advance(exam.config.round_break_seconds)


func test_leaving_the_paper_alone_passes_after_extra_time() -> void:
	exam.advance(exam.config.duration_seconds)
	assert_signal_emitted(exam, "overtime_started")
	assert_signal_not_emitted(exam, "exam_passed")
	exam.advance(exam.config.extra_time_seconds)
	assert_signal_emitted(exam, "exam_passed")
	assert_signal_emitted_with_parameters(exam, "voice_requested", [&"exam_acceptance"])


func test_touching_the_paper_restarts_the_exam() -> void:
	_fail_current_round()
	assert_signal_emitted(exam, "round_failed")
	assert_signal_not_emitted(exam, "overtime_started")
	assert_eq(exam.round_index, 2)
	assert_eq(exam.remaining, float(exam.config.duration_seconds))


func test_solving_in_extra_time_restarts_the_exam() -> void:
	exam.advance(exam.config.duration_seconds)
	_solve(0)
	assert_signal_emitted(exam, "round_failed")
	exam.advance(exam.config.round_break_seconds)
	assert_eq(exam.round_index, 2)
	assert_signal_not_emitted(exam, "exam_passed")


func test_only_the_very_first_correct_answer_adds_time() -> void:
	assert_true(_solve(0))
	assert_eq(exam.remaining, 70.0)
	assert_signal_emit_count(exam, "bonus_granted", 1)
	assert_true(_solve(1))
	assert_eq(exam.remaining, 70.0, "a cut must never look like a jump")
	assert_signal_emit_count(exam, "bonus_granted", 1)


func test_cut_speeds_up_the_clock_and_stays_in_range() -> void:
	_solve(0)
	_solve(1)
	exam.advance(1.0)
	assert_signal_emitted_with_parameters(exam, "time_changed", [66.0, 4.0])
	for second: int in range(29):
		exam.advance(1.0)
	var cut: float = 70.0 - 30.0 - exam.remaining
	assert_between(cut, float(exam.config.min_cut_seconds), float(exam.config.max_cut_seconds))
	exam.advance(1.0)
	assert_signal_emitted_with_parameters(exam, "time_changed", [exam.remaining, 1.0])


func test_wrong_answer_changes_no_time_and_can_be_retried() -> void:
	assert_false(exam.submit_answer(0, exam.questions[0].answer + 1))
	assert_eq(exam.remaining, float(exam.config.duration_seconds))
	assert_true(_solve(0))
	assert_false(_solve(0), "a solved question must not cut time twice")


func test_the_first_papers_are_clean_and_later_ones_lose_a_question_each_round() -> void:
	assert_eq(exam.questions.size(), 5)
	assert_eq(exam.damage(), 0.0)
	var worn: float = 0.0
	for completed: int in range(7):
		var lost: int = clampi(completed + 1 - exam.config.clean_rounds, 0, 5)
		for slot: int in range(5):
			assert_eq(exam.questions[slot].solvable, slot < 5 - lost, "round %d" % exam.round_index)
		if completed > 0:
			assert_gt(exam.damage(), worn)
		worn = exam.damage()
		_fail_current_round()


func test_a_solved_paper_does_not_keep_the_player_waiting() -> void:
	for slot: int in range(5):
		_solve(slot)
	var waited: int = 0
	while exam.state == ExamLoop.State.RUNNING:
		exam.advance(1.0)
		waited += 1
	assert_lt(waited, 25)


func test_the_hall_calms_down_only_while_the_paper_is_left_alone() -> void:
	exam.advance(exam.config.calm_after_seconds)
	assert_eq(exam.calm(), 0.0)
	exam.advance(exam.config.calm_full_seconds - exam.config.calm_after_seconds)
	assert_eq(exam.calm(), 1.0)
	exam.touch_paper()
	assert_eq(exam.calm(), 0.0)


func test_hints_arrive_only_after_their_round() -> void:
	for completed: int in range(10):
		_fail_current_round()
		var expected: int = int(completed >= 3) + int(completed >= 4) + int(completed >= 6)
		assert_signal_emit_count(exam, "hint_triggered", expected)
	assert_false(exam.paper_available)
	exam.touch_paper()
	assert_false(_solve(0))
	exam.advance(exam.config.duration_seconds)
	exam.advance(exam.config.extra_time_seconds)
	assert_signal_emitted(exam, "exam_passed")


func test_outburst_comes_once_in_round_three_or_four() -> void:
	_fail_current_round()
	_fail_current_round()
	assert_signal_not_emitted(exam, "voice_requested")
	_fail_current_round()
	_fail_current_round()
	assert_signal_emit_count(exam, "voice_requested", 1)
	assert_signal_emitted_with_parameters(exam, "voice_requested", [&"exam_outburst"])


func test_pressure_rises_to_its_limit() -> void:
	assert_eq(exam.pressure(), 0.0)
	var previous: float = 0.0
	for completed: int in range(9):
		_fail_current_round()
		assert_gte(exam.pressure(), previous)
		previous = exam.pressure()
	assert_eq(previous, 1.0)


func test_papers_never_repeat_a_question() -> void:
	var seen: Dictionary[String, bool] = {}
	var bank: QuestionBank = QuestionBank.new(exam.rng)
	for index: int in range(1, 31):
		for question: ExamQuestion in bank.create_paper(index):
			assert_false(seen.has(question.key()), question.key())
			seen[question.key()] = true


func test_every_question_offers_four_distinct_choices_with_the_answer() -> void:
	var bank: QuestionBank = QuestionBank.new(exam.rng)
	for index: int in range(1, 21):
		for question: ExamQuestion in bank.create_paper(index):
			assert_eq(question.choices.size(), 4)
			assert_eq(question.choices.count(question.answer), 1)
			for choice: int in question.choices:
				assert_eq(question.choices.count(choice), 1, str(question.choices))
