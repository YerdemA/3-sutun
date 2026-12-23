extends InteractiveBody

## The paper on the player's desk. Questions are printed on it and the player circles an
## answer right on the paper. It never tells whether an answer was correct.

signal pencil_taken

const STYLE: Resource = preload("res://data/exam_presentation.tres")
const CHOICE: PackedScene = preload("res://scenes/exam_hall/exam_choice.tscn")
const PencilLoop = preload("res://scripts/exam_hall/presentation/pencil_loop.gd")
const INK: Color = Color(0.13, 0.14, 0.17)
const SURFACE: Shader = preload("res://shaders/exam_paper.gdshader")
## The lower edge of the paper, seen from its middle.
const EDGE: float = 0.195

@export var first_row: float = -0.112
@export var row_step: float = 0.062
@export var choice_offset: float = 0.027
@export var choice_left: float = -0.094
@export var choice_step: float = 0.063
## How far the print doubles and how pale it gets on the worst paper.
@export var ghost_shift: float = 0.0042
@export var ghost_count: int = 4
@export var palest: float = 0.34

var _exam: ExamLoop
var _writing: bool = false
var _marks: Dictionary[int, PencilLoop] = {}
var _surface: ShaderMaterial = ShaderMaterial.new()

@onready var _print: Node3D = $Print


func _ready() -> void:
	_surface.shader = SURFACE
	for part: MeshInstance3D in $Sheet.find_children("*", "MeshInstance3D", true, false):
		part.material_override = _surface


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
	_wear_out()
	_write(STYLE.get_meta("title"), Vector2(0, -0.174), 38, HORIZONTAL_ALIGNMENT_CENTER)
	_write(STYLE.get_meta("instructions"), Vector2(0, -0.147), 32, HORIZONTAL_ALIGNMENT_CENTER)
	for index: int in _exam.questions.size():
		_print_question(index, _exam.questions[index], first_row + index * row_step)
	_refresh()


## What the rounds before have done to the paper.
func _wear_out() -> void:
	var lost: int = (
		_exam
		. questions
		. filter(func(question: ExamQuestion) -> bool: return not question.solvable)
		. size()
	)
	var count: int = _exam.questions.size()
	var inked: float = first_row + (count - lost) * row_step - row_step * 0.3
	# The ink comes first, a round later the same row is torn off.
	var torn: float = first_row + (count - lost + 1) * row_step
	_surface.set_shader_parameter("damage", _exam.damage())
	_surface.set_shader_parameter("ink_from", inked if lost > 0 else 1.0)
	_surface.set_shader_parameter("tear_from", torn if lost > 1 else 1.0)
	_surface.set_shader_parameter("seed", float(_exam.round_index) * 1.7)


## The lower the row, the sooner it blurs.
func _blur_of(index: int) -> float:
	var share: float = float(index + 1) / _exam.questions.size()
	return clampf(_exam.damage() * (0.7 + share), 0.0, 1.0)


func _print_question(index: int, question: ExamQuestion, row: float) -> void:
	var terms: PackedStringArray = []
	for term: int in question.terms:
		terms.append(str(term))
	var separator: String = STYLE.get_meta("separator")
	var text: String = STYLE.get_meta("pattern") % [index + 1, separator.join(terms)]
	var blur: float = _blur_of(index)
	if not question.solvable:
		# Some of it still shows through the ink, nothing is left on the torn part.
		if index == _first_lost():
			_write(text, Vector2(-0.122, row), 40, HORIZONTAL_ALIGNMENT_LEFT, blur)
		return
	_write(text, Vector2(-0.122, row), 40, HORIZONTAL_ALIGNMENT_LEFT, blur)
	var letters: PackedStringArray = STYLE.get_meta("letters")
	for slot: int in question.choices.size():
		var choice: StaticBody3D = CHOICE.instantiate()
		choice.position = Vector3(choice_left + slot * choice_step, 0.009, row + choice_offset)
		choice.get_node("Text").text = (
			STYLE.get_meta("choice") % [letters[slot], question.choices[slot]]
		)
		_soften(choice.get_node("Text"), blur)
		choice.connect("interacted", _on_choice_used.bind(index, slot, choice))
		_print.add_child(choice)


func _first_lost() -> int:
	for index: int in _exam.questions.size():
		if not _exam.questions[index].solvable:
			return index
	return _exam.questions.size()


## The print doubles and fades like after water.
func _soften(label: Label3D, blur: float) -> void:
	if blur < 0.05:
		return
	label.modulate.a = lerpf(1.0, palest, blur)
	for index: int in ghost_count:
		var ghost: Label3D = label.duplicate()
		var away: Vector2 = Vector2.from_angle(TAU * index / ghost_count + 0.6)
		away *= ghost_shift * blur * (0.6 + 0.4 * (index % 2))
		ghost.name = "Ghost%d" % index
		ghost.modulate.a = lerpf(0.0, palest * 0.8, blur)
		ghost.position += Vector3(away.x, 0.0001 * (index + 1), away.y)
		label.get_parent().add_child(ghost)


func _write(
	text: String, at: Vector2, size: int, side: HorizontalAlignment, blur: float = 0.0
) -> void:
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
	_soften(label, blur)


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
