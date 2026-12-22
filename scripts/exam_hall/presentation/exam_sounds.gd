extends Node3D

## Everything heard in the exam hall: the clock, the bell and the invigilator, who is
## only ever a pair of shoes between the desks.

@export var ticks: Array[AudioStream] = []
@export var heels: Array[AudioStream] = []
@export var route: Node3D
@export var stride: float = 0.78
@export var slow_pace: float = 0.95
@export var fast_pace: float = 0.62
## Now and then the shoes stop, longest when they are close to the player.
@export var pause_seconds: Vector2 = Vector2(1.5, 5.5)
@export var steps_between_pauses: Vector2i = Vector2i(5, 13)

## Ticks heard since the exam began.
var ticked: int = 0

var _exam: ExamLoop
var _second: int = -1
var _goal: int = 0
var _next_step: float = 2.0
var _steps_left: int = 7
## Set when the shoes are called to the player's desk.
var _visit: Variant = null

@onready var _clock: AudioStreamPlayer3D = $Clock
@onready var _shoes: AudioStreamPlayer3D = $Shoes
@onready var _bell: AudioStreamPlayer3D = $Bell
@onready var _tone: AudioStreamPlayer = $Tone


func _ready() -> void:
	set_process(false)
	# Set once: changing the stream of a playing node would cut off its echo.
	_clock.stream = _mix(ticks, AudioStreamRandomizer.PLAYBACK_SEQUENTIAL)
	_shoes.stream = _mix(heels, AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS)


func attach(exam: ExamLoop) -> void:
	_exam = exam
	exam.time_changed.connect(_on_time_changed)
	exam.round_started.connect(_on_round_started)
	exam.round_failed.connect(_bell.play)
	exam.exam_passed.connect(set_process.bind(false))
	exam.hint_triggered.connect(_on_hint)
	_shoes.position = _stop(0)
	(_tone.stream as AudioStreamOggVorbis).loop = true
	_tone.play()
	set_process(true)


## Walks to `point` and stays there until the round ends.
func visit(point: Vector3) -> void:
	_visit = to_local(point)
	_visit.y = _shoes.position.y


func _process(delta: float) -> void:
	if _exam.state == ExamLoop.State.BREAK:
		return
	_next_step -= delta
	if _next_step > 0.0:
		return
	_step()


func _step() -> void:
	var goal: Vector3 = _visit if _visit is Vector3 else _stop(_goal)
	if _shoes.position.distance_to(goal) < 0.05:
		if _visit is Vector3:
			_next_step = 1.0
			return
		_goal = (_goal + 1) % route.get_child_count()
		goal = _stop(_goal)
	_shoes.position = _shoes.position.move_toward(goal, stride)
	_shoes.play()
	_next_step = lerpf(slow_pace, fast_pace, _exam.pressure())
	_steps_left -= 1
	if _steps_left <= 0 and not _visit is Vector3:
		_steps_left = randi_range(steps_between_pauses.x, steps_between_pauses.y)
		_next_step += randf_range(pause_seconds.x, pause_seconds.y)


func _on_time_changed(remaining: float, _rate: float) -> void:
	var second: int = ceili(remaining)
	if second == _second:
		return
	_second = second
	ticked += 1
	_clock.play()


func _on_round_started(_index: int) -> void:
	_second = -1
	_visit = null


func _on_hint(id: StringName) -> void:
	if id == &"paper_removal":
		visit(%Seat.global_position + Vector3(0.75, 0.0, 0.0))


func _stop(index: int) -> Vector3:
	return to_local((route.get_child(index) as Node3D).global_position)


static func _mix(
	streams: Array[AudioStream], mode: AudioStreamRandomizer.PlaybackMode
) -> AudioStreamRandomizer:
	var mix: AudioStreamRandomizer = AudioStreamRandomizer.new()
	mix.playback_mode = mode
	mix.random_pitch = 1.04
	for stream: AudioStream in streams:
		mix.add_stream(-1, stream)
	return mix
