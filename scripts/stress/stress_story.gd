extends Node3D

## Child of the dorm. Leads from the room to the study hall: the lecture note on the desk
## names the day of the exam, the running calendar has to be stopped on it.

const Night = preload("res://scripts/atmosphere/night.gd")
const Block = preload("res://scripts/lobby/block.gd")
const HingedDoor = preload("res://scripts/room/hinged_door.gd")
const HeldPage = preload("res://scripts/loneliness/held_page.gd")
const Ink = preload("res://scripts/loneliness/trace_ink.gd")
const ExamCalendar = preload("res://scripts/stress/exam_calendar.gd")
const StressConfig = preload("res://scripts/stress/stress_config.gd")
const TEXT: Resource = preload("res://data/stress_text.tres")
const LINES: DialogueResource = preload("res://dialogue/intro.dialogue")
const STUDY: String = "res://scenes/exam_hall/study_hall.tscn"
const INK_SIZE: float = 0.034

@export var config: StressConfig
@export var night: Night
@export var block: Block
@export var player: CharacterBody3D

var study_door: HingedDoor

var _gone: int = 0

@onready var calendar: ExamCalendar = $Board/Calendar
@onready var note: InteractiveBody = $Note
@onready var _light: DoorLight = $DoorLight
@onready var _held: HeldPage = $HeldPage
@onready var _camera: Camera3D = player.get_node("Camera3D")


func _ready() -> void:
	$Board/Title.text = TEXT.get_meta("board")
	_held.camera = _camera
	Ink.written(note, _note_words(), INK_SIZE)
	note.interacted.connect(_on_note_used)
	calendar.day_gone.connect(_on_day_gone)
	calendar.found.connect(_on_day_found)
	$CaptionTimer.timeout.connect($Subtitles.caption.hide)
	GameState.chapter_changed.connect(_update)
	_begin.call_deferred()


## The night begins after this node is ready.
func _begin() -> void:
	# The board is a part of the floor and is hidden together with it.
	$Board.reparent(block.levels[config.study_floor], false)
	study_door = block.nearest_door(config.study_floor, config.study_door)
	study_door.toggled.connect(_on_study_door_toggled)
	$Lead.begin(calendar, player)
	_update(GameState.chapter)


func _update(chapter: GameState.Chapter) -> void:
	var active: bool = (
		night.begun and chapter == GameState.Chapter.STRESS and GameState.pending_pillar == 0
	)
	calendar.running = active
	$Lead.set_active(active, block.levels[config.study_floor])
	note.visible = active
	note.process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
	set_process(active)
	if active:
		night.keep_shut(study_door)
		night.hold_light(&"calendar", calendar.global_position)
	else:
		night.release_light(&"calendar")
		_light.hide()


func _process(delta: float) -> void:
	calendar.follow(_camera, delta)


func _note_words() -> String:
	return TEXT.get_meta("note") % config.note_number


func _on_note_used(_actor: CharacterBody3D) -> void:
	if _held.visible:
		return
	note.hide()
	var sheet: Node3D = Node3D.new()
	Ink.written(sheet, _note_words(), INK_SIZE)
	await _held.read(sheet, config.note_seconds)
	note.visible = is_processing()


func _on_day_gone(_day: int) -> void:
	_gone += 1
	if _gone != config.days_until_line:
		return
	var line: DialogueLine = await LINES.get_next_dialogue_line("inner_voice")
	$Subtitles.caption.text = line.text
	$Subtitles.caption.show()
	$CaptionTimer.start(config.line_seconds)


## The closed way opens: light behind one of the doors.
func _on_day_found() -> void:
	study_door.set_open(false)
	_light.shine(study_door, player.global_position, config.spill_energy)
	$DoorLight/Creak.play()


func _on_study_door_toggled(opening: bool) -> void:
	if not opening or not _light.visible:
		return
	player.call("set_held", true)
	_light.flood(config.haze_open, study_door.swing_seconds * 0.4)
	SceneFade.change_to(get_tree(), STUDY)
