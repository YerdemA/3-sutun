extends Node3D

## Child of the dorm. Each floor remembers one ordinary evening behind one of its doors.
## The sound breaks off as soon as the player reaches the door, and never comes back.

const Night = preload("res://scripts/atmosphere/night.gd")
const Block = preload("res://scripts/lobby/block.gd")
const HingedDoor = preload("res://scripts/room/hinged_door.gd")
const PAUSE: Vector2 = Vector2(1.2, 3.5)

@export var echoes: Array[PlaceEcho] = []
@export var night: Night
@export var block: Block
@export var player: CharacterBody3D
@export var hear_distance: float = 17.0
@export var silent_distance: float = 2.1

var over: Array[PlaceEcho] = []
var current: PlaceEcho

var _doors: Dictionary[PlaceEcho, HingedDoor] = {}
var _wait: float = 0.0

@onready var _voice: AudioStreamPlayer3D = $Voice


func _ready() -> void:
	set_physics_process(false)
	_begin.call_deferred()


func _begin() -> void:
	for echo: PlaceEcho in echoes:
		if not echo.has_door:
			continue
		var door: HingedDoor = block.nearest_door(echo.storey, Vector3(echo.spot.x, 0, echo.spot.y))
		_doors[echo] = door
		door.refused.connect(finish.bind(echo))
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	if not night.begun:
		return
	var nearest: PlaceEcho = _nearest()
	if nearest != current:
		current = nearest
		_voice.stop()
		_wait = PAUSE.x
	if current == null:
		return
	if _gap(current) < silent_distance:
		finish(current)
		return
	if _voice.playing or Subtitles.is_talk(get_tree()):
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = randf_range(PAUSE.x, PAUSE.y)
	_voice.stream = current.sound
	_voice.volume_db = current.volume_db
	_voice.global_position = _source(current)
	_voice.play()


## It was never there.
func finish(echo: PlaceEcho) -> void:
	if echo in over:
		return
	over.append(echo)
	if echo == current:
		_voice.stop()
		current = null


func _source(echo: PlaceEcho) -> Vector3:
	if not echo.has_door:
		return block.levels[echo.storey].to_global(Vector3(echo.spot.x, 1.0, echo.spot.y))
	var door: HingedDoor = _doors[echo]
	return door.closed_transform() * Vector3(door.width / 2.0, 1.2, 0)


func _gap(echo: PlaceEcho) -> float:
	return _source(echo).distance_to(player.global_position + Vector3.UP * 1.2)


func _nearest() -> PlaceEcho:
	var storey: int = roundi(block.to_local(player.global_position).y / block.height_step) + 1
	for echo: PlaceEcho in echoes:
		if echo.storey == storey and echo not in over and _gap(echo) < hear_distance:
			return echo
	return null
