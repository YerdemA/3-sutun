class_name WhisperGuide
extends Node

## Decides when Defne whispers and how clear she sounds. Whispers grow slightly clearer
## closer to her: a guide the player should never notice.

signal whispered(line_id: StringName, clarity: float)

const LonelinessConfig = preload("res://scripts/loneliness/loneliness_config.gd")

@export var config: LonelinessConfig = preload("res://data/loneliness_config.tres")
@export var listener: Node3D
@export var source: Node3D

var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _left: float = 0.0
var _last: StringName = &""


func _ready() -> void:
	_left = _gap()


func _process(delta: float) -> void:
	advance(delta)


## Never into a talk, and not right after one.
func advance(delta: float) -> void:
	if is_inside_tree() and Subtitles.is_talk(get_tree()):
		_left = maxf(_left, config.whisper_rest)
		return
	_left -= delta
	if _left > 0.0 or not is_instance_valid(listener) or not is_instance_valid(source):
		return
	_left = _gap()
	_last = _pick()
	if _last != &"":
		var distance: float = listener.global_position.distance_to(source.global_position)
		whispered.emit(_last, clarity_at(distance))


func clarity_at(distance: float) -> float:
	var nearness: float = clampf(
		inverse_lerp(config.blurred_distance, config.clear_distance, distance), 0.0, 1.0
	)
	return lerpf(config.clarity_far, config.clarity_near, nearness)


func _gap() -> float:
	return rng.randf_range(config.whisper_gap_min, config.whisper_gap_max)


## Never the same whisper twice in a row, unless there is only one.
func _pick() -> StringName:
	var choices: Array[StringName] = config.whisper_ids.duplicate()
	if choices.size() > 1:
		choices.erase(_last)
	return &"" if choices.is_empty() else choices[rng.randi_range(0, choices.size() - 1)]
