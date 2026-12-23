extends Node3D

## Child of the dorm. The lullaby leads up the floors, to one classroom after the other.
## After the call of the mother the storage in the basement is open instead.

const Night = preload("res://scripts/atmosphere/night.gd")
const Block = preload("res://scripts/lobby/block.gd")
const HingedDoor = preload("res://scripts/room/hinged_door.gd")
const DoorLight = preload("res://scripts/story/door_light.gd")
const LongingConfig = preload("res://scripts/longing/longing_config.gd")

@export var config: LongingConfig = preload("res://data/longing_config.tres")
@export var night: Night
@export var block: Block
@export var player: CharacterBody3D

## The doors that lead to the three classrooms.
var class_doors: Array[HingedDoor] = []

@onready var _light: DoorLight = $DoorLight
@onready var _lullaby: AudioStreamPlayer3D = $DoorLight/Lullaby


func _ready() -> void:
	(_lullaby.stream as AudioStreamOggVorbis).loop = true
	GameState.chapter_changed.connect(_update.unbind(1))
	_begin.call_deferred()
	night.started.connect(_update, CONNECT_DEFERRED)


## The night begins after this node is ready.
func _begin() -> void:
	for spot: Vector3 in config.class_doors:
		var door: HingedDoor = block.nearest_door(int(spot.y), Vector3(spot.x, 0, spot.z))
		night.keep_shut(door)
		class_doors.append(door)
	_update()


func _update() -> void:
	var active: bool = (
		night.begun
		and GameState.chapter == GameState.Chapter.LONGING
		and GameState.pending_pillar == 0
	)
	_storage_door().locked = not (active and GameState.mother_called)
	if not active:
		_light.hide()
		_lullaby.stop()
		return
	if $Way.school == null:
		$Way.prepare(get_parent(), player)
		$Way.story.went_on.connect(_on_went_on)
	_lead_on()


## The film has ended. The next door is chosen while the player is still in the classroom.
func _on_went_on() -> void:
	if GameState.memories_seen == GameState.MEMORIES and not GameState.mother_called:
		return
	for passage: Node in $Way.get_children():
		if passage is Passage:
			(passage as Passage).done = true
			(passage as Passage).closed.connect(_lead_on)
	# The way back has to stay, so only the sound moves on for now.
	_storage_door().locked = not GameState.mother_called
	_light.shine(_next_door(), _front_of(_next_door()), config.haze_energy)


## Light under the next door, and she sings behind it.
func _lead_on() -> void:
	var door: HingedDoor = _next_door()
	var front: Vector3 = _front_of(door)
	if not GameState.mother_called:
		door.set_open(false)
	_light.shine(door, front, config.haze_energy)
	if not _lullaby.playing:
		_lullaby.play()
	if GameState.mother_called:
		$Way.open_corridor(door, front)
	else:
		$Way.open_classroom(class_doors.find(door) + 1, door, front)


func _next_door() -> HingedDoor:
	if GameState.mother_called:
		return _storage_door()
	return class_doors[mini(GameState.memories_seen, class_doors.size() - 1)]


## A spot in the corridor in front of `door`, or in the storage.
func _front_of(door: HingedDoor) -> Vector3:
	var middle: Vector3 = door.closed_transform() * Vector3(door.width / 2.0, 0, 0)
	if door == _storage_door():
		return (door.get_parent() as Node3D).global_position
	middle.z = block.to_global(Vector3(0, 0, -9.5)).z
	return middle


func _storage_door() -> InteractiveDoor:
	return block.levels[0].get_node("linen_store/LongingDoor")
