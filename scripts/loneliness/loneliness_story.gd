extends Node3D

## Child of the dorm. Brings the moments of Bölüm 2 into the building: the mirror, the
## roll call in the corridor and the whispers that lead to Defne.

const LINES: DialogueResource = preload("res://dialogue/loneliness.dialogue")
const Night = preload("res://scripts/atmosphere/night.gd")
const Mirror = preload("res://scripts/loneliness/mirror.gd")

@export var night: Night
@export var player: CharacterBody3D
@export var voices: Dictionary[StringName, AudioStream] = {}
@export var names: Array[AudioStream] = []
@export var caption_seconds: float = 3.5
@export var muffled_hz: float = 900.0
@export var clear_hz: float = 5200.0

var _in_corridor: float = 0.0
var _cue: int = 0

@onready var _camera: Camera3D = player.get_node("Camera3D")
@onready var _mirror: Mirror = $Mirror
@onready var _roll: RollCall = $RollCall
@onready var _guide: WhisperGuide = $WhisperGuide
@onready var _speaker: AudioStreamPlayer3D = $Speaker
@onready var _whisper: AudioStreamPlayer3D = $Whisper
@onready var _own: AudioStreamPlayer = $Own


func _ready() -> void:
	_guide.listener = player
	_guide.whispered.connect(_on_whispered)
	_roll.name_read.connect(_on_name_read)
	_roll.unanswered.connect(night.give_lights_back)
	_roll.answered.connect(night.give_lights_back)
	_roll.voice_requested.connect(_on_voice_requested)
	player.used.connect(func(_target: PhysicsBody3D) -> void: _roll.answer())
	$CaptionTimer.timeout.connect($Subtitles.caption.hide)
	GameState.chapter_changed.connect(_on_chapter_changed)
	_begin.call_deferred()


## The night begins after this node is ready.
func _begin() -> void:
	_mirror.visible = night.begun
	_on_chapter_changed(GameState.chapter)


func _process(delta: float) -> void:
	_mirror.follow(_camera, delta)
	if not _mirror.haunted or _roll.state != RollCall.State.IDLE:
		return
	var spot: Vector3 = night.corridor_spot(_camera.global_position, _roll.config.speaker_distance)
	if spot == Vector3.INF:
		return
	_in_corridor += delta
	if _in_corridor >= _roll.config.corridor_seconds:
		_roll.begin()


func _on_chapter_changed(chapter: GameState.Chapter) -> void:
	var active: bool = chapter == GameState.Chapter.LONELINESS and night.begun
	_mirror.haunted = active
	_guide.set_process(active)
	_roll.set_process(active)
	if not active:
		night.give_lights_back()


## With each of the three lost names a lamp goes out. The fourth is read in the dark.
func _on_name_read(index: int) -> void:
	if index == 1:
		var spot: Vector3 = night.corridor_spot(
			_camera.global_position, _roll.config.speaker_distance
		)
		if spot != Vector3.INF:
			_speaker.global_position = spot
	elif index <= _roll.config.name_count:
		night.take_light(_camera.global_position)
	_speaker.stream = names[(index - 1) % names.size()]
	_speaker.play()


func _on_voice_requested(id: StringName) -> void:
	if id == &"roll_call_answer":
		_own.stream = voices.get(id)
		_own.play()
	else:
		_play_whisper(id, 1.0)
	_caption(id, 1.0)


func _on_whispered(id: StringName, clarity: float) -> void:
	if _roll.state not in [RollCall.State.IDLE, RollCall.State.DONE] or _speaker.playing:
		return
	_play_whisper(id, clarity)
	_caption(id, clarity)


func _play_whisper(id: StringName, clarity: float) -> void:
	var from: Vector3 = _camera.global_position
	var way: Vector3 = _guide.source.global_position - from
	_whisper.global_position = from + way.limit_length(_guide.config.whisper_reach)
	_whisper.attenuation_filter_cutoff_hz = lerpf(muffled_hz, clear_hz, clarity)
	_whisper.stream = voices.get(id)
	_whisper.play()


func _caption(id: StringName, clarity: float) -> void:
	_cue += 1
	var cue: int = _cue
	var line: DialogueLine = await LINES.get_next_dialogue_line(String(id))
	if line == null or cue != _cue:
		return
	$Subtitles.caption.text = line.text
	$Subtitles.caption.modulate.a = lerpf(0.55, 1.0, clarity)
	$Subtitles.caption.show()
	$CaptionTimer.start(caption_seconds)
