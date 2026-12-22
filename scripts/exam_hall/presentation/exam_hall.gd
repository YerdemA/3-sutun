extends Node3D

@export var slide_seconds: float = 2.4
@export var minimum_light: float = .28
@export var fade_seconds: float = .65

var _fade: Tween
var _slide: Tween
var _loop: Node

@onready var _paper: Node3D = %AnswerSheet
@onready var _origin: Transform3D = _paper.transform


# The integration scene supplies ExamLoop. The hall owns no game state.
func bind_loop(source: Node) -> void:
	if _loop == source:
		return
	var handlers: Dictionary[StringName, Callable] = {
		&"round_started": _begin_round,
		&"time_changed": show_time,
		&"round_failed": show_failure,
		&"hint_triggered": show_hint,
		&"overtime_started": $WallClock.reset_face,
		&"exam_passed": $Calendar.stop,
	}
	for event: StringName in handlers:
		if is_instance_valid(_loop):
			_loop.disconnect(event, handlers[event])
		source.connect(event, handlers[event])
	_loop = source


func _begin_round(_index: int) -> void:
	show_round(_loop.pressure())


func show_time(remaining: float, rate: float) -> void:
	$WallClock.show_time(remaining, rate)


func show_round(pressure: float) -> void:
	if _slide:
		_slide.kill()
	_paper.transform = _origin
	$WallClock.reset_face()
	var intensity: float = clampf(pressure, 0, 1)
	$Calendar.set_pressure(intensity)
	_fade_lights(lerpf(1, minimum_light, intensity))


func show_failure() -> void:
	$Calendar.stop()
	_fade_lights(0)


func show_hint(id: StringName) -> void:
	if id != &"paper_removal" or (_slide and _slide.is_running()):
		return
	_slide = create_tween()
	_slide.set_trans(Tween.TRANS_SINE)
	_slide.tween_property(_paper, "position:z", -.44, slide_seconds).set_ease(Tween.EASE_IN)
	_slide.tween_property(_paper, "rotation:x", -1.15, .32)
	_slide.parallel().tween_property(_paper, "position", Vector3(-.08, .4, -.64), .32)
	_slide.tween_property(_paper, "position", Vector3(-.16, .004, -.73), .48)
	_slide.parallel().tween_property(_paper, "rotation", Vector3(0, .3, 0), .48)


func _fade_lights(energy: float) -> void:
	if _fade:
		_fade.kill()
	_fade = create_tween().set_parallel()
	for light: OmniLight3D in $Hall/Lights.get_children():
		_fade.tween_property(light, "light_energy", energy, fade_seconds)
