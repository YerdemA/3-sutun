extends Node

## Child of the dorm. While somebody talks on the phone or the player thinks about a find,
## the building holds its breath: the sounds from afar fade out and come back slowly.
## Twice in the story even the hum of the building and of its lamps stops.

const Acoustics = preload("res://scripts/atmosphere/acoustics.gd")
const BUS: StringName = &"FromAfar"
const HUM: StringName = &"Hum"
const GROUP: StringName = &"hush"
const SILENT_DB: float = -70.0

@export var config: Resource
@export var sounds: Array[AudioStreamPlayer3D] = []
## Players that belong to the building itself.
@export var hums: Array[Node] = []

## 1 while everything can be heard, 0 in silence.
var level: float = 1.0
var hum_level: float = 1.0

var _bus: int
var _hum: int
## How much longer nothing at all is heard.
var _silent: float = 0.0


func _ready() -> void:
	add_to_group(GROUP)
	Acoustics.bus()
	_bus = _find_bus(BUS, Acoustics.BUS)
	_hum = _find_bus(HUM, &"Master")
	_apply()
	for hum: Node in hums:
		hum.set("bus", HUM)
	for sound: AudioStreamPlayer3D in sounds:
		sound.bus = BUS


func _exit_tree() -> void:
	level = 1.0
	hum_level = 1.0
	_apply()


func _process(delta: float) -> void:
	_silent = maxf(_silent - delta, 0.0)
	var is_silent: bool = _silent > 0.0
	var before: Vector2 = Vector2(level, hum_level)
	level = _follow(level, is_silent or Subtitles.is_talk(get_tree()), delta)
	hum_level = _follow(hum_level, is_silent, delta)
	if before != Vector2(level, hum_level):
		_apply()


## The whole building stops. It comes back slowly after `seconds`, or after `wake`.
func fall_silent(seconds: float) -> void:
	_silent = seconds


func wake() -> void:
	_silent = 0.0


func _follow(now: float, is_quiet: bool, delta: float) -> float:
	if is_quiet:
		return move_toward(now, 0.0, delta / config.hush_seconds)
	return move_toward(now, 1.0, delta / config.return_seconds)


func _find_bus(title: StringName, leads_to: StringName) -> int:
	if AudioServer.get_bus_index(title) < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, title)
	var index: int = AudioServer.get_bus_index(title)
	AudioServer.set_bus_send(index, leads_to)
	return index


func _apply() -> void:
	AudioServer.set_bus_volume_db(_bus, maxf(linear_to_db(level), SILENT_DB))
	AudioServer.set_bus_volume_db(_hum, maxf(linear_to_db(hum_level), SILENT_DB))
