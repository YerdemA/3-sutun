extends Node

## While the player leaves the own paper alone, the papers on the other desks let go as
## well: one after the other they slide to the floor. Nobody says what that means.

@export var desks: Node3D
@export var own_desk: Node3D
@export var fall_seconds: float = 1.7
@export var slide: float = 0.62

var fallen: int = 0

var _exam: ExamLoop
var _sheets: Array[Node3D] = []
var _homes: Array[Transform3D] = []
var _falls: Dictionary[Node3D, Tween] = {}


func _ready() -> void:
	set_process(false)
	for desk: Node3D in desks.get_children():
		# Only what the player has in front of the eyes.
		if desk != own_desk and desk.position.z < own_desk.position.z - 0.5:
			_sheets.append(desk.get_node("Paper"))
	_sheets.sort_custom(func(a: Node3D, b: Node3D) -> bool: return _distance(a) < _distance(b))
	for sheet: Node3D in _sheets:
		_homes.append(sheet.transform)


func attach(exam: ExamLoop) -> void:
	_exam = exam
	exam.round_started.connect(_on_round_started)
	set_process(true)


func _process(_delta: float) -> void:
	while fallen < int(_exam.calm() * _sheets.size()):
		_let_go(_sheets[fallen], fallen)
		fallen += 1


func _let_go(sheet: Node3D, index: int) -> void:
	var side: float = 1.0 if index % 2 else -1.0
	var home: Vector3 = sheet.position
	var edge: Vector3 = home + Vector3(side * slide, 0.0, 0.06)
	var floor_spot: Vector3 = Vector3(side * (slide + 0.34), 0.012, 0.1 + 0.05 * (index % 3))
	var fall: Tween = create_tween().set_trans(Tween.TRANS_SINE)
	fall.tween_property(sheet, "position", edge, fall_seconds * 0.5).set_ease(Tween.EASE_IN)
	fall.tween_property(sheet, "rotation:z", -side * 0.7, fall_seconds * 0.15)
	fall.set_parallel()
	fall.chain().tween_property(sheet, "position", floor_spot, fall_seconds * 0.5)
	fall.tween_property(sheet, "rotation", Vector3(0, side * 0.6 + index, 0), fall_seconds * 0.5)
	_falls[sheet] = fall
	$Rustle.global_position = sheet.global_position
	$Rustle.play()


func _on_round_started(_index: int) -> void:
	for fall: Tween in _falls.values():
		fall.kill()
	_falls.clear()
	fallen = 0
	for index: int in _sheets.size():
		_sheets[index].transform = _homes[index]


func _distance(sheet: Node3D) -> float:
	return sheet.get_parent_node_3d().position.distance_to(own_desk.position)
