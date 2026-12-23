extends Way

## The way through Bölüm 1 without a cut: a door of the dorm leads into the study hall, its
## only door then leads into the exam hall, and the door of that one into the own room.

## The player is back in the room, with a pillar that is about to fall.
signal came_home

const STUDY: PackedScene = preload("res://scenes/exam_hall/study_hall.tscn")
const EXAM: PackedScene = preload("res://scenes/exam_hall/exam_hall.tscn")
## A spot inside both halls, seen from their door.
const HALL_SPOT: Vector3 = Vector3(-4.0, 0, 3.0)

var study: Node3D
var exam: Node3D


## Both halls are built while the night begins, so no door has to wait for them.
func prepare(residence: Node3D, visitor: CharacterBody3D) -> void:
	if study:
		return
	dorm = residence
	player = visitor
	study = Places.bring(STUDY, dorm, player, 1, 0.0)
	exam = Places.bring(EXAM, dorm, player, 2, 0.0)
	study.get_node("Seating").solved.connect(_open_exam)
	exam.get_node("Story").way_open.connect(_open_home)


func open_study(door: HingedDoor, front: Vector3) -> void:
	_join_hall(door, front, study, "ExamDoor")


func _open_exam() -> void:
	var passage: Passage = _join_hall(
		study.get_node("ExamDoor"), study.to_global(HALL_SPOT), exam, "WayOut"
	)
	# Whoever steps back and comes in again is still in the same exam.
	passage.entered.connect(exam.arrive, CONNECT_ONE_SHOT)


func _open_home() -> void:
	var passage: Passage = join_home(exam.get_node("WayOut"), exam.to_global(HALL_SPOT))
	passage.entered.connect(came_home.emit)
	passage.closed.connect(_clear)


func _join_hall(door: HingedDoor, front: Vector3, hall: Node3D, far_door: String) -> Passage:
	return join(
		door, front, hall.get_node(far_door), hall.to_global(HALL_SPOT), hall.get_meta("air")
	)


## Nothing leads back to the halls.
func _clear() -> void:
	study.queue_free()
	exam.queue_free()
	queue_free()
