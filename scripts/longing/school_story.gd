extends Node

## Child of the school that has leaked into the dorm. The boards play the three home
## videos in order, then the figure in the last classroom asks for the hair.

## A film is over, or the figure has asked for the hair.
signal went_on

const MemoryBoard = preload("res://scripts/longing/memory_board.gd")
const MotherFigure = preload("res://scripts/longing/mother_figure.gd")
const LongingConfig = preload("res://scripts/longing/longing_config.gd")
const BOARD: PackedScene = preload("res://scenes/longing/memory_board.tscn")
const LINES: DialogueResource = preload("res://dialogue/longing.dialogue")

@export var config: LongingConfig = preload("res://data/longing_config.tres")
## Part of the dorm: no hallway, each classroom has its own way in.
@export var hosted: bool = false
## Holds Spawn, Exit and Classroom1 to Classroom3.
@export var school: Node3D
@export var player: CharacterBody3D
@export var figure: MotherFigure

var boards: Array[MemoryBoard] = []
var calling: bool = false

@onready var exit: InteractiveDoor = school.get_node("Exit")
@onready var _camera: Camera3D = player.get_node("Camera3D")
@onready var _far: AudioStreamPlayer3D = $FarLullaby
@onready var _voice: AudioStreamPlayer3D = $Voice


func _ready() -> void:
	(_far.stream as AudioStreamOggVorbis).loop = true
	($Kitchen.stream as AudioStreamOggVorbis).loop = true
	for index: int in range(1, GameState.MEMORIES + 1):
		var room: Node3D = _room(index)
		var board: MemoryBoard = BOARD.instantiate()
		add_child(board)
		board.config = config
		board.set_up(room.get_node("Board/Screen"), room.get_node("Board/Glow"), index)
		board.spoken.connect(_caption)
		board.ended.connect(_on_board_ended.bind(index))
		boards.append(board)
	if not hosted:
		var spawn: Marker3D = school.get_node("Spawn")
		player.global_position = spawn.global_position
		player.global_rotation.y = spawn.global_rotation.y
		$Kitchen.play()
	_refresh()


func _process(_delta: float) -> void:
	var next: int = GameState.memories_seen + 1
	if next > GameState.MEMORIES:
		if not GameState.mother_called and not calling and _is_near(GameState.MEMORIES):
			call_for_hair()
		return
	if not boards[next - 1].running and _is_near(next):
		_far.stop()
		_dim(next, config.film_light)
		boards[next - 1].start()
		add_to_group(Subtitles.SCENE)


## Doors and the humming follow the story. Only the next room is open.
func _refresh() -> void:
	var seen: int = GameState.memories_seen
	for index: int in range(1, GameState.MEMORIES + 1):
		_room(index).get_node("Door").locked = index > seen + 1
	exit.locked = not GameState.mother_called
	if seen < GameState.MEMORIES and not hosted:
		_far.global_position = boards[seen].global_position
		_far.play()
	else:
		_far.stop()


func call_for_hair() -> void:
	calling = true
	add_to_group(Subtitles.SCENE)
	_dim(GameState.MEMORIES, config.call_light)
	figure.global_position = _room(GameState.MEMORIES).get_node("Figure").global_position
	await get_tree().create_timer(config.figure_delay, false).timeout
	figure.face(player.global_position)
	await figure.fade_to(1.0, config.figure_seconds)
	_voice.global_position = figure.global_position + Vector3.UP * 1.5
	_voice.play()
	_caption(&"mother_call", config.figure_stays)
	await get_tree().create_timer(config.figure_stays, false).timeout
	await figure.fade_to(0.0, config.figure_seconds)
	GameState.hear_call()
	calling = false
	remove_from_group(Subtitles.SCENE)
	_refresh()
	went_on.emit()


func _on_board_ended(index: int) -> void:
	remove_from_group(Subtitles.SCENE)
	GameState.see_memory(index)
	_refresh()
	went_on.emit()


func _room(index: int) -> Node3D:
	return school.get_node("Classroom%d" % index)


## In front of the board, close enough and with a clear view of it.
func _is_near(index: int) -> bool:
	var screen: Vector3 = boards[index - 1].global_position
	var eyes: Vector3 = _camera.global_position
	if eyes.distance_to(screen) > config.board_reach:
		return false
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		eyes, eyes.lerp(screen, 0.9), 1, [player.get_rid()]
	)
	return player.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## The ceiling lights of a classroom. They never come back fully after its film.
func _dim(index: int, share: float) -> void:
	var change: Tween = create_tween().set_parallel()
	for lamp: Light3D in _room(index).find_children("*Light", "Light3D", false, false):
		if not lamp.has_meta("full"):
			lamp.set_meta("full", lamp.light_energy)
		var energy: float = lamp.get_meta("full") * share
		change.tween_property(lamp, "light_energy", energy, config.board_seconds)


func _caption(id: StringName, seconds: float = 4.5) -> void:
	var line: DialogueLine = await LINES.get_next_dialogue_line(String(id))
	$Subtitles.say(line, seconds)
