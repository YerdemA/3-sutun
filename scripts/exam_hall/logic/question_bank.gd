class_name QuestionBank
extends RefCounted

## Builds number-row questions. Later questions and later rounds use harder patterns.

const QUESTION_COUNT: int = 5
const TERM_COUNT: int = 5
const CHOICE_COUNT: int = 4
const MAX_TRIES: int = 200

var _rng: RandomNumberGenerator
var _used: Dictionary[String, bool] = {}


func _init(rng: RandomNumberGenerator) -> void:
	_rng = rng


## The last `lost` questions cannot be read any more.
func create_paper(round_index: int, lost: int = 0) -> Array[ExamQuestion]:
	var paper: Array[ExamQuestion] = []
	for slot: int in range(QUESTION_COUNT):
		var question: ExamQuestion = _create_unused(slot, round_index)
		question.solvable = slot < QUESTION_COUNT - lost
		question.choices = _create_choices(question)
		paper.append(question)
	return paper


func _create_unused(slot: int, round_index: int) -> ExamQuestion:
	var question: ExamQuestion
	for attempt: int in range(MAX_TRIES):
		question = _create(slot, round_index + attempt / 20)
		if not _used.has(question.key()):
			break
	_used[question.key()] = true
	return question


## Wrong options are near misses, like a slip in the pattern.
func _create_choices(question: ExamQuestion) -> Array[int]:
	var last_gap: int = question.answer - question.terms[-1]
	var choices: Array[int] = [question.answer]
	var step: int = 1
	for miss: int in [question.terms[-1] - question.terms[-2] - last_gap, 2, -2, 1, -1]:
		var value: int = question.answer + miss
		if choices.size() < CHOICE_COUNT and value > 0 and value not in choices:
			choices.append(value)
	while choices.size() < CHOICE_COUNT:
		step += 1
		if question.answer + step not in choices:
			choices.append(question.answer + step)
	for index: int in range(choices.size() - 1, 0, -1):
		var other: int = _rng.randi_range(0, index)
		var held: int = choices[index]
		choices[index] = choices[other]
		choices[other] = held
	return choices


func _create(slot: int, round_index: int) -> ExamQuestion:
	var spread: int = 4 + round_index
	match mini(slot, 4):
		0:
			return _steps(_rng.randi_range(1, 9 + spread), _rng.randi_range(2, 5 + spread), 0)
		1:
			return _steps(_rng.randi_range(1, 6 + spread), _rng.randi_range(1, 6 + spread), 2)
		2:
			return _multiply_add(_rng.randi_range(1, 3 + round_index), _rng.randi_range(1, spread))
		3:
			return _sum_of_two(_rng.randi_range(1, spread), _rng.randi_range(2, 4 + spread))
		_:
			return _steps(_rng.randi_range(3, 9 + spread), _rng.randi_range(3, 9), spread)


## The gap between numbers grows by `growth` each time. 2, 6, 12, 20 has growth 2.
func _steps(start: int, gap: int, growth: int) -> ExamQuestion:
	var row: Array[int] = [start]
	for index: int in range(TERM_COUNT):
		row.append(row[-1] + gap + growth * index)
	return _from_row(row)


## Each number is twice the previous one plus a constant.
func _multiply_add(start: int, addend: int) -> ExamQuestion:
	var row: Array[int] = [start]
	for index: int in range(TERM_COUNT):
		row.append(row[-1] * 2 + addend)
	return _from_row(row)


## Each number is the sum of the two before it.
func _sum_of_two(first: int, second: int) -> ExamQuestion:
	var row: Array[int] = [first, second]
	while row.size() <= TERM_COUNT:
		row.append(row[-1] + row[-2])
	return _from_row(row)


func _from_row(row: Array[int]) -> ExamQuestion:
	var next: int = row.pop_back()
	return ExamQuestion.new(row, next)
