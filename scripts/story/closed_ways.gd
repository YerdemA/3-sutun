extends Node

## Child of the dorm. While the story stays on one floor, grilles close the stairs and the
## keys of the lifts are covered, so nobody searches ten empty floors.

const Night = preload("res://scripts/atmosphere/night.gd")
const Block = preload("res://scripts/lobby/block.gd")
const Barrier = preload("res://scripts/traces/barrier.gd")
const HOME_FLOOR: int = 2

@export var night: Night
@export var block: Block

var _up: Array[Node3D] = []
var _down: Array[Node3D] = []


func _ready() -> void:
	GameState.chapter_changed.connect(_update.unbind(1))
	_update.call_deferred()


func _update() -> void:
	var is_stress: bool = GameState.chapter == GameState.Chapter.STRESS
	var is_longing: bool = GameState.chapter == GameState.Chapter.LONGING
	var closed: bool = night.begun and (is_stress or is_longing)
	_set_closed(_up, Barrier.UP, closed, true)
	# After the call the way leads down to the storage.
	_set_closed(_down, Barrier.DOWN, closed and not GameState.mother_called, false)


func _set_closed(
	parts: Array[Node3D], flights: Array[Vector2], closed: bool, with_lifts: bool
) -> void:
	var is_closed: bool = not parts.is_empty()
	if closed == is_closed:
		return
	if not closed:
		for part: Node3D in parts:
			part.queue_free()
		parts.clear()
		return
	for flight: Vector2 in flights:
		for side: int in [-1, 1]:
			var at: Vector3 = Vector3(side * flight.x, 0, flight.y)
			parts.append(_put(block.levels[HOME_FLOOR], at, false))
	if with_lifts:
		for lift: String in Barrier.LIFTS:
			parts.append(_put(block.get_node(lift).get_node("Cabin"), Barrier.KEYS, true))


func _put(parent: Node3D, at: Vector3, is_cover: bool) -> Node3D:
	var barrier: StaticBody3D = Barrier.make(is_cover)
	barrier.name = "Closed"
	barrier.position = at
	parent.add_child(barrier, true)
	return barrier
