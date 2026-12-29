extends Node

## Child of the player. The head sinks a little with every foot that comes down, and the
## breath grows short on a long way. Only the picture moves, the camera itself stays where
## the scenes expect it. The head can be kept still in the settings.

const GaitConfig = preload("res://scripts/room/gait_config.gd")
const Footsteps = preload("res://scripts/room/footsteps.gd")

@export var config: GaitConfig = preload("res://data/gait.tres")
@export var footsteps: Footsteps
@export var camera: Camera3D
@export var breaths: Array[AudioStream] = []

## 0 rested, 1 out of breath.
var effort: float = 0.0

var _strength: float = 0.0
var _left: float = 0.0
var _is_in: bool = true

@onready var _body: CharacterBody3D = get_parent()
@onready var _breath: AudioStreamPlayer = $Breath


func _process(delta: float) -> void:
	var walks: bool = footsteps.phase > 0.0 and _body.seat == null
	_move_head(walks and GameSettings.is_head_moving, delta)
	effort = move_toward(
		effort,
		1.0 if walks else 0.0,
		delta / (config.tire_seconds if walks else config.rest_seconds)
	)
	_breathe(delta)


func _move_head(moves: bool, delta: float) -> void:
	_strength = move_toward(_strength, 1.0 if moves else 0.0, delta / config.settle_seconds)
	if _strength <= 0.0:
		camera.v_offset = 0.0
		camera.h_offset = 0.0
		return
	var side: float = -1.0 if footsteps.taken % 2 else 1.0
	# Lowest at the step, highest between two of them.
	var goal: Vector2 = Vector2(
		side * sin(footsteps.phase * PI) * config.sway,
		-config.sink * cos(footsteps.phase * PI) ** 2
	)
	var share: float = 1.0 - exp(-18.0 * delta)
	camera.h_offset = lerpf(camera.h_offset, goal.x * _strength, share)
	camera.v_offset = lerpf(camera.v_offset, goal.y * _strength, share)


## Nobody breathes into a scene, there every sound has its place.
func _breathe(delta: float) -> void:
	if _breath.playing or breaths.size() < 2:
		return
	_left -= delta
	if _left > 0.0 or Subtitles.is_scene(get_tree()):
		return
	_breath.stream = breaths[0 if _is_in else 1]
	_breath.volume_db = lerpf(config.loudness_db.x, config.loudness_db.y, effort)
	_breath.pitch_scale = lerpf(0.92, 1.12, effort) * randf_range(0.97, 1.03)
	_breath.play()
	_left = 0.12 if _is_in else lerpf(config.pause.x, config.pause.y, effort)
	_is_in = not _is_in
