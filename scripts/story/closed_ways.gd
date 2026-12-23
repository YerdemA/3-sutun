extends Node

## Child of the dorm. Grilles over the stairs and covers over the lift keys keep the player
## between two floors, so nobody searches ten empty ones. The limits move with the story.

const Night = preload("res://scripts/atmosphere/night.gd")
const Block = preload("res://scripts/lobby/block.gd")
const Barrier = preload("res://scripts/traces/barrier.gd")
const StressConfig = preload("res://scripts/stress/stress_config.gd")
const LongingConfig = preload("res://scripts/longing/longing_config.gd")
const HOME_FLOOR: int = 2
const OPEN: int = -1

@export var night: Night
@export var block: Block
@export var stress: StressConfig = preload("res://data/stress_config.tres")
@export var longing: LongingConfig = preload("res://data/longing_config.tres")

## The highest and the lowest floor the stairs lead to, OPEN without a limit.
var top: int = OPEN
var bottom: int = OPEN

var _up: Array[Node3D] = []
var _down: Array[Node3D] = []
var _covers: Array[Node3D] = []


func _ready() -> void:
	GameState.chapter_changed.connect(_update.unbind(1))
	# The limits also move with every memory.
	GameState.checkpoint_reached.connect(_update)
	_update.call_deferred()
	night.started.connect(_update, CONNECT_DEFERRED)


func _update() -> void:
	var highest: int = OPEN
	var lowest: int = OPEN
	if night.begun and GameState.chapter == GameState.Chapter.STRESS:
		highest = stress.study_floor
		lowest = HOME_FLOOR
	elif night.begun and GameState.chapter == GameState.Chapter.LONGING:
		# After the call everything is open, the way leads down to the storage.
		if not GameState.mother_called:
			var next: int = mini(GameState.memories_seen, longing.class_doors.size() - 1)
			highest = int(longing.class_doors[next].y)
			lowest = HOME_FLOOR
	if highest != top:
		top = highest
		_close_stairs(_up, Barrier.UP, top)
	if lowest != bottom:
		bottom = lowest
		_close_stairs(_down, Barrier.DOWN, bottom)
	_cover_keys(top != OPEN)


func _close_stairs(parts: Array[Node3D], flights: Array[Vector2], storey: int) -> void:
	_clear(parts)
	if storey == OPEN:
		return
	for flight: Vector2 in flights:
		for side: int in [-1, 1]:
			var at: Vector3 = Vector3(side * flight.x, 0, flight.y)
			parts.append(_put(block.levels[storey], at, false))


func _cover_keys(covered: bool) -> void:
	var are_covered: bool = not _covers.is_empty()
	if covered == are_covered:
		return
	_clear(_covers)
	if covered:
		for lift: String in Barrier.LIFTS:
			_covers.append(_put(block.get_node(lift).get_node("Cabin"), Barrier.KEYS, true))


func _clear(parts: Array[Node3D]) -> void:
	for part: Node3D in parts:
		part.queue_free()
	parts.clear()


func _put(parent: Node3D, at: Vector3, is_cover: bool) -> Node3D:
	var barrier: StaticBody3D = Barrier.make(is_cover)
	barrier.name = "Closed"
	barrier.position = at
	parent.add_child(barrier, true)
	return barrier
