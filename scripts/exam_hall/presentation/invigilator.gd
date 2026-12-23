extends StaticBody3D

## The one who walks between the desks. Nobody sees it: there are the steps, the prints
## they leave and a body nobody gets past. Only while the player is bent over the paper do
## its legs stand beside the desk, and they are gone before the eyes have come up.

const Footprints = preload("res://scripts/exam_hall/presentation/footprints.gd")
## Where the eyes have to rest on the paper, half of its width and depth.
const PAPER: Vector2 = Vector2(0.24, 0.29)

@export var longest_block: float = 3.0
@export var steps: Array[AudioStream] = []
@export var route: Node3D
## Places beside the desk. Each one names the stop of the route it goes on to.
@export var spots: Node3D
@export var paper: Node3D
@export var way_out: Node3D
@export var player: CharacterBody3D
@export var stride: float = 0.62
@export var slow_pace: float = 1.05
@export var fast_pace: float = 0.68
@export var pause_seconds: Vector2 = Vector2(1.2, 3.6)
@export var steps_between_pauses: Vector2i = Vector2i(6, 13)
## It stops this far in front of the player instead of walking through.
@export var respect: float = 0.78
## How long the player has to read before it comes, without and with full pressure.
@export var comes_after: Vector2 = Vector2(5.0, 2.0)
@export var appear_seconds: float = 1.6
@export var vanish_seconds: float = 0.09
@export var breath_pause: float = 5.0

var is_beside: bool = false

var _blocked: float = 0.0
var _exam: ExamLoop
var _goal: int = 0
var _next_step: float = 2.0
var _steps_left: int = 9
var _visit: Variant = null
var _is_leaving: bool = false
var _spot: int = -1
var _read: float = 0.0
var _breath_in: float = 0.0
var _fade: Tween

@onready var _feet: AudioStreamPlayer3D = $Feet
@onready var _breath: AudioStreamPlayer3D = $Breath
@onready var _legs: Node3D = $Legs
@onready var _prints: Footprints = $Prints
@onready var _camera: Camera3D = player.get_node("Camera3D")


func _ready() -> void:
	set_physics_process(false)
	_legs.hide()
	$Shape.disabled = true
	var mix: AudioStreamRandomizer = AudioStreamRandomizer.new()
	mix.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS
	mix.random_pitch = 1.08
	for sound: AudioStream in steps:
		mix.add_stream(-1, sound)
	_feet.stream = mix


func attach(exam: ExamLoop) -> void:
	_exam = exam
	exam.round_started.connect(_on_round_started)
	exam.hint_triggered.connect(_on_hint)
	exam.exam_passed.connect(_on_exam_passed)
	player.stood_up.connect(_make_room)
	position = _stop(0)
	$Shape.disabled = false
	set_physics_process(true)


## Walks to `point` and stays there until the round ends.
func visit(point: Vector3) -> void:
	_visit = _local(point)


func _physics_process(delta: float) -> void:
	_muffle()
	_breath_in -= delta
	if _exam.state == ExamLoop.State.BREAK:
		_vanish()
		return
	_follow_eyes(delta)
	if is_beside:
		return
	_feel_player()
	_next_step -= delta
	if _next_step <= 0.0:
		_step()


func _step() -> void:
	var goal: Vector3 = _target()
	if position.distance_to(goal) < 0.05:
		if _is_leaving:
			_leave()
			return
		if _visit is Vector3 or _is_calm():
			_next_step = 0.5
			return
		_goal = (_goal + 1) % route.get_child_count()
		goal = _target()
	var next: Vector3 = position.move_toward(goal, stride)
	if _is_in_the_way(next):
		_next_step = 0.4
		_blocked += _next_step
		# Whoever waits in front of the door must not lock himself in.
		if _is_leaving and _blocked > longest_block:
			_leave()
		return
	_blocked = 0.0
	var way: Vector3 = (next - position).normalized()
	position = next
	if way.length() > 0.5:
		_legs.rotation.y = atan2(-way.x, -way.z)
		_prints.press(position, way)
	_feet.play()
	_next_step = lerpf(slow_pace, fast_pace, _exam.pressure())
	_steps_left -= 1
	if _steps_left <= 0 and not (_visit is Vector3 or _is_leaving):
		_steps_left = randi_range(steps_between_pauses.x, steps_between_pauses.y)
		_next_step += randf_range(pause_seconds.x, pause_seconds.y)


func _target() -> Vector3:
	if _is_leaving:
		return _leave_by()
	return _visit if _visit is Vector3 else _stop(_goal)


## With the paper left alone it goes on to the front of the hall and waits there.
func _is_calm() -> bool:
	return _exam.calm() > 0.4 and _stop(_goal).z < -4.0


