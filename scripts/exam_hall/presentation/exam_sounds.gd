extends Node3D

## Everything heard in the exam hall apart from the steps: the clock, the bell and the air.

@export var ticks: Array[AudioStream] = []
## How much quieter the clock gets while the paper is left alone, in decibels.
@export var calm_drop: float = 14.0

## Ticks heard since the exam began.
var ticked: int = 0

var _exam: ExamLoop
var _second: int = -1

@onready var _clock: AudioStreamPlayer3D = $Clock
@onready var _bell: AudioStreamPlayer3D = $Bell
@onready var _tone: AudioStreamPlayer = $Tone
@onready var _loudness: float = _clock.volume_db


func _ready() -> void:
	# Set once: changing the stream of a playing node would cut off its echo.
	_clock.stream = _mix(ticks, AudioStreamRandomizer.PLAYBACK_SEQUENTIAL)


func attach(exam: ExamLoop) -> void:
	_exam = exam
	exam.time_changed.connect(_on_time_changed)
	exam.round_started.connect(_on_round_started)
	exam.round_failed.connect(_bell.play)
	(_tone.stream as AudioStreamOggVorbis).loop = true
	_tone.play()


func _on_time_changed(remaining: float, _rate: float) -> void:
	var second: int = ceili(remaining)
	if second == _second:
		return
	_second = second
	ticked += 1
	_clock.volume_db = _loudness - calm_drop * _exam.calm()
	_clock.play()


func _on_round_started(_index: int) -> void:
	_second = -1


static func _mix(
	streams: Array[AudioStream], mode: AudioStreamRandomizer.PlaybackMode
) -> AudioStreamRandomizer:
	var mix: AudioStreamRandomizer = AudioStreamRandomizer.new()
	mix.playback_mode = mode
	mix.random_pitch = 1.04
	for stream: AudioStream in streams:
		mix.add_stream(-1, stream)
	return mix
