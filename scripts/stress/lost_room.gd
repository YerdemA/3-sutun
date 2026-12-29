extends Node3D

## Room 306, where the student lost in 2025 lived. Somebody writes behind the door and
## stops as soon as it opens. The tally on the wall is the number torn off the note.

const Ink = preload("res://scripts/loneliness/trace_ink.gd")
const Hush = preload("res://scripts/atmosphere/hush.gd")
const NightConfig = preload("res://scripts/atmosphere/night_config.gd")
const NIGHT: NightConfig = preload("res://data/night.tres")
const HingedDoor = preload("res://scripts/room/hinged_door.gd")

## The face of the wall behind the beds.
const WALL: float = -2.149

@export var lamp_energy: float = 1.1
@export var spill_energy: float = 0.45
## How long the lamp stays out after the first look at the tally.
@export var dark_seconds: float = 2.6
## The tally is noticed from this far, after so long a look.
@export var look_distance: float = 3.4
@export var look_seconds: float = 0.7
## Papers all over the room: x, height, z and turn in degrees.
@export var papers: Array[Vector4] = []
## Papers on the wall: x is the height, y the place along the wall, z the tilt in degrees.
@export var wall_papers: Array[Vector3] = []

var door: HingedDoor
var player: CharacterBody3D

var _active: bool = false
var _was_opened: bool = false
var _entered: bool = false
var _watched: float = 0.0
var _noticed: bool = false

@onready var tally: InteractiveBody = $Tally
@onready var last_sheet: Node3D = $LastSheet
@onready var _pencil: AudioStreamPlayer3D = $Pencil
@onready var _lamp: OmniLight3D = $Lamp/Light


func _ready() -> void:
	(_pencil.stream as AudioStreamOggVorbis).loop = true
	Ink.writing(tally, &"tally", Vector2(0.9, 1.2))
	for index: int in papers.size():
		var spot: Vector4 = papers[index]
		var sheet: Node3D = _sheet(index)
		sheet.position = Vector3(spot.x, spot.y, spot.z)
		sheet.rotation.y = deg_to_rad(spot.w)
	for index: int in wall_papers.size():
		var spot: Vector3 = wall_papers[index]
		var sheet: Node3D = _sheet(index)
		sheet.add_child(Ink.strip())
		sheet.position = Vector3(WALL, spot.x, spot.y)
		sheet.basis = Basis(Vector3.UP, PI / 2) * Basis(Vector3.RIGHT, PI / 2)
		sheet.rotate_object_local(Vector3.UP, deg_to_rad(spot.z))
	last_sheet.add_child(Ink.sheet(&"sums_3"))
	last_sheet.hide()
	tally.interacted.connect(_on_tally_used.unbind(1))
	_set_lamp(false)
	set_process(false)


## Moves into its room. The door and the player are known from then on.
func move_in(room: Node3D, actor: CharacterBody3D) -> void:
	reparent(room, false)
	door = room.get_node("HallDoor")
	player = actor


func set_active(active: bool) -> void:
	if _active == active:
		return
	_active = active
	set_process(active)
	_set_lamp(active)
	_pencil.stop()
	if active:
		_was_opened = false
		_pencil.play()
		var corridor: Vector3 = door.global_position - global_basis.z * -2.0
		$DoorLight.shine(door, corridor, spill_energy)
	else:
		$DoorLight.hide()


func _process(delta: float) -> void:
	if not _was_opened and not door.closed_transform().is_equal_approx(door.global_transform):
		_was_opened = true
		_pencil.stop()
		$DoorLight.hide()
		# Whatever was writing holds its breath, and the building with it.
		get_tree().call_group(Hush.GROUP, "fall_silent", NIGHT.door_silence_seconds)
	if not _entered and to_local(player.global_position).z < 1.0 and _is_inside():
		_entered = true
		player.get_node("InnerVoice").think("lost_room")
	_watched = _watched + delta if _is_tally_seen() else 0.0
	if _watched > look_seconds:
		_notice()


func _is_tally_seen() -> bool:
	var eyes: Camera3D = player.get_node("Camera3D")
	var to: Vector3 = tally.global_position - eyes.global_position
	return to.length() < look_distance and to.normalized().dot(-eyes.global_basis.z) > 0.93


func _is_inside() -> bool:
	var at: Vector3 = to_local(player.global_position)
	return absf(at.x) < 2.2 and at.z > -6.6 and absf(at.y) < 1.5


func _sheet(index: int) -> Node3D:
	var sheet: Node3D = Node3D.new()
	sheet.add_child(Ink.sheet(StringName("sums_%d" % (index % 3 + 1))))
	add_child(sheet)
	return sheet


func _set_lamp(lit: bool) -> void:
	_lamp.light_energy = lamp_energy if lit else 0.0
	($Lamp/Bulb.material_override as StandardMaterial3D).emission_enabled = lit


func _on_tally_used() -> void:
	_notice()
	player.get_node("InnerVoice").think("tally_hint")


func _notice() -> void:
	if _noticed:
		return
	_noticed = true
	player.get_node("InnerVoice").think("tally")
	if not _active:
		return
	# In the dark somebody goes on writing, right behind the player.
	$Click.play()
	_set_lamp(false)
	await _pause(0.7)
	_pencil.play()
	await _pause(dark_seconds)
	_pencil.stop()
	last_sheet.show()
	$Click.play()
	_set_lamp(_active)


func _pause(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout
