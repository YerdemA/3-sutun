extends GutTest

const EXAM: PackedScene = preload("res://scenes/exam_hall/exam_hall.tscn")

var hall: Node3D
var exam: ExamLoop
var sounds: Node3D


func before_each() -> void:
	hall = add_child_autofree(EXAM.instantiate())
	exam = hall.get_node("ExamLoop")
	exam.set_process(false)
	sounds = hall.get_node("Sounds")
	sounds.set_process(false)


func after_each() -> void:
	GameState.reset()


func test_clock_ticks_once_for_each_second() -> void:
	exam.advance(0.1)
	var heard: int = sounds.ticked
	exam.advance(0.2)
	assert_eq(sounds.ticked, heard)
	exam.advance(1.0)
	assert_eq(sounds.ticked, heard + 1)
