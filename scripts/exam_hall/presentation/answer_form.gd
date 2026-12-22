extends CanvasLayer

const STYLE: Resource = preload("res://data/exam_presentation.tres")

var _exam: ExamLoop
var _answers: Array[LineEdit] = []
var _marks: Array[Label] = []
var _actor: CharacterBody3D
var _mouse_mode: Input.MouseMode
var _pitch: float


func attach(exam: ExamLoop) -> void:
	_exam = exam
	_exam.round_started.connect(_fill)
	_exam.round_failed.connect(close)
	_exam.exam_passed.connect(close)
	_exam.answer_checked.connect(_mark)
	%Title.text = STYLE.get_meta("title")
	%Prompt.text = STYLE.get_meta("instructions")
	%Close.text = STYLE.get_meta("close")
	%Close.pressed.connect(close)


func open(actor: CharacterBody3D) -> void:
	if visible or not _exam.paper_available:
		return
	if _exam.state not in [ExamLoop.State.RUNNING, ExamLoop.State.OVERTIME]:
		return
	_actor = actor
	_pitch = _actor.camera.rotation.x
	_actor.camera.rotation.x = 0
	_mouse_mode = Input.mouse_mode
	_actor.set_process_unhandled_input(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	show()
	for answer: LineEdit in _answers:
		if answer.editable:
			answer.grab_focus()
			break


func close() -> void:
	if not visible:
		return
	hide()
	if is_instance_valid(_actor):
		_actor.camera.rotation.x = _pitch
		_actor.set_process_unhandled_input(true)
		Input.mouse_mode = _mouse_mode


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func _fill(_round: int) -> void:
	close()
	for row: Node in %Rows.get_children():
		row.free()
	_answers.clear()
	_marks.clear()
	for i: int in _exam.questions.size():
		var question: ExamQuestion = _exam.questions[i]
		var terms: PackedStringArray = []
		for term: int in question.terms:
			terms.append(str(term))
		if not question.solvable:
			terms.resize(2)
			terms.append(STYLE.get_meta("ink"))
		var separator: String = STYLE.get_meta("separator")
		var row: HBoxContainer = HBoxContainer.new()
		%Rows.add_child(row)
		var label: Label = Label.new()
		label.text = STYLE.get_meta("pattern") % [i + 1, separator.join(terms)]
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.add_theme_color_override("font_color", Color("253740"))
		row.add_child(label)
		var answer: LineEdit = LineEdit.new()
		var rule: StyleBoxFlat = StyleBoxFlat.new()
		rule.bg_color = Color("fbf4df")
		rule.border_width_bottom = 2
		rule.border_color = Color("8c9c98")
		answer.add_theme_stylebox_override("normal", rule)
		answer.add_theme_stylebox_override("read_only", rule)
		answer.add_theme_color_override("font_color", Color("183757"))
		answer.add_theme_color_override("font_uneditable_color", Color("126451"))
		answer.add_theme_color_override("caret_color", Color("183757"))
		answer.alignment = HORIZONTAL_ALIGNMENT_CENTER
		answer.custom_minimum_size = Vector2(78, 36)
		answer.max_length = 8
		row.add_child(answer)
		_answers.append(answer)
		answer.text_changed.connect(_writing)
		answer.text_submitted.connect(_submit.bind(i))
		var mark: Label = Label.new()
		mark.custom_minimum_size.x = 95
		row.add_child(mark)
		_marks.append(mark)


func _writing(value: String) -> void:
	if visible and not value.is_empty():
		_exam.touch_paper()


func _submit(value: String, index: int) -> void:
	if visible and value.is_valid_int():
		_exam.submit_answer(index, int(value))


func _mark(index: int, correct: bool) -> void:
	var answer: LineEdit = _answers[index]
	var mark: Label = _marks[index]
	mark.text = STYLE.get_meta("correct" if correct else "retry")
	mark.add_theme_color_override("font_color", Color("126451" if correct else "9b322b"))
	answer.editable = not correct
	if not correct:
		answer.select_all()
	elif index + 1 < _answers.size():
		_answers[index + 1].grab_focus()
