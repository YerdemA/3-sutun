class_name ExamLoop
extends Node

## Rules of the endless exam. Holds no visuals: the hall scene listens to the signals.
## The only way out is to leave the paper alone for the full time and the extra time.

signal round_started(index: int)
## `rate` is the clock speed: 1 is normal, higher while a hidden cut is paid off.
signal time_changed(remaining: float, rate: float)
signal bonus_granted(seconds: int)
signal answer_checked(question_id: int, correct: bool)
signal overtime_started
## Follows `round_started`, so the paper is on the desk before it slides away.
signal hint_triggered(id: StringName)
## `line_id` is a dialogue line ID.
signal voice_requested(line_id: StringName)
signal round_failed
signal exam_passed

enum State { IDLE, RUNNING, OVERTIME, BREAK, PASSED }

const ExamConfig = preload("res://scripts/exam_hall/exam_config.gd")
const HINT_DESK: StringName = &"desk"
const HINT_VOICE: StringName = &"inner_voice"
const HINT_PAPER: StringName = &"paper_removal"
const LINE_OUTBURST: StringName = &"exam_outburst"
const LINE_HINT: StringName = &"exam_hint"
const LINE_ACCEPTANCE: StringName = &"exam_acceptance"

@export var config: ExamConfig = preload("res://data/exam_config.tres")

var state: State = State.IDLE
var round_index: int = 0
var remaining: float = 0.0
var questions: Array[ExamQuestion] = []
var paper_available: bool = true
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _bank: QuestionBank
var _touched: bool = false
var _bonus_given: bool = false
var _pending_cut: float = 0.0
var _outburst_round: int = 0
var _untouched: float = 0.0


func _process(delta: float) -> void:
	advance(delta)


func start_exam() -> void:
	if state != State.IDLE:
		return
	_bank = QuestionBank.new(rng)
	_outburst_round = rng.randi_range(config.outburst_min_round, config.outburst_max_round)
	_start_round()


## Call when the player starts writing. Looking at the paper is always allowed.
func touch_paper() -> void:
	if not paper_available:
		return
	_untouched = 0.0
	if state == State.RUNNING:
		_touched = true
	elif state == State.OVERTIME:
		_fail_round()


## Returns true when the answer is correct. Wrong answers can be tried again.
func submit_answer(question_id: int, answer: int) -> bool:
	if not paper_available or state not in [State.RUNNING, State.OVERTIME]:
		return false
	if question_id < 0 or question_id >= questions.size():
		return false
	touch_paper()
	if state != State.RUNNING:
		return false
	var question: ExamQuestion = questions[question_id]
	if question.solved:
		return false
	var correct: bool = question.solvable and answer == question.answer
	question.solved = correct
	if correct:
		_apply_time_effect()
		if _is_done():
			_pending_cut = maxf(remaining - config.solved_seconds, 0.0)
	answer_checked.emit(question_id, correct)
	return correct


## 0 in the first round, 1 from `full_pressure_round` on.
func pressure() -> float:
	return clampf(float(round_index - 1) / float(maxi(config.full_pressure_round - 1, 1)), 0.0, 1.0)


## Rises from 0 to 1 while the paper is left alone. The hall answers to it.
func calm() -> float:
	if state == State.PASSED:
		return 1.0
	return smoothstep(config.calm_after_seconds, config.calm_full_seconds, _untouched)


## 0 for a clean paper, 1 for one that is hardly a paper any more.
func damage() -> float:
	return clampf(float(round_index - 1) / maxi(config.ruined_round - 1, 1), 0.0, 1.0)


## The ink takes more of the questions every round, and in the ruined round all of them.
func _lost_questions() -> int:
	if round_index <= config.clean_rounds:
		return 0
	return ceili(damage() * QuestionBank.QUESTION_COUNT)


## Nothing is left on the paper that could be solved.
func _is_done() -> bool:
	return questions.all(
		func(question: ExamQuestion) -> bool: return question.solved or not question.solvable
	)


func advance(delta: float) -> void:
	match state:
		State.RUNNING, State.OVERTIME:
			_tick(delta)
		State.BREAK:
			remaining -= delta
			if remaining <= 0.0:
				_start_round()


func _tick(delta: float) -> void:
	_untouched += delta
	var rate: float = 1.0
	var elapsed: float = delta
	if _pending_cut > 0.0:
		rate = config.cut_clock_rate
		var paid: float = minf(_pending_cut, delta * (rate - 1.0))
		_pending_cut -= paid
		elapsed += paid
	remaining = maxf(remaining - elapsed, 0.0)
	time_changed.emit(remaining, rate)
	if remaining <= 0.0:
		_finish_time()


func _finish_time() -> void:
	if state == State.OVERTIME:
		state = State.PASSED
		voice_requested.emit(LINE_ACCEPTANCE)
		exam_passed.emit()
	elif _touched:
		_fail_round()
	else:
		state = State.OVERTIME
		remaining = config.extra_time_seconds
		overtime_started.emit()


func _start_round() -> void:
	round_index += 1
	state = State.RUNNING
	remaining = config.duration_seconds
	_touched = false
	_untouched = 0.0
	_pending_cut = 0.0
	questions = _bank.create_paper(round_index, _lost_questions())
	round_started.emit(round_index)
	_give_hint(round_index - 1)


func _give_hint(completed_rounds: int) -> void:
	if completed_rounds == config.desk_hint_after_round:
		hint_triggered.emit(HINT_DESK)
	elif completed_rounds == config.inner_voice_hint_after_round:
		hint_triggered.emit(HINT_VOICE)
		voice_requested.emit(LINE_HINT)
	elif completed_rounds == config.paper_removal_after_round:
		paper_available = false
		hint_triggered.emit(HINT_PAPER)


func _apply_time_effect() -> void:
	if round_index == 1 and not _bonus_given:
		_bonus_given = true
		var bonus: int = config.first_round_first_correct_bonus_seconds
		remaining += bonus
		bonus_granted.emit(bonus)
	else:
		_pending_cut += rng.randi_range(config.min_cut_seconds, config.max_cut_seconds)


func _fail_round() -> void:
	state = State.BREAK
	remaining = config.round_break_seconds
	round_failed.emit()
	if round_index == _outburst_round:
		voice_requested.emit(LINE_OUTBURST)
