extends RefCounted

## A grille over a flight of stairs, or the steel cover over the keys of a lift.

const GRILLE: PackedScene = preload("res://assets/models/trace_grille.glb")
const COVER: PackedScene = preload("res://assets/models/trace_cover.glb")
const GRILLE_SIZE: Vector3 = Vector3(1.78, 2.16, 0.08)
const COVER_SIZE: Vector3 = Vector3(0.337, 0.556, 0.079)
## In front of the keys, in the space of the cabin.
const KEYS: Vector3 = Vector3(0, 1.3, -2.077)
const LIFTS: Array[String] = ["WestNear", "WestFar", "EastNear", "EastFar"]
## Distance from the middle of the floor and depth of each flight.
const UP: Array[Vector2] = [Vector2(11.5, -16.92), Vector2(7.9, -18.92)]
const DOWN: Array[Vector2] = [Vector2(13.3, -16.92), Vector2(9.7, -18.92)]


static func bounds(is_cover: bool) -> AABB:
	if is_cover:
		return AABB(-COVER_SIZE * 0.5, COVER_SIZE)
	return AABB(Vector3(-GRILLE_SIZE.x * 0.5, 0, -GRILLE_SIZE.z * 0.5), GRILLE_SIZE)


static func make(is_cover: bool) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	var model: Node3D = COVER.instantiate() if is_cover else GRILLE.instantiate()
	if is_cover:
		model.scale.z = 1.2
	body.add_child(model)
	var area: AABB = bounds(is_cover)
	var box: BoxShape3D = BoxShape3D.new()
	box.size = area.size
	var hit: CollisionShape3D = CollisionShape3D.new()
	hit.shape = box
	hit.position = area.get_center()
	body.add_child(hit)
	return body
