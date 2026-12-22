extends Node3D

const STYLE: Resource = preload("res://data/exam_presentation.tres")
const LINES: DialogueResource = preload("res://dialogue/exam.dialogue")
const INNER: DialogueResource = preload("res://dialogue/intro.dialogue")

@export var auto_start: bool = true
@export var slide_seconds: float = 2.4
@export var minimum_light: float = .28
@export var fade_seconds: float = .65

var _fade: Tween
var _slide: Tween
var _loop: Node
var _inspect: bool = false
var _cue: int = 0

@onready var _paper: Node3D = %AnswerSheet
@onready var _origin: Transform3D = _paper.transform


func _ready() -> void:
	if not auto_start:
		return
	var exam: ExamLoop = $ExamLoop
	$AnswerForm.attach(exam)
	_paper.interacted.connect($AnswerForm.open)
	$CaptionTimer.timeout.connect($Subtitles.caption.hide)
	$BonusTimer.timeout.connect($Bonus.hide)
	exam.bonus_granted.connect(_bonus)
	exam.voice_requested.connect(_caption)
	exam.overtime_started.connect(_caption.bind(&"exam_overtime"))
	bind_loop(exam)
	exam.start_exam()
	show_time(exam.remaining, 1)


# Standalone hall input until the shared player dispatch lands in T-018.
func _unhandled_input(event: InputEvent) -> void:
	if not auto_start or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if (
		event is InputEventKey
		and event.pressed
		and not event.echo
		and event.physical_keycode == KEY_E
	):
		_inspect = true


func _physics_process(_delta: float) -> void:
	if not _inspect:
		return
	_inspect = false
	var camera: Camera3D = %Player.camera
	var eye: Vector3 = camera.global_position
	var end: Vector3 = eye - camera.global_basis.z * %Player.settings.door_reach
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(eye, end, 1)
	if get_world_3d().direct_space_state.intersect_ray(ray).get("collider") == _paper:
		_paper.interact(%Player)


func _bonus(seconds: int) -> void:
	$Bonus.text = STYLE.get_meta("bonus") % seconds
	$Bonus.show()
	$BonusTimer.start(STYLE.get_meta("caption_seconds"))


func _caption(id: StringName) -> void:
	_cue += 1
	var cue: int = _cue
	var intro: bool = id in [&"exam_acceptance", &"exam_outburst"]
	var source: DialogueResource = INNER if intro else LINES
	var line: DialogueLine = await source.get_next_dialogue_line(
		"inner_voice" if intro else String(id)
	)
	while line and intro and line.static_id != String(id):
		line = await source.get_next_dialogue_line(line.next_id)
	if line and cue == _cue:
		$Subtitles.caption.text = line.text
		$Subtitles.caption.show()
		$CaptionTimer.start(STYLE.get_meta("caption_seconds"))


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
	_paper.get_node("Hit").set_deferred("disabled", false)
	$Bonus.hide()
	$WallClock.reset_face()
	var intensity: float = clampf(pressure, 0, 1)
	$Calendar.set_pressure(intensity)
	_fade_lights(lerpf(1, minimum_light, intensity))


func show_failure() -> void:
	$Calendar.stop()
	_fade_lights(0)


func show_hint(id: StringName) -> void:
	if id == &"desk":
		var line: DialogueLine = await LINES.get_next_dialogue_line("exam_desk")
		%Inscription.text = line.text
		return
	if id != &"paper_removal" or (_slide and _slide.is_running()):
		return
	_paper.get_node("Hit").set_deferred("disabled", true)
	_slide = create_tween()
	_slide.tween_interval(STYLE.get_meta("paper_delay"))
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
