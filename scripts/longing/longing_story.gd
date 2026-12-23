extends Node3D

## Child of the dorm. One door of the second floor leads to the school until the mother
## has called. After that the storage in the basement is open instead.

const Night = preload("res://scripts/atmosphere/night.gd")
const Block = preload("res://scripts/lobby/block.gd")
const HingedDoor = preload("res://scripts/room/hinged_door.gd")
const LongingConfig = preload("res://scripts/longing/longing_config.gd")
const SCHOOL: String = "res://scenes/longing/school_chapter.tscn"
const CORRIDOR: String = "res://scenes/longing/corridor_chapter.tscn"

@export var config: LongingConfig = preload("res://data/longing_config.tres")
@export var night: Night
@export var block: Block
@export var player: CharacterBody3D

var school_door: HingedDoor

@onready var _light: Node3D = $DoorLight
@onready var _haze: ShaderMaterial = $DoorLight/Haze.material_override
@onready var _spill: ShaderMaterial = $DoorLight/Spill.material_override
@onready var _lullaby: AudioStreamPlayer3D = $DoorLight/Lullaby


func _ready() -> void:
	_light.hide()
	(_lullaby.stream as AudioStreamOggVorbis).loop = true
	GameState.chapter_changed.connect(_update)
	_begin.call_deferred()


## The night begins after this node is ready.
func _begin() -> void:
	school_door = _find_door()
	night.keep_shut(school_door)
	school_door.toggled.connect(_on_school_door_toggled)
	_storage_door().toggled.connect(_on_storage_door_toggled)
	_update(GameState.chapter)
	if GameState.came_from == &"school" and night.begun:
		_arrive()
	GameState.came_from = &""


func _update(chapter: GameState.Chapter) -> void:
	var active: bool = (
		night.begun and chapter == GameState.Chapter.LONGING and GameState.pending_pillar == 0
	)
	var leaks: bool = active and not GameState.mother_called
	_light.visible = active
	if leaks:
		school_door.set_open(false)
		_light.global_transform = school_door.closed_transform()
	else:
		# Light under the storage door now. The other side of that leaf faces the player.
		var storage: InteractiveDoor = _storage_door()
		_light.global_transform = storage.closed_transform().rotated_local(Vector3.UP, PI)
		_light.translate_object_local(Vector3.LEFT * storage.width)
	_haze.set_shader_parameter("energy", 0.0)
	_spill.set_shader_parameter("energy", config.haze_energy)
	if leaks:
		_lullaby.play()
	else:
		_lullaby.stop()
	_storage_door().locked = not (active and GameState.mother_called)


## The haze fills the doorway, so nobody sees an ordinary room behind it.
func _on_school_door_toggled(opening: bool) -> void:
	if not opening or not _lullaby.playing:
		return
	player.call("set_held", true)
	var grow: Tween = create_tween()
	grow.tween_method(_set_haze, 0.0, config.haze_open, school_door.swing_seconds * 0.4)
	SceneFade.change_to(get_tree(), SCHOOL)


func _set_haze(energy: float) -> void:
	_haze.set_shader_parameter("energy", energy)


func _on_storage_door_toggled(opening: bool) -> void:
	if opening:
		SceneFade.change_to(get_tree(), CORRIDOR)


## Out of the same door, with the corridor in front.
func _arrive() -> void:
	var middle: Vector3 = school_door.closed_transform() * Vector3(school_door.width / 2.0, 0, 0)
	var out: Vector3 = _outwards()
	player.global_position = middle + out * 0.8 + Vector3.UP * 0.01
	player.global_rotation.y = atan2(-out.x, -out.z)


## From the door into the corridor.
func _outwards() -> Vector3:
	var hall_z: float = block.to_global(Vector3(0, 0, -9.5)).z
	return Vector3(0, 0, signf(hall_z - school_door.global_position.z))


func _storage_door() -> InteractiveDoor:
	return block.levels[0].get_node("linen_store/LongingDoor")


func _find_door() -> HingedDoor:
	var level: Node3D = block.levels[config.school_floor]
	var nearest: HingedDoor = null
	var best: float = INF
	for door: Node in level.find_children("HallDoor", "AnimatableBody3D", true, false):
		var away: float = level.to_local(door.global_position).distance_to(config.school_door)
		if away < best:
			best = away
			nearest = door
	return nearest
