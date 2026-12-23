extends Node3D

## Leads from the bed to the calendar without a word on the screen: the phone lights the
## note on the desk, days tear off the calendar out in the corridor until somebody comes,
## and the torn leaves lie on the way there.

const StressConfig = preload("res://scripts/stress/stress_config.gd")
const ExamCalendar = preload("res://scripts/stress/exam_calendar.gd")
const TEXT: Resource = preload("res://data/stress_text.tres")
## Pale enough to be seen in the dark.
const PAPER: Material = preload("res://data/torn_leaf.tres")
const LEAF_HEIGHT: float = 0.0035

@export var config: StressConfig

var _calendar: ExamCalendar
var _player: CharacterBody3D
var _date: int
var _trail: Array[Node3D] = []
var _tear_in: float
var _date_in: float

@onready var _phone: Node3D = $Phone


func _ready() -> void:
	set_process(false)
	_phone.hide()


func begin(calendar: ExamCalendar, player: CharacterBody3D) -> void:
	_calendar = calendar
	_player = player
	_show_date(config.opening_day)
	_tear_in = config.restless_seconds
	_date_in = config.date_seconds


func set_active(active: bool, level: Node3D) -> void:
	set_process(active)
	if not active:
		_phone.hide()
		for leaf: Node3D in _trail:
			leaf.queue_free()
		_trail.clear()
	elif _trail.is_empty():
		_scatter(level)


func _process(delta: float) -> void:
	# The phone is in the hand until the player may walk.
	if not _player.is_physics_processing():
		return
	_phone.show()
	_date_in -= delta
	if _date_in <= 0.0:
		_date_in = config.date_seconds
		_show_date(_date + 1 if _date < config.last_day else config.first_day)
	_tear_in -= delta
	if _tear_in <= 0.0 and not _calendar.noticed:
		_tear_in = config.restless_seconds
		_calendar.tear()


func _show_date(date: int) -> void:
	_date = date
	$Phone/Date.text = TEXT.get_meta("phone") % date


## The days before the first leaf on the board.
func _scatter(level: Node3D) -> void:
	for index: int in config.trail.size():
		var spot: Vector3 = config.trail[index]
		var leaf: Node3D = _calendar.leaf_of(config.opening_day - config.trail.size() + index)
		leaf.position = Vector3(spot.x, LEAF_HEIGHT, spot.y)
		leaf.rotation = Vector3(-PI / 2, deg_to_rad(spot.z), 0)
		level.add_child(leaf)
		(leaf as MeshInstance3D).material_override = PAPER
		_trail.append(leaf)
