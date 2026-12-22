extends Node

@export_range(1, 2) var chapter: int = 1


func _ready() -> void:
	var player: CharacterBody3D = $Room.get_node("%Player")
	player.position = Vector3(.26, .01, -5.16)
	var camera: Camera3D = player.get_node("Camera3D")
	camera.look_at(Vector3(0, -1.35, -17))
	$Room/WindowView.hold_seconds = 3.0
	$Room/WindowView.arm(chapter, camera)
