extends "res://scripts/atmosphere/keepsake.gd"

## A ball that can be pushed down the corridor. Once nobody looks, it lies where it was.

const Sight = preload("res://scripts/atmosphere/sight.gd")

@export var push: float = 1.5
@export var away_distance: float = 3.0
@export var still_seconds: float = 4.0
@export var notice_distance: float = 4.0

var came_back: bool = false

var _rolled: float = 0.0
var _noticed: bool = false

@onready var _home: Transform3D = transform


func _ready() -> void:
	super()
	set_physics_process(false)


func _on_touched(actor: CharacterBody3D) -> void:
	super(actor)
	var ball: RigidBody3D = self as PhysicsBody3D as RigidBody3D
	var way: Vector3 = global_position - actor.global_position
	way.y = 0.0
	ball.freeze = false
	ball.apply_central_impulse(way.normalized() * push)
	_rolled = 0.0
	came_back = false
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	_rolled += delta
	var camera: Camera3D = player.get_node("Camera3D")
	var home: Vector3 = (get_parent() as Node3D).to_global(_home.origin)
	if came_back:
		if not _noticed and _is_seen(camera, home):
			_noticed = true
			player.get_node("InnerVoice").think("keep_back")
			set_physics_process(false)
		return
	if (
		_rolled > still_seconds
		and Sight.is_behind(camera, global_position, away_distance)
		and Sight.is_behind(camera, home, away_distance)
	):
		var ball: RigidBody3D = self as PhysicsBody3D as RigidBody3D
		ball.freeze = true
		transform = _home
		came_back = true
		if _noticed:
			set_physics_process(false)


func _is_seen(camera: Camera3D, spot: Vector3) -> bool:
	var close: bool = camera.global_position.distance_to(spot) < notice_distance
	return close and camera.is_position_in_frustum(spot)
