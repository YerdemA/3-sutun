class_name InteractiveDoor
extends "res://scripts/room/hinged_door.gd"

## A door the story can lock. A locked leaf moves a little in its frame and falls back.

## Somebody tried the handle while it was locked.
signal refused

@export var locked: bool = false


func toggle() -> void:
	if not locked:
		super.toggle()
		return
	refused.emit()
	if is_physics_processing() or not is_zero_approx(_angle):
		return
	var shake: Tween = create_tween()
	for degrees: float in [0.7, 0.0, 0.5, 0.0]:
		var pose: Transform3D = _closed.rotated_local(Vector3.UP, deg_to_rad(degrees))
		shake.tween_property(self, "transform", pose, 0.06)
