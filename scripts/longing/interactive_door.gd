class_name InteractiveDoor
extends "res://scripts/room/hinged_door.gd"

@export var locked: bool = false


func toggle() -> void:
	if not locked:
		super.toggle()
