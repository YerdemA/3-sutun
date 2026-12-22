extends Node

## Child of the final corridor. The third pillar falls behind its glass door.

const PillarView = preload("res://scripts/exam_hall/presentation/pillar_view.gd")

@export var door: PillarView


func _ready() -> void:
	door.collapse_finished.connect(GameState.confirm_pillar_fall)
