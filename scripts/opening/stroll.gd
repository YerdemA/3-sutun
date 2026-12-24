extends Node

## Lets the feet of the character walk by themselves, while the player only looks round.
## A head that is left alone turns back to the way.

signal reached

## Near enough to go on to the next point.
const NEAR: float = 0.3
const HERE: float = 0.08
## Whoever does not get on for so long is put at the goal.
const STUCK_SECONDS: float = 2.5

## How long the mouse has to rest before the head turns, and how fast it does.
@export var rest_seconds: float = 1.3
@export var turn_rate: float = 1.7
@export var pitch: float = -0.05
@export var hurry: float = 3.0

var speed: float = 2.2
## How often the way was blocked.
var jumps: int = 0

var _player: CharacterBody3D
var _camera: Camera3D
var _goal: Vector3
var _walks: bool = false
var _tolerance: float = NEAR
var _interest: Variant = null
var _rested: float = INF
var _last: Vector2
var _stuck: float = 0.0


func _ready() -> void:
	set_physics_process(false)


func begin(player: CharacterBody3D, pace: float) -> void:
	_player = player
	_camera = player.get_node("Camera3D")
	speed = pace
	player.set_held(true, true)
	_last = _gaze()
	set_physics_process(true)


## The next scene decides what the player may do.
func end() -> void:
	set_physics_process(false)
	_walks = false
	if _player:
		_player.velocity = Vector3.ZERO


## Stands still while something else moves the eyes.
func hold(still: bool) -> void:
	set_physics_process(not still)
	_last = _gaze()


## Walks through all points and stops at the last one.
func along(points: Array[Vector3]) -> void:
	for index: int in points.size():
		await to(points[index], index == points.size() - 1)


func to(point: Vector3, stops: bool = true) -> void:
	_goal = point
	_tolerance = HERE if stops else NEAR
	_interest = null
	_stuck = 0.0
	_walks = true
	await reached


## What the head turns to while the feet stand still.
func watch(point: Vector3) -> void:
	_interest = point


func _physics_process(delta: float) -> void:
	var way: Vector3 = _goal - _player.global_position
	way.y = 0.0
	var pace: Vector3 = Vector3.ZERO
	if _walks:
		# Slower on the last half metre.
		var share: float = 1.0 if _tolerance == NEAR else clampf(way.length() / 0.5, 0.3, 1.0)
		pace = way.normalized() * minf(speed * share, way.length() / delta)
	var flat: Vector3 = Vector3(_player.velocity.x, 0, _player.velocity.z)
	flat = flat.move_toward(pace, speed * hurry * delta)
	_player.velocity = Vector3(flat.x, _player.velocity.y, flat.z)
	if not _player.is_on_floor():
		_player.velocity += _player.get_gravity() * delta
	_player.move_and_slide()
	_turn_head(way, delta)
	if _walks:
		_check(way, delta)


func _check(before: Vector3, delta: float) -> void:
	var left: Vector3 = _goal - _player.global_position
	left.y = 0.0
	_stuck = 0.0 if before.length() - left.length() > speed * delta * 0.1 else _stuck + delta
	if _stuck > STUCK_SECONDS:
		jumps += 1
		push_warning("The way home is blocked at %s" % _player.global_position)
		_player.global_position = Vector3(_goal.x, _player.global_position.y + 0.02, _goal.z)
		left = Vector3.ZERO
	if left.length() <= _tolerance:
		_walks = false
		reached.emit()


func _turn_head(way: Vector3, delta: float) -> void:
	var gaze: Vector2 = _gaze()
	_rested = _rested + delta if gaze.distance_to(_last) < 0.0005 else 0.0
	if _rested > rest_seconds:
		var goal: Vector2 = gaze
		if _interest is Vector3:
			var at: Vector3 = _interest - _camera.global_position
			goal = Vector2(atan2(-at.x, -at.z), atan2(at.y, Vector2(at.x, at.z).length()))
		elif _walks and way.length() > NEAR:
			goal = Vector2(atan2(-way.x, -way.z), pitch)
		var ease_in: float = clampf((_rested - rest_seconds) / 0.8, 0.0, 1.0)
		var amount: float = 1.0 - exp(-turn_rate * ease_in * delta)
		_player.global_rotation.y = lerp_angle(gaze.x, goal.x, amount)
		_camera.rotation.x = lerpf(gaze.y, goal.y, amount)
	_last = _gaze()


func _gaze() -> Vector2:
	return Vector2(_player.global_rotation.y, _camera.rotation.x)
