extends Node

## Child of the exam hall. Once the exam is passed, its door leads to the player's room.

signal way_open

const DoorLight = preload("res://scripts/story/door_light.gd")
const StressConfig = preload("res://scripts/stress/stress_config.gd")

@export var config: StressConfig = preload("res://data/stress_config.tres")
@export var exam: ExamLoop
@export var player: CharacterBody3D
@export var door: InteractiveDoor
@export var light: DoorLight


func _ready() -> void:
	exam.exam_passed.connect(_on_exam_passed)


func _on_exam_passed() -> void:
	if not GameState.finish_chapter(GameState.Chapter.STRESS):
		return
	await get_tree().create_timer(GameState.config.exam_exit_delay, false).timeout
	door.locked = false
	light.shine(door, player.global_position, config.spill_energy)
	$Creak.global_position = door.global_position
	$Creak.play()
	way_open.emit()
