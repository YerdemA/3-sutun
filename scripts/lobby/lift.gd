extends Node3D

enum State { CLOSED, OPENING, OPEN, CLOSING, TRAVELLING }

const SETTINGS: Resource = preload("res://data/lift.tres")

var _state: State = State.CLOSED
var _floor: int = 0
var _elapsed: float = 0.0

@onready var cabin: AnimatableBody3D = $Cabin
@onready var _landings: Array[StaticBody3D] = [$Ground, $Upper]


func _ready() -> void:
	_show_floor()


func request(body: PhysicsBody3D, actor: CharacterBody3D) -> void:
	if _state != State.CLOSED and _state != State.OPEN:
		return
	var inside: bool = body == cabin
	if inside and (_state != State.OPEN or cabin.to_local(actor.global_position).z >= 0):
		return
	if body == _landings[_floor]:
		if _state == State.CLOSED:
			_state = State.OPENING
	elif _state == State.CLOSED:
		_state = State.TRAVELLING
	elif _clear_threshold(actor):
		_set_barriers(true)
		_state = State.CLOSING


func _clear_threshold(actor: CharacterBody3D) -> bool:
	var feet: Vector3 = cabin.to_local(actor.global_position)
	return absf(feet.y) > 1.0 or absf(feet.z) > float(SETTINGS.get_meta("threshold_clearance"))


func _physics_process(delta: float) -> void:
	if _state == State.OPEN or _state == State.CLOSED:
		return
	_elapsed += delta
	var moving: bool = _state == State.TRAVELLING
	var duration: float = SETTINGS.get_meta("travel_seconds" if moving else "slide_seconds")
	var fraction: float = smoothstep(0.0, duration, _elapsed)
	if moving:
		cabin.position.y = lerpf(
			_landings[_floor].position.y, _landings[1 - _floor].position.y, fraction
		)
	else:
		_slide(fraction if _state == State.OPENING else 1.0 - fraction)
	if _elapsed < duration:
		return
	_elapsed = 0.0
	match _state:
		State.CLOSING:
			_state = State.TRAVELLING
		State.TRAVELLING:
			_floor = 1 - _floor
			_show_floor()
			_state = State.OPENING
		State.OPENING:
			_set_barriers(false)
			_state = State.OPEN


func _set_barriers(closed: bool) -> void:
	for body: PhysicsBody3D in [cabin, _landings[_floor]]:
		var barrier: CollisionShape3D = body.get_node("BarrierCollision")
		barrier.disabled = not closed


func _slide(progress: float) -> void:
	var offset: float = lerpf(0.3155, 0.956, progress)
	for body: PhysicsBody3D in [cabin, _landings[_floor]]:
		body.get_node("Left").position.x = -offset
		body.get_node("Right").position.x = offset


func _show_floor() -> void:
	for body: PhysicsBody3D in [cabin, _landings[0], _landings[1]]:
		body.get_node("Display").text = SETTINGS.get_meta("ground" if _floor == 0 else "upper")
