extends Node3D

## The smart board of one classroom. Plays its home video, freezes and dies.

## The mother says something in the film. The story shows the caption.
signal spoken(line_id: StringName)
## The board is dark again.
signal ended

const MemoryFilm = preload("res://scripts/longing/memory_film.gd")
const LongingConfig = preload("res://scripts/longing/longing_config.gd")
const VIDEO: Shader = preload("res://shaders/home_video.gdshader")
const LINES: Array[StringName] = [&"", &"memory_table", &"memory_window"]

@export var config: LongingConfig = preload("res://data/longing_config.tres")
@export var voices: Dictionary[StringName, AudioStream] = {}

## 1 to 3, the film of this room.
var index: int = 1
var running: bool = false

var _glow: Light3D
var _picture: ShaderMaterial = ShaderMaterial.new()
var _waits_for_line: bool = false

@onready var film: MemoryFilm = $Film
@onready var _hiss: AudioStreamPlayer3D = $Hiss
@onready var _voice: AudioStreamPlayer3D = $Voice
@onready var _off: AudioStreamPlayer3D = $Off


func _ready() -> void:
	film.config = config
	film.finished.connect(_on_film_finished)
	_picture.shader = VIDEO
	_picture.set_shader_parameter("film", film.get_texture())
	(_hiss.stream as AudioStreamOggVorbis).loop = true
	set_process(false)


## `screen` is the surface of the board, `glow` the light it throws into the room.
func set_up(screen: MeshInstance3D, glow: Light3D, room_index: int) -> void:
	index = room_index
	_glow = glow
	_glow.light_energy = 0.0
	_glow.show()
	screen.material_override = _picture
	global_position = screen.global_position


func start() -> void:
	if running:
		return
	running = true
	_waits_for_line = config.line_at[index - 1] > 0.0
	film.play(index)
	_hiss.play()
	if not _waits_for_line:
		# The child in the bed only hears her hum.
		_voice.stream = voices.get(&"lullaby")
		_voice.play()
	var on: Tween = create_tween().set_parallel()
	on.tween_method(_set_power, 0.0, 1.0, config.board_seconds)
	set_process(true)


func _process(_delta: float) -> void:
	_glow.light_energy = _power() * config.board_energy * (0.86 + 0.14 * sin(film.time * 23.0))
	if _waits_for_line and film.time >= config.line_at[index - 1]:
		_waits_for_line = false
		var line: StringName = LINES[index - 1]
		_voice.stream = voices.get(line)
		_voice.play()
		spoken.emit(line)


func _on_film_finished() -> void:
	var end: Tween = create_tween()
	end.tween_method(_set_damage, 0.0, 1.0, config.frozen_seconds).set_ease(Tween.EASE_IN)
	await end.finished
	_hiss.stop()
	_voice.stop()
	_off.play()
	_set_power(0.0)
	_set_damage(0.0)
	_glow.light_energy = 0.0
	set_process(false)
	film.stop()
	running = false
	ended.emit()


func _set_power(value: float) -> void:
	_picture.set_shader_parameter("power", value)


func _power() -> float:
	return _picture.get_shader_parameter("power")


func _set_damage(value: float) -> void:
	_picture.set_shader_parameter("damage", value)
