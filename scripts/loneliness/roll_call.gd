class_name RollCall
extends Node

## Night roll call over the loudspeaker. Three names stay unanswered, the fourth waits
## for the player. Without an answer it is read again later. Holds no sound itself.

signal name_read(index: int)
signal answer_expected
signal voice_requested(line_id: StringName)
signal unanswered
signal answered

enum State { IDLE, READING, WAITING, PAUSED, REPLYING, DONE }

const LonelinessConfig = preload("res://scripts/loneliness/loneliness_config.gd")

@export var config: LonelinessConfig = preload("res://data/loneliness_config.tres")

var state: State = State.IDLE

var _index: int = 0
var _left: float = 0.0


func _process(delta: float) -> void:
	advance(delta)


func begin() -> void:
	if state == State.IDLE:
		_read(1)


## Nobody is called any more, not even in the middle of a name.
func stop() -> void:
	state = State.DONE


## The interaction while the loudspeaker waits. Too early or too late does nothing.
func answer() -> bool:
	if state != State.WAITING:
		return false
	state = State.REPLYING
	_left = config.reply_delay
	voice_requested.emit(&"roll_call_answer")
	return true


func advance(delta: float) -> void:
	if state == State.IDLE or state == State.DONE:
		return
	_left -= delta
	if _left > 0.0:
		return
	match state:
		State.READING:
			_read(_index + 1)
		State.WAITING:
			state = State.PAUSED
			_left = config.repeat_delay
			unanswered.emit()
		State.PAUSED:
			_read(1)
		State.REPLYING:
			state = State.DONE
			voice_requested.emit(&"roll_call_reply")
			answered.emit()


func _read(index: int) -> void:
	_index = index
	var last: bool = index >= config.name_count
	state = State.WAITING if last else State.READING
	_left = config.answer_seconds if last else config.silence_after_name
	name_read.emit(index)
	if last:
		answer_expected.emit()
