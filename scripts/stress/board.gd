extends Node3D

## The notice board on the wall of the floor.


func floor_height() -> float:
	return (get_parent() as Node3D).global_position.y + 0.01
