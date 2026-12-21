extends GutTest

const ROOM: PackedScene = preload("res://scenes/room/dorm_room.tscn")


func test_player_spawns_in_center_aisle() -> void:
	var room: Node3D = ROOM.instantiate()
	add_child_autofree(room)
	var player: CharacterBody3D = room.get_node("Player")
	assert_eq(player.global_position, Vector3(0, 0, 2.2))
	assert_eq(-player.global_basis.z, Vector3.FORWARD)
