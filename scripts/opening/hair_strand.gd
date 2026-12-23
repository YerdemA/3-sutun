extends Node3D

## Only the strand of hair of the model, without the hands that hold it later.


func _ready() -> void:
	$Model/Arm.queue_free()
	$Model/Left.queue_free()
