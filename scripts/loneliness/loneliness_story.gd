extends Node3D

## Child of the dorm. Brings the moments of Bölüm 2 into the building: the mirror, the
## roll call in the corridor and the whispers that lead to Defne.

## The second pillar is about to fall and the player stands in the own room.
signal returned

const LINES: DialogueResource = preload("res://dialogue/loneliness.dialogue")
const Night = preload("res://scripts/atmosphere/night.gd")
const Hush = preload("res://scripts/atmosphere/hush.gd")
const Market = preload("res://scripts/loneliness/market.gd")
const HiddenRoom = preload("res://scripts/loneliness/hidden_room.gd")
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
## The line on screen, or about to be.
var _line: StringName

var _market: Market
var _hidden: HiddenRoom

@onready var _camera: Camera3D = player.get_node("Camera3D")
@onready var _mirror: Mirror = $Mirror
@onready var _roll: RollCall = $RollCall
@onready var _guide: WhisperGuide = $WhisperGuide
@onready var _speaker: AudioStreamPlayer3D = $Speaker
@onready var _whisper: AudioStreamPlayer3D = $Whisper


func _ready() -> void:
	_guide.listener = player
	_guide.whispered.connect(_on_whispered)
	_roll.name_read.connect(_on_name_read)
	_roll.answer_expected.connect(_on_answer_expected)
	_roll.unanswered.connect(_wake_building)
	_roll.answered.connect(_wake_building)
	_roll.unanswered.connect(night.give_lights_back)
	_roll.answered.connect(night.give_lights_back)
	_roll.voice_requested.connect(_on_voice_requested)
	player.used.connect(_on_player_used)
	GameState.chapter_changed.connect(_on_chapter_changed)
	_mirror.hide()
	_on_chapter_changed.call_deferred(GameState.chapter)
	night.started.connect(_begin, CONNECT_DEFERRED | CONNECT_ONE_SHOT)


func _begin() -> void:
	_market = get_parent().find_child("MarketCorridor", true, false)
	_market.whispered.connect(_on_voice_requested)
	_market.announced.connect(_on_announced)
	_market.hushed.connect(_on_market_hushed)
	_market.begin()
	_hidden = get_parent().find_child("HiddenRoom", true, false)
	_hidden.spoken.connect(_on_voice_requested)
	_hidden.rescue_started.connect(_on_rescue_started)
	_hidden.rescue_over.connect(_on_rescue_over)
	_hidden.begin()
	_guide.source = _hidden.defne
	GameState.traces.scarf_completed.connect(_guide.set_process.bind(false))
	_on_chapter_changed(GameState.chapter)


func _process(delta: float) -> void:
	var talk: bool = Subtitles.is_talk(get_tree())
	if _mirror.visible:
		_mirror.follow(_camera, delta)
	if _market:
		_market.follow(_camera.global_position, delta, _is_roll_heard() or talk)
	if _hidden:
		_hidden.follow(_camera)
	if _mirror.haunted and (talk or _is_roll_heard()):
		_roll.set_process(not talk)
	if (
		talk
		or not _mirror.haunted
		or _roll.state not in [RollCall.State.IDLE, RollCall.State.PAUSED]
	):
		return
	var spot: Vector3 = night.corridor_spot(_camera.global_position, _roll.config.speaker_distance)
	var ready_to_read: bool = (
		spot != Vector3.INF and night.prepare_lights(_camera, _roll.config.name_count - 1)
	)
	if _roll.state == RollCall.State.PAUSED:
		# The names are only read again where the player can hear them.
		_roll.set_process(ready_to_read)
		return
	if spot != Vector3.INF:
		_in_corridor += delta
	if ready_to_read and _in_corridor >= _roll.config.corridor_seconds:
		_roll.begin()


## Speaking into the empty corridor is the answer. Opening a door is not.
func _on_player_used(target: PhysicsBody3D) -> void:
	if target == null:
		_roll.answer()


## Outside of this chapter the glass belongs to the mirrors of the whole house.
func _set_mirror(haunted: bool) -> void:
	_mirror.haunted = haunted
	_mirror.visible = haunted
	if not haunted:
		_mirror.view.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _on_chapter_changed(chapter: GameState.Chapter) -> void:
	# After the rescue the chapter only waits for the fall of the pillar.
	var active: bool = (
		chapter == GameState.Chapter.LONELINESS and GameState.pending_pillar == 0 and night.begun
	)
	_set_mirror(active)
	if _market:
		_market.haunted = active
	# Whoever holds the whole scarf stands at her door. She is silent now.
	_guide.set_process(active and not GameState.traces.is_scarf_complete())
	_roll.set_process(active)
	if not active:
		night.give_lights_back()
		_wake_building()


## With each of the three lost names a lamp goes out. The fourth is read in the dark.
func _on_name_read(index: int) -> void:
	var spot: Vector3 = night.corridor_spot(_camera.global_position, _roll.config.speaker_distance)
	if spot != Vector3.INF:
		_speaker.global_position = spot
	if index > 1:
		night.take_light(_camera.global_position)
	_speaker.stream = names[(index - 1) % names.size()]
	_speaker.play()


## The fourth name is his. Nothing in the building makes a sound until he answers.
func _on_answer_expected() -> void:
	get_tree().call_group(Hush.GROUP, "fall_silent", INF)


func _wake_building() -> void:
	get_tree().call_group(Hush.GROUP, "wake")


func _on_voice_requested(id: StringName) -> void:
	# The own answer is only the whisper of the subtitles.
	if id != &"roll_call_answer":
		_play_whisper(id, 1.0)
	_caption(id, 1.0)


func _on_announced(id: StringName) -> void:
	_caption(id, 1.0, _market.speaker.stream.get_length())


func _on_market_hushed() -> void:
	if _line != &"market_announcement":
		return
	_cue += 1
	$Subtitles.hush()


func _on_rescue_started() -> void:
	# Now she stands here, and nothing else is heard.
	add_to_group(Subtitles.TALK)
	add_to_group(Subtitles.SCENE)
	_whisper.bus = &"Master"
	_roll.stop()
	_wake_building()
	_speaker.stop()
	_set_mirror(false)
	night.give_lights_back()


## The way out of the hidden room is the player's own door.
func _on_rescue_over() -> void:
	remove_from_group(Subtitles.TALK)
	remove_from_group(Subtitles.SCENE)
	# The scarf is around her neck.
	for id: StringName in GameState.traces.config.scarf_ids:
		GameState.give(id)
	var way: Way = Way.new()
	way.dorm = get_parent()
	way.player = player
	add_child(way)
	var home: Passage = way.join_home(_hidden.door, _hidden.defne.global_position)
	home.entered.connect(returned.emit)


func _is_roll_heard() -> bool:
	return (
		_speaker.playing
		or (
			_roll.state in [RollCall.State.READING, RollCall.State.WAITING, RollCall.State.REPLYING]
		)
	)


func _on_whispered(id: StringName, clarity: float) -> void:
	if _is_roll_heard():
		return
	if _market and _market.is_inside():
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


func _caption(id: StringName, clarity: float, seconds: float = caption_seconds) -> void:
	_cue += 1
	_line = id
	var cue: int = _cue
	var line: DialogueLine = await LINES.get_next_dialogue_line(String(id))
	if line == null or cue != _cue:
		return
	$Subtitles.say(line, seconds, lerpf(0.55, 1.0, clarity))
