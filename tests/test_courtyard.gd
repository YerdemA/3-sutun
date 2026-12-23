extends GutTest

const COURTYARD: PackedScene = preload("res://scenes/exterior/courtyard.tscn")

var yard: Node3D
var player: CharacterBody3D


func before_each() -> void:
	yard = COURTYARD.instantiate()
	add_child_autofree(yard)
	player = yard.get_node("%Player")
	await get_tree().physics_frame


func test_arrival_faces_three_distinct_pillars() -> void:
	var building: StaticBody3D = yard.get_node("Grounds/Building")
	player.position = Vector3(0, 0.01, 30)
	var camera: Camera3D = player.get_viewport().get_camera_3d()
	assert_eq(building.find_children("Pillar?", "Node3D", false).size(), 3)
	for index: int in range(1, 4):
		var pillar: Node3D = building.get_node("Pillar%d" % index)
		assert_almost_eq(pillar.global_position.y, 0.0, .001)
		var center: Vector3 = pillar.global_position + Vector3(0, 2.5, 2.4)
		camera.look_at(Vector3(0, 3, 0))
		assert_true(camera.is_position_in_frustum(center))
		assert_true(_blocked(center.x, 5.0, Vector3.FORWARD * 3.5))


func test_walkway_reaches_both_entry_bays() -> void:
	assert_true(player.test_move(player.global_transform, Vector3.DOWN))
	assert_false(_blocked(0.0, 36.0, Vector3.FORWARD * 29.0))
	for side: float in [-1.0, 1.0]:
		assert_false(_blocked(0.0, 7.0, Vector3.RIGHT * side * 10.5))
		assert_true(_blocked(side * 10.5, 7.0, Vector3.FORWARD * 2.0))


func test_pavilion_entry_and_raised_borders() -> void:
	assert_false(_blocked(0.0, 15.0, Vector3.RIGHT * 7.5))
	assert_false(_blocked(7.5, 15.0, Vector3.BACK * 1.75))
	assert_false(_blocked(7.5, 16.75, Vector3(4.5, 0, -1.75)))
	assert_true(_blocked(7.5, 13.25, Vector3(4.5, 0, 1.75)))
	assert_true(_blocked(0.0, 21.0, Vector3.LEFT * 10.0))
	assert_true(_blocked(0.0, 30.0, Vector3.RIGHT * 11.0))
	# The road goes on down the hill.
	assert_false(_blocked(0.0, 41.15, Vector3.BACK * 1.0))


func _blocked(x: float, z: float, motion: Vector3) -> bool:
	return player.test_move(Transform3D(Basis.IDENTITY, Vector3(x, 0.03, z)), motion)
