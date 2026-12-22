extends Node


func _ready() -> void:
	var player: CharacterBody3D = $Yard.get_node("%Player")
	var lift: Node3D = $Yard.get_node("Block/WestNear")
	player.global_position = lift.cabin.to_global(Vector3(0, .01, -1.18))
	player.camera.look_at(lift.cabin.get_node("Floor6").global_position)
	lift.request(lift.get_node("Stop1"), player)
