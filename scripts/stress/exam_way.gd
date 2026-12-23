extends Node3D

## The way through Bölüm 1 without a cut: a door of the dorm leads into the study hall, its
## only door then leads into the exam hall, and the door of that one into the own room.

## The player is back in the room, with a pillar that is about to fall.
signal came_home

const Places = preload("res://scripts/story/places.gd")
const HingedDoor = preload("res://scripts/room/hinged_door.gd")
const STUDY: PackedScene = preload("res://scenes/exam_hall/study_hall.tscn")
const EXAM: PackedScene = preload("res://scenes/exam_hall/exam_hall.tscn")
## A spot inside both halls, seen from their door.
const HALL_SPOT: Vector3 = Vector3(-4.0, 0, 3.0)
const ROOM_SPOT: Vector3 = Vector3(0.5, 0, 1.0)

var study: Node3D
var exam: Node3D

var _dorm: Node3D
var _player: CharacterBody3D
var _home: Passage


## Both halls are built while the night begins, so no door has to wait for them.
func prepare(dorm: Node3D, player: CharacterBody3D) -> void:
	if study:
		return
	_dorm = dorm
	_player = player
	study = Places.bring(STUDY, dorm, player, 1, 0.0)
	exam = Places.bring(EXAM, dorm, player, 2, 0.0)
	study.get_node("Seating").solved.connect(_open_exam)
	exam.get_node("Story").way_open.connect(_open_home)


func open_study(door: HingedDoor, front: Vector3) -> void:
	_join(door, front, study, "ExamDoor")


func _open_exam() -> void:
	var passage: Passage = _join(
		study.get_node("ExamDoor"), study.to_global(HALL_SPOT), exam, "WayOut"
	)
	passage.entered.connect(exam.arrive)


func _open_home() -> void:
	_home = _new_passage(null)
	var door: HingedDoor = _dorm.get_node("Interior/HallDoor")
	var room: Vector3 = _dorm.get_node("Interior").to_global(ROOM_SPOT)
	_home.join(exam.get_node("WayOut"), exam.to_global(HALL_SPOT), door, room)
	add_child(_home)
	# The room has to be there before its door opens.
	_dorm.look_in(room)
	_home.entered.connect(came_home.emit)
	_home.closed.connect(_clear)


func _join(door: HingedDoor, front: Vector3, place: Node3D, far_door: String) -> Passage:
	var passage: Passage = _new_passage(place.get_meta("air"))
	passage.join(door, front, place.get_node(far_door), place.to_global(HALL_SPOT))
	add_child(passage)
	return passage


## Only one doorway at a time leads elsewhere, two halls share a door.
func _new_passage(air: Environment) -> Passage:
	for earlier: Node in get_children():
		if earlier is Passage:
			(earlier as Passage).finish()
	var passage: Passage = Passage.new()
	passage.player = _player
	passage.far_air = air
	return passage


## Nothing leads back to the halls.
func _clear() -> void:
	study.queue_free()
	exam.queue_free()
	queue_free()
