class_name Way
extends Node3D

## A part of the story that leads through places outside the building. Keeps the doorways.

const Places = preload("res://scripts/story/places.gd")
const HingedDoor = preload("res://scripts/room/hinged_door.gd")
## Inside the player's room, seen from its door.
const HOME_SPOT: Vector3 = Vector3(0.5, 0, 1.0)

var dorm: Node3D
var player: CharacterBody3D


## Lets `door` lead to `far_door`, as seen from `front` and from `room` behind the far one.
## Only one doorway at a time leads elsewhere, two of them may share a door.
func join(
	door: HingedDoor, front: Vector3, far_door: HingedDoor, room: Vector3, air: Environment
) -> Passage:
	finish_all()
	door.locked = false
	var passage: Passage = Passage.new()
	passage.player = player
	passage.far_air = air
	passage.join(door, front, far_door, room)
	add_child(passage)
	return passage


## Lets `door` lead into the player's own room.
func join_home(door: HingedDoor, front: Vector3) -> Passage:
	var unit: Node3D = dorm.get_node("Interior")
	var room: Vector3 = unit.to_global(HOME_SPOT)
	# The room has to be there before its door opens.
	dorm.look_in(room)
	return join(door, front, unit.get_node("HallDoor"), room, null)


func finish_all() -> void:
	for earlier: Node in get_children():
		if earlier is Passage:
			(earlier as Passage).finish()
			earlier.queue_free()
