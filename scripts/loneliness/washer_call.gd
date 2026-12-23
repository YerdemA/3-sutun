extends AudioStreamPlayer3D

## A washing machine runs in the basement after the first pillar fell, and can be heard
## up the stairs. It stops when somebody comes in, and the first trace is right there.

const Night = preload("res://scripts/atmosphere/night.gd")
const Block = preload("res://scripts/lobby/block.gd")
const TRACE: StringName = &"scarf_1"
## In front of the machines, in the space of the laundry.
const SPOT: Vector3 = Vector3(-3.2, 0.9, 1.6)

@export var night: Night
@export var block: Block
@export var player: CharacterBody3D
@export var stop_seconds: float = 0.7

var _room: Node3D


func _ready() -> void:
	(stream as AudioStreamOggVorbis).loop = true
	set_process(false)
	GameState.chapter_changed.connect(_update.unbind(1))
	_begin.call_deferred()
	night.started.connect(_update, CONNECT_DEFERRED)


func _begin() -> void:
	_room = block.levels[0].get_node("Laundry")
	_update()


func _update() -> void:
	var runs: bool = (
		night.begun
		and GameState.chapter == GameState.Chapter.LONELINESS
		and GameState.pending_pillar == 0
		and not GameState.traces.has(TRACE)
	)
	set_process(runs)
	if runs:
		global_position = _room.to_global(SPOT)
		play()
	else:
		stop()


func _process(_delta: float) -> void:
	var feet: Vector3 = _room.to_local(player.global_position)
	if absf(feet.y) > 1.0 or absf(feet.x) > 4.7 or feet.z < 0.2 or feet.z > 9.5:
		return
	set_process(false)
	var fade: Tween = create_tween().set_parallel()
	fade.tween_property(self, "volume_db", -50.0, stop_seconds)
	fade.tween_property(self, "pitch_scale", 0.4, stop_seconds)
	fade.chain().tween_callback(stop)
