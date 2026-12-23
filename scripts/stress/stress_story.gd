extends Node3D

## Child of the dorm. Leads from the room to the study hall: the lecture note on the desk
## names the day of the exam, the running calendar has to be stopped on it.

## The exam is over and the player stands in the own room again.
signal returned

const Night = preload("res://scripts/atmosphere/night.gd")
const Block = preload("res://scripts/lobby/block.gd")
const HingedDoor = preload("res://scripts/room/hinged_door.gd")
const HeldPage = preload("res://scripts/loneliness/held_page.gd")
const Ink = preload("res://scripts/loneliness/trace_ink.gd")
const ExamCalendar = preload("res://scripts/stress/exam_calendar.gd")
const StressConfig = preload("res://scripts/stress/stress_config.gd")
const TEXT: Resource = preload("res://data/stress_text.tres")
const LINES: DialogueResource = preload("res://dialogue/intro.dialogue")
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
	$Board.reparent(block.levels[config.board_floor], false)
	study_door = block.nearest_door(config.study_floor, config.study_door)
	$Way.came_home.connect(_on_came_home)
	$Lead.begin(calendar, player)
	_update(GameState.chapter)


func _update(chapter: GameState.Chapter) -> void:
	var active: bool = (
		night.begun and chapter == GameState.Chapter.STRESS and GameState.pending_pillar == 0
	)
	calendar.running = active
	$Lead.set_active(active, block.levels[config.board_floor])
	note.visible = active
	note.process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
	set_process(active)
	if active:
		$Way.prepare(get_parent(), player)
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
	_light.shine(study_door, _in_front(), config.spill_energy)
	$DoorLight/Creak.play()
	$Way.open_study(study_door, _in_front())
	_ring()


## The corridor on the side of the study door.
func _in_front() -> Vector3:
	var spot: Vector3 = study_door.global_position
	spot.z = block.to_global(Vector3(0, 0, -9.5)).z
	return spot


## The bell of the lesson, two floors up, until the player has come.
func _ring() -> void:
	var bell: AudioStreamPlayer3D = $Bell
	bell.global_position = study_door.global_position + Vector3.UP * 2.4
	while is_processing() and player.global_position.distance_to(bell.global_position) > 5.0:
		bell.play()
		await get_tree().create_timer(config.bell_seconds).timeout


func _on_came_home() -> void:
	_light.hide()
	_update(GameState.chapter)
	returned.emit()
