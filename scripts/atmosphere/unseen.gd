extends Node3D

## Moves things in the dorm while the player looks the other way. One change at a time,
## and nothing ever moves in view: the chairs turn to the empty bed, doors stand ajar.

const Sight = preload("res://scripts/atmosphere/sight.gd")
const CHAIRS: PackedStringArray = ["Chair4", "Chair3", "Chair2", "Chair1"]

## Seconds between two changes.
@export var change_seconds: Vector2 = Vector2(22, 48)
@export var chair_distance: float = 1.3
@export var pull_out: float = 0.22
@export var door_distance: Vector2 = Vector2(4.0, 13.0)
@export var ajar_degrees: Vector2 = Vector2(18, 40)
@export var most_doors: int = 3

var _room: Node3D
var _bed: Vector3
var _chairs: Array[Node3D] = []
var _doors: Array[Node3D] = []
var _opened: int = 0
var _wait: float

@onready var _creak: AudioStreamPlayer3D = $Creak


func begin(residence: Node3D) -> void:
	_room = residence.get_node("Interior")
	_bed = _room.get_node("Bed4Collision").global_position
	for chair: String in CHAIRS:
		_chairs.append(_room.get_node(chair))
	for level: Node3D in residence.get_node("Block").levels:
		for room: Node in level.get_children():
			if room.has_node("HallDoor"):
				_doors.append(room.get_node("HallDoor"))
	_wait = randf_range(change_seconds.x, change_seconds.y)


func advance(delta: float, camera: Camera3D) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	# Try again soon when everything is in view.
	_wait = 0.5
	if turn_chair(camera) or open_door(camera):
		_wait = randf_range(change_seconds.x, change_seconds.y)


## Turns the next chair towards the bed nobody sleeps in.
func turn_chair(camera: Camera3D) -> bool:
	if _chairs.is_empty():
		return false
	var chair: Node3D = _chairs[0]
	var gap: float = chair.global_position.distance_to(camera.global_position)
	# From the corridor the room is far away; from inside, the chair must be behind.
	if gap > 9.0 or not Sight.is_behind(camera, chair.global_position, chair_distance):
		return false
	_chairs.pop_front()
	var to_bed: Vector3 = _bed - chair.global_position
	# The seat of the model points to +X.
	var body: Node3D = _room.get_node(NodePath(String(chair.name) + "Collision"))
	for part: Node3D in [chair, body]:
		part.global_rotation.y = atan2(-to_bed.z, to_bed.x)
		# Away from the desk, so the back of the chair does not cut into it.
		part.position.x -= pull_out
	return true


func open_door(camera: Camera3D) -> bool:
	if _opened >= most_doors:
		return false
	for door: Node3D in _doors:
		# A door that stands ajar promises something, so the locked ones stay shut.
		if door.locked:
			continue
		var away: Vector3 = door.global_position - camera.global_position
		if absf(away.y + 1.6) > 0.8 or away.length() > door_distance.y:
			continue
		if not Sight.is_behind(camera, door.global_position, door_distance.x):
			continue
		if door.is_physics_processing() or absf(door.basis.x.z) > 0.01:
			continue
		_doors.erase(door)
		door.set_ajar(randf_range(ajar_degrees.x, ajar_degrees.y))
		_opened += 1
		_creak.global_position = door.global_position
		_creak.play()
		return true
	return false


## The story needs this door. It never stands ajar.
func keep_shut(door: Node3D) -> void:
	_doors.erase(door)
