extends GutTest

const ExamConfig = preload("res://scripts/exam_hall/exam_config.gd")
const CONFIG: ExamConfig = preload("res://data/exam_config.tres")


func test_exam_duration_bonus_and_extra_time() -> void:
	assert_eq(CONFIG.duration_seconds, 60)
	assert_eq(CONFIG.first_round_first_correct_bonus_seconds, 10)
	assert_eq(CONFIG.extra_time_seconds, 30)


func test_random_cut_bounds() -> void:
	assert_eq(CONFIG.min_cut_seconds, 10)
	assert_eq(CONFIG.max_cut_seconds, 20)


func test_hints_follow_completed_rounds() -> void:
	assert_eq(CONFIG.desk_hint_after_round, 4)
	assert_eq(CONFIG.inner_voice_hint_after_round, 5)
	assert_eq(CONFIG.paper_removal_after_round, 7)
