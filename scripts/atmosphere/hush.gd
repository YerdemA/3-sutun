extends Node

## Child of the dorm. While somebody talks on the phone or the player thinks about a find,
## the building holds its breath: the sounds from afar fade out and come back slowly.

const BUS: StringName = &"FromAfar"
const SILENT_DB: float = -70.0

@export var config: Resource
@export var sounds: Array[AudioStreamPlayer3D] = []

## 1 while everything can be heard, 0 in silence.
var level: float = 1.0

var _bus: int


func _ready() -> void:
	_bus = AudioServer.get_bus_index(BUS)
	if _bus < 0:
		AudioServer.add_bus()
		_bus = AudioServer.bus_count - 1
		AudioServer.set_bus_name(_bus, BUS)
	_apply()
	for sound: AudioStreamPlayer3D in sounds:
		sound.bus = BUS


func _exit_tree() -> void:
	level = 1.0
	_apply()


func _process(delta: float) -> void:
	var talk: bool = Subtitles.is_talk(get_tree())
	var goal: float = 0.0 if talk else 1.0
	if is_equal_approx(level, goal):
		return
	level = move_toward(
		level, goal, delta / (config.hush_seconds if talk else config.return_seconds)
	)
	_apply()


func _apply() -> void:
	AudioServer.set_bus_volume_db(_bus, maxf(linear_to_db(level), SILENT_DB))
