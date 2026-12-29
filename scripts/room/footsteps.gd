extends AudioStreamPlayer

## Child of the player. Plays one step for every stride walked, as the floor answers it.

const GroundTable = preload("res://scripts/atmosphere/ground_table.gd")
const LOOK_SECONDS: float = 0.12
## Whoever is faster has been put somewhere else.
const FASTEST: float = 12.0

@export var table: GroundTable = preload("res://data/ground.tres")
@export var steps: Array[AudioStream] = []
## For ground that belongs to the group "snowy".
@export var snow_steps: Array[AudioStream] = []
@export var carpet_steps: Array[AudioStream] = []
@export var concrete_steps: Array[AudioStream] = []
@export var wet_steps: Array[AudioStream] = []
@export var stride: float = 1.35

## What the player stands on, or stood on last.
var ground: Node
## 0 right after a step, 1 when the next foot comes down.
var phase: float = 0.0
## Counts the steps, so that left and right differ.
var taken: int = 0

var _walked: float = 0.0
var _look_in: float = 0.0
var _last: int = -1
var _before: Vector2 = Vector2.ZERO

@onready var _body: CharacterBody3D = get_parent()


func _physics_process(delta: float) -> void:
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = LOOK_SECONDS
		_notice_ground()
	# What was really covered: a body that is held keeps its last velocity for ever.
	var here: Vector2 = Vector2(_body.global_position.x, _body.global_position.z)
	var speed: float = here.distance_to(_before) / delta
	_before = here
	if speed > FASTEST:
		speed = 0.0
	if _body.seat or speed < 0.4 or not _body.is_on_floor():
		# The first step after standing still comes early.
		_walked = stride * 0.6
		phase = 0.0
		return
	_walked += speed * delta
	if _walked >= stride:
		_walked = 0.0
		_step()
	phase = _walked / stride


func _step() -> void:
	taken += 1
	var choice: Array[AudioStream] = _steps_here()
	if choice.is_empty():
		return
	var next: int = randi() % choice.size()
	if next == _last:
		next = (next + 1) % choice.size()
	_last = next
	stream = choice[next]
	pitch_scale = randf_range(0.94, 1.05)
	play()


func _notice_ground() -> void:
	if not _body.is_on_floor():
		return
	# A body that stands or snaps to the floor reports no contact, so it is looked up.
	var feet: Vector3 = _body.global_position
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		feet + Vector3.UP * 0.3, feet + Vector3.DOWN * 0.3, 1, [_body.get_rid()]
	)
	var hit: Dictionary = _body.get_world_3d().direct_space_state.intersect_ray(ray)
	if hit:
		ground = hit["collider"] as Node


func _steps_here() -> Array[AudioStream]:
	if not is_instance_valid(ground):
		return steps
	if _is_on_snow():
		return snow_steps
	match table.floor_of(ground, _body.global_position):
		&"carpet":
			return carpet_steps
		&"concrete":
			return concrete_steps
		&"wet":
			return wet_steps
	return steps


func _is_on_snow() -> bool:
	var node: Node = ground
	while node:
		if node.is_in_group(&"snowy"):
			return true
		node = node.get_parent()
	return false
