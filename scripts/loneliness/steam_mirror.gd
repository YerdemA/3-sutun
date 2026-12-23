extends Node3D

## Child of a room on floor 6, at its washbasin. Hot water makes the mirror blind, and a
## finger that nobody sees writes on it.

signal written

const Ink = preload("res://scripts/loneliness/trace_ink.gd")

@export var ajar_degrees: float = 30.0
@export var fog_seconds: float = 6.0
@export var write_seconds: float = 3.2
@export_range(0.0, 1.0) var fog_share: float = 0.82
@export var light_energy: float = 0.75

var _fog: StandardMaterial3D
var _ink: StandardMaterial3D
var _runs: bool = false
var _done: bool = false

@onready var tap: InteractiveBody = $Tap


func _ready() -> void:
	($Water.stream as AudioStreamOggVorbis).loop = true
	Ink.writing($Glass, &"writing_3", Vector2(0.6, 0.8))
	_ink = $Glass/Ink.material_override
	_ink.albedo_color = Color(0.0, 0.02, 0.03, 0.0)
	$Glass/Ink.position.z = 0.006
	_fog = $Glass/Fog.material_override
	_fog.albedo_color.a = 0.0
	$Light.light_energy = light_energy
	tap.interacted.connect(_on_tap_used.unbind(1))


func begin(is_over: bool) -> void:
	get_parent().get_node("HallDoor").set_ajar(ajar_degrees)
	get_parent().get_node("BathDoor").set_ajar(ajar_degrees * 2.0)
	if is_over:
		_done = true
		_fog.albedo_color.a = fog_share
		_ink.albedo_color.a = 1.0


func _on_tap_used() -> void:
	_runs = not _runs
	$Water.playing = _runs
	$Steam.emitting = _runs
	$Jet.visible = _runs
	if not _runs or _done:
		return
	_done = true
	var steam: Tween = create_tween()
	steam.tween_property(_fog, "albedo_color:a", fog_share, fog_seconds)
	steam.tween_callback($Finger.play)
	steam.tween_property(_ink, "albedo_color:a", 1.0, write_seconds)
	await steam.finished
	written.emit()