## Nobody gets up into it. It then goes on from the nearest place that is free.
func _make_room() -> void:
	var feet: Vector3 = _local(player.global_position)
	if position.distance_to(feet) > respect * 1.5:
		return
	var best: float = INF
	for index: int in route.get_child_count():
		var away: float = _stop(index).distance_to(feet)
		if away > respect * 1.5 and away < best:
			best = away
			_goal = index
	position = _stop(_goal)


func _is_in_the_way(next: Vector3) -> bool:
	if player.seat:
		return false
	var gap: Vector3 = _local(player.global_position) - next
	gap.y = 0.0
	return gap.length() < respect


## Whoever runs into it hears that somebody stands there.
func _feel_player() -> void:
	if player.seat or _breath_in > 0.0:
		return
	var gap: Vector3 = _local(player.global_position) - position
	gap.y = 0.0
	if gap.length() < respect:
		_breath_in = breath_pause
		_breath.play()


func _is_reading() -> bool:
	if (
		not player.is_leaning()
		or _exam.state not in [ExamLoop.State.RUNNING, ExamLoop.State.OVERTIME]
	):
		return false
	var eye: Vector3 = paper.to_local(_camera.global_position)
	var way: Vector3 = paper.global_basis.inverse() * -_camera.global_basis.z
	if way.y > -0.05:
		return false
	var at: Vector3 = eye - way * (eye.y / way.y)
	return absf(at.x) < PAPER.x and absf(at.z) < PAPER.y


func _follow_eyes(delta: float) -> void:
	if not _is_reading():
		_read = 0.0
		_vanish()
		return
	_read += delta
	if is_beside or _visit is Vector3 or _is_leaving:
		return
	if _read > lerpf(comes_after.x, comes_after.y, _exam.pressure()):
		_come()


## Never the same place twice.
func _come() -> void:
	is_beside = true
	var others: Array = range(spots.get_child_count()).filter(
		func(index: int) -> bool: return index != _spot
	)
	_spot = others.pick_random()
	var place: Node3D = spots.get_child(_spot)
	position = _local(place.global_position)
	_goal = place.get_meta("stop")
	var way: Vector3 = _local(paper.global_position) - position
	_legs.rotation.y = atan2(-way.x, -way.z)
	_feet.play()
	_breath_in = breath_pause
	_breath.play()
	_legs.show()
	_set_seen(1.0)
	_fade_to(0.0, appear_seconds)


func _vanish() -> void:
	if not is_beside:
		return
	is_beside = false
	_next_step = 0.7
	_fade_to(1.0, vanish_seconds)
	_fade.tween_callback(_legs.hide)


func _fade_to(clearness: float, seconds: float) -> void:
	if _fade:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_method(_set_seen, 1.0 - clearness, clearness, seconds)


func _set_seen(clearness: float) -> void:
	for part: GeometryInstance3D in _legs.find_children("*", "GeometryInstance3D", true, false):
		part.transparency = clearness


## Through headphones: what walks behind the head sounds duller than what is in front.
func _muffle() -> void:
	var way: Vector3 = _camera.to_local(_feet.global_position).normalized()
	var behind: float = clampf(way.z, 0.0, 1.0)
	_feet.attenuation_filter_cutoff_hz = lerpf(9000.0, 1500.0, behind)


func _on_round_started(_index: int) -> void:
	_visit = null


func _on_hint(id: StringName) -> void:
	if id == &"paper_removal":
		visit(paper.global_position + Vector3(0.78, 0.0, 0.2))


## Its prints lead to the door that will open.
func _on_exam_passed() -> void:
	_vanish()
	_visit = null
	_is_leaving = true
	_next_step = 0.8


func _leave_by() -> Vector3:
	var door: Vector3 = _local(way_out.global_position) + Vector3(0.54, 0, -0.7)
	var aisle: float = door.z - 1.0
	if absf(position.z - aisle) > 0.05 and position.z < aisle:
		return Vector3(_aisle_beside(position.x), 0, aisle)
	if absf(position.x - door.x) > 0.05:
		return Vector3(door.x, 0, aisle)
	return door


## Between two rows of desks nothing stands in the way.
static func _aisle_beside(x: float) -> float:
	return clampf(roundf((x - 1.1) / 2.2) * 2.2 + 1.1, -3.3, 3.3)


func _leave() -> void:
	set_physics_process(false)
	$Shape.set_deferred("disabled", true)


func _stop(index: int) -> Vector3:
	return _local((route.get_child(index) as Node3D).global_position)


func _local(point: Vector3) -> Vector3:
	var at: Vector3 = (get_parent() as Node3D).to_local(point)
	at.y = 0.0
	return at
