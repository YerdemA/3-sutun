extends Node3D

const Student = preload("res://scripts/opening/campus_student.gd")

## The gameplay camera lives in the low-resolution viewport.
@export var viewer: Camera3D


func _ready() -> void:
	for actor: Node in get_children():
		if actor is Student:
			actor.viewer = viewer
