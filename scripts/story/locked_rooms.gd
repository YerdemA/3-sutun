extends Node

## Child of the dorm. Nearly every room is locked, so a door that opens means something.
## Some of the locked ones answer: a knock, the handle, a light that goes out.

enum Answer { KNOCK, HANDLE, LIGHT }

const Night = preload("res://scripts/atmosphere/night.gd")
const Block = preload("res://scripts/lobby/block.gd")
const HingedDoor = preload("res://scripts/room/hinged_door.gd")
const RoomsConfig = preload("res://scripts/story/rooms_config.gd")

@export var config: RoomsConfig = preload("res://data/rooms_config.tres")
@export var night: Night
@export var block: Block
@export var player: CharacterBody3D

var doors: Array[HingedDoor] = []

var _tries: int = 0

@onready var _rattle: AudioStreamPlayer3D = $Rattle
@onready var _knock: AudioStreamPlayer3D = $Knock
@onready var _light: DoorLight = $DoorLight


func _ready() -> void:
	GameState.chapter_changed.connect(_update.unbind(1))
	_begin.call_deferred()
	night.started.connect(_update, CONNECT_DEFERRED)


func _begin() -> void:
	for level: Node3D in block.levels:
		for room: Node in level.get_children():
			if room.has_node("Contents"):
				var door: HingedDoor = room.get_node("HallDoor")
				doors.append(door)
				door.refused.connect(_on_refused.bind(door))
	_update()


func _update() -> void:
	for door: HingedDoor in doors:
		door.locked = true
	if not night.begun:
		return
	for spot: Vector3 in config.open.get(GameState.chapter, []):
		var door: HingedDoor = block.nearest_door(int(spot.y), Vector3(spot.x, 0, spot.z))
		door.locked = false
		night.keep_shut(door)


func _on_refused(door: HingedDoor) -> void:
	_rattle.global_position = _handle(door)
	_rattle.play()
	if not night.begun:
		return
	_tries += 1
	var turn: int = config.answers.find(_tries)
	if turn >= 0:
		_answer(door, turn % Answer.size() as Answer)


func _handle(door: HingedDoor) -> Vector3:
	return door.closed_transform() * Vector3(door.width * 0.85, 1.05, 0)


func _answer(door: HingedDoor, kind: Answer) -> void:
	if kind == Answer.LIGHT:
		# It has been on all the time, and goes out now that somebody is outside.
		_light.shine(door, player.global_position, config.light_energy)
		await get_tree().create_timer(config.light_seconds, false).timeout
		_light.hide()
		return
	await (
		get_tree()
		. create_timer(randf_range(config.answer_seconds.x, config.answer_seconds.y), false)
		. timeout
	)
	if kind == Answer.HANDLE:
		door.rattle()
		_rattle.play()
		return
	_knock.global_position = _handle(door)
	_knock.play()
	await _knock.finished
	player.get_node("InnerVoice").think("knocked")
