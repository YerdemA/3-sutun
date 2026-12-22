extends InteractiveBody

## The paper on the player's desk. Questions are printed on it and the player circles an
## answer right on the paper. It never tells whether an answer was correct.

signal pencil_taken

const STYLE: Resource = preload("res://data/exam_presentation.tres")
const CHOICE: PackedScene = preload("res://scenes/exam_hall/exam_choice.tscn")
const PencilLoop = preload("res://scripts/exam_hall/presentation/pencil_loop.gd")
const INK: Color = Color(0.13, 0.14, 0.17)

@export var first_row: float = -0.112
@export var row_step: float = 0.062
@export var choice_offset: float = 0.027
@export var choice_left: float = -0.094
@export var choice_step: float = 0.063

var _exam: ExamLoop
var _writing: bool = false
var _marks: Dictionary[int, PencilLoop] = {}

@onready var _print: Node3D = $Print


func attach(exam: ExamLoop) -> void:
	_exam = exam
	_exam.round_started.connect(_fill)
	_exam.round_failed.connect(_refresh)
	_exam.exam_passed.connect(_refresh)


## True while the player sits in front of the paper. Otherwise using it means sitting down.
func set_writing(writing: bool) -> void:
	_writing = writing
	_refresh()


func slide_away() -> void:
	_refresh()


func _refresh() -> void:
	var available: bool = _exam == null or _exam.paper_available
	$Hit.set_deferred("disabled", _writing or not available)
	_set_choices(_writing and available and _exam_is_on())


func _exam_is_on() -> bool:
	return _exam and _exam.state in [ExamLoop.State.RUNNING, ExamLoop.State.OVERTIME]


func _set_choices(enabled: bool) -> void:
	for choice: Node in get_tree().get_nodes_in_group("exam_choice"):
		if is_ancestor_of(choice):
			choice.get_node("Hit").set_deferred("disabled", not enabled)


func _fill(_round: int) -> void:
	_marks.clear()
	for old: Node in _print.get_children():
		_print.remove_child(old)
		old.queue_free()
	_write(STYLE.get_meta("title"), Vector2(0, -0.174), 38, HORIZONTAL_ALIGNMENT_CENTER)
	_write(STYLE.get_meta("instructions"), Vector2(0, -0.147), 32, HORIZONTAL_ALIGNMENT_CENTER)
	for index: int in _exam.questions.size():
		_print_question(index, _exam.questions[index], first_row + index * row_step)
	_refresh()


func _print_question(index: int, question: ExamQuestion, row: float) -> void:
	var terms: PackedStringArray = []
	for term: int in question.terms:
		terms.append(str(term))
	var separator: String = STYLE.get_meta("separator")
	var text: String = STYLE.get_meta("pattern") % [index + 1, separator.join(terms)]
	_write(text, Vector2(-0.122, row), 40, HORIZONTAL_ALIGNMENT_LEFT)
	if not question.solvable:
		var blot: Node3D = $Blot.duplicate()
		blot.position = Vector3(0.02, 0.0093, row + choice_offset * 0.6)
		blot.show()
		_print.add_child(blot)
		return
	var letters: PackedStringArray = STYLE.get_meta("letters")
	for slot: int in question.choices.size():
		var choice: StaticBody3D = CHOICE.instantiate()
		choice.position = Vector3(choice_left + slot * choice_step, 0.009, row + choice_offset)
		choice.get_node("Text").text = (
			STYLE.get_meta("choice") % [letters[slot], question.choices[slot]]
		)
		choice.connect("interacted", _on_choice_used.bind(index, slot, choice))
		_print.add_child(choice)


func _write(text: String, at: Vector2, size: int, side: HorizontalAlignment) -> void:
	var label: Label3D = Label3D.new()
	label.text = text
	label.font_size = size
	label.pixel_size = 0.0005
	label.modulate = INK
	label.outline_size = 0
	label.horizontal_alignment = side
	label.rotation.x = -PI / 2
	label.position = Vector3(at.x, 0.009, at.y)
	_print.add_child(label)


func _on_choice_used(_actor: Node3D, index: int, slot: int, choice: Node3D) -> void:
	if not _exam.paper_available or not _exam_is_on():
		return
	var old: PencilLoop = _marks.get(index)
	if old and old.get_parent() == choice:
		return
	if old:
		old.rub_out()
	var mark: PencilLoop = PencilLoop.new()
	mark.position.y = 0.0006
	choice.add_child(mark)
	mark.draw(index * 7 + slot)
	_marks[index] = mark
	pencil_taken.emit()
	_exam.submit_answer(index, _exam.questions[index].choices[slot])
