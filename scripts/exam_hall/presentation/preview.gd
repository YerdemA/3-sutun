extends Node

# Standalone visual samples. No game state, exam logic or transitions.
@export var samples: PackedFloat32Array
@export var sample_seconds: float = 1.0


func _ready() -> void:
	var sequence: Tween = create_tween()
	$ExamHall.show_round(0.65)
	for remaining: float in samples:
		sequence.tween_callback($ExamHall.show_time.bind(remaining, 1.0))
		sequence.tween_interval(sample_seconds)
	sequence.tween_callback($ExamHall.show_hint.bind(&"paper_removal"))
