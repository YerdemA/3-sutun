extends Node

## Child of the exam hall. Leads back to the player's room once the exam is passed.

@export var exam: ExamLoop


func _ready() -> void:
	exam.exam_passed.connect(_on_exam_passed)


func _on_exam_passed() -> void:
	if not GameState.finish_chapter(GameState.Chapter.STRESS):
		return
	await get_tree().create_timer(GameState.config.exam_exit_delay).timeout
	SceneFade.change_to(get_tree(), GameState.config.room_scene)
