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


func test_shoes_walk_between_the_desks() -> void:
	var shoes: Node3D = sounds.get_node("Shoes")
	for i: int in 120:
		var before: Vector3 = shoes.position
		sounds._step()
		assert_lt(before.distance_to(shoes.position), sounds.stride + 0.01)
		assert_between(absf(shoes.global_position.x), 0.0, 4.0)


func test_shoes_come_to_the_desk_and_stay_until_the_round_ends() -> void:
	var shoes: Node3D = sounds.get_node("Shoes")
	exam.hint_triggered.emit(&"paper_removal")
	for i: int in 40:
		sounds._step()
	assert_lt(shoes.global_position.distance_to(hall.get_node("%Seat").global_position), 1.0)
	exam.round_started.emit(12)
	sounds._step()
	sounds._step()
	assert_null(sounds._visit)
