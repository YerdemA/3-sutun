extends Node3D

const VOICE: String = "res://assets/audio/vo/%s.ogg"
const STYLE: Resource = preload("res://data/exam_presentation.tres")
const WEAR: Material = preload("res://data/wear_overlay.tres")
const LINES: DialogueResource = preload("res://dialogue/exam.dialogue")
const INNER: DialogueResource = preload("res://dialogue/intro.dialogue")

@export var auto_start: bool = true
@export var player: CharacterBody3D
## Part of the dorm. The exam begins when the player sits down.
@export var hosted: bool = false
@export var slide_seconds: float = 2.4
@export var minimum_light: float = .28
@export var fade_seconds: float = .65
@export var lamp_energy: float = .62
## Until the player has found the seat, only its corner of the hall is bright.
@export var waiting_light: float = .5
## Lamps further than this from the player's desk fade faster.
@export var near_light: float = 5.0
@export var dark_reach: float = .35
## How much of the lost light comes back while the paper is left alone.
@export var calm_light: float = .8

var _fade: Tween
var _slide: Tween
var _loop: Node
var _cue: int = 0
## The light of this round, before the calm brightens it.
var _level: float = 1.0
var _pressure: float = 0.0
var _calm: float = 0.0
var _told_to_stay: bool = false

@onready var _paper: Node3D = %AnswerSheet
@onready var _origin: Transform3D = _paper.transform


func _ready() -> void:
	for part: MeshInstance3D in $Hall/Shell.find_children("*", "MeshInstance3D", true, false):
		part.material_overlay = WEAR
	$FaultyLamps.changed.connect(func() -> void: _shine(_level))
	if not auto_start:
		return
	var exam: ExamLoop = $ExamLoop
	_paper.attach(exam)
	_paper.pencil_taken.connect($Desks/Desk18/Pencil.hide)
	_paper.interacted.connect(%Seat.interact)
	player.connect("sat_down", _on_sat_down)
	player.connect("stood_up", _paper.set_writing.bind(false))
	player.connect("held_back", _on_held_back)
	exam.exam_passed.connect(%Seat.set.bind("holds", false))
	exam.voice_requested.connect(_caption)
	exam.overtime_started.connect(_caption.bind(&"exam_overtime"))
	bind_loop(exam)
	if hosted:
		_fade_lights(waiting_light)
	else:
		arrive()
		_start()
		player.call("sit", %Seat, true)


## The player is in the hall now.
func arrive() -> void:
	$Sounds.attach($ExamLoop)
	$Invigilator.attach($ExamLoop)
	$FallingSheets.attach($ExamLoop)


func _start() -> void:
	var exam: ExamLoop = $ExamLoop
	exam.start_exam()
	show_time(exam.remaining, 1)


func _on_sat_down(seat: Node3D) -> void:
	if seat != %Seat:
		return
	if $ExamLoop.state == ExamLoop.State.IDLE:
		_start()
	# The chair lets go when the exam is over.
	%Seat.holds = $ExamLoop.state != ExamLoop.State.PASSED
	_paper.set_writing(true)


func _on_held_back() -> void:
	if _told_to_stay:
		return
	_told_to_stay = true
	while Subtitles.is_someone_speaking(get_tree()):
		await get_tree().create_timer(0.3, false).timeout
	if %Seat.holds:
		_caption(&"exam_stay")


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
		var seconds: float = STYLE.get_meta("caption_seconds")
		var file: String = VOICE % line.static_id
		# His own lines are whispered by the subtitles, never by the loudspeaker.
		if line.character and ResourceLoader.exists(file):
			$Sounds/Speaker.stream = load(file)
			$Sounds/Speaker.play()
			seconds = maxf(seconds, $Sounds/Speaker.stream.get_length())
		$Subtitles.say(line, seconds)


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
	_told_to_stay = false
	$Desks/Desk18/Pencil.show()
	$WallClock.reset_face()
	_pressure = clampf(pressure, 0, 1)
	_calm = 0.0
	$Calendar.set_pressure(_pressure)
	_fade_lights(lerpf(1, minimum_light, _pressure))


## The hall breathes out while nobody writes.
func _process(_delta: float) -> void:
	if not _loop is ExamLoop or _loop.state == ExamLoop.State.BREAK:
		return
	var calm: float = _loop.calm()
	if is_equal_approx(calm, _calm):
		return
	_calm = calm
	$FaultyLamps.is_calm = calm > .4
	$Calendar.set_pressure(_pressure * (1.0 - calm))
	if _fade == null or not _fade.is_running():
		_shine(_level)


func show_failure() -> void:
	_calm = 0.0
	$Calendar.stop()
	_fade_lights(0)


func show_hint(id: StringName) -> void:
	if id == &"desk":
		var line: DialogueLine = await LINES.get_next_dialogue_line("exam_desk")
		%Inscription.text = line.text
		return
	if id != &"paper_removal" or (_slide and _slide.is_running()):
		return
	_paper.slide_away()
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
	_fade = create_tween()
	_fade.tween_method(_shine, _level, energy, fade_seconds)


func _shine(level: float) -> void:
	_level = level
	var bright: float = lerpf(level, 1.0, _calm * calm_light)
	for light: OmniLight3D in $Hall/Lights.get_children():
		$FaultyLamps.shine(light, _lamp_level(light, bright), lamp_energy)


## The far end of the hall goes dark first and the darkness comes closer every round.
func _lamp_level(light: OmniLight3D, energy: float) -> float:
	var gap: float = light.global_position.distance_to($Desks/Desk18.global_position)
	return pow(energy, 1.0 + maxf(gap - near_light, 0.0) * dark_reach) * lamp_energy
