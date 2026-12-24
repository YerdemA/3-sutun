extends Node

## Child of the player's room. Shows the pillar that is due to fall and keeps the
## front of the building in step with the story. Until the player has seen the fall, the
## room does not let go: its door shuts behind the player and stays shut.

const PillarView = preload("res://scripts/exam_hall/presentation/pillar_view.gd")
const PillarBank = preload("res://scripts/exam_hall/presentation/pillar_bank.gd")
const HingedDoor = preload("res://scripts/room/hinged_door.gd")
const Sight = preload("res://scripts/atmosphere/sight.gd")

@export var window: PillarView
@export var facade: PillarBank
@export var door: HingedDoor

var holding: bool = false

var _refused: bool = false

@onready var _camera: Camera3D = %Player.get_node("Camera3D")
@onready var _thoughts: Node = %Player.get_node("InnerVoice")
@onready
var _middle: Vector3 = door.closed_transform() * Vector3(door.width / 2.0, door.height / 2.0, 0)


func _ready() -> void:
	set_process(false)
	window.collapse_finished.connect(_on_collapse_finished)
	door.refused.connect(_on_refused)
	$Groan/Pause.timeout.connect($Groan.play)
	_begin.call_deferred()


func _begin() -> void:
	# In the morning all three stand again.
	if GameState.chapter == GameState.Chapter.ENDING:
		return
	for index: int in range(1, GameState.fallen_pillars + 1):
		facade.collapse(index, true)
	if GameState.pending_pillar not in [1, 2]:
		return
	var player: CharacterBody3D = %Player
	player.position = GameState.config.room_arrival
	player.rotation = Vector3.ZERO
	show_pending()


## The third pillar is seen from the final corridor instead.
func show_pending() -> void:
	if GameState.pending_pillar not in [1, 2]:
		return
	window.arm(GameState.pending_pillar, _camera)
	set_process(true)


func _process(_delta: float) -> void:
	var into: Vector3 = _camera.global_position - _middle
	into.y = 0.0
	var room: Vector3 = window.global_position - _middle
	if into.dot(room) <= 0.0:
		return
	var config: Resource = GameState.config
	if (
		into.length() > config.shuts_at_latest
		or Sight.is_behind(_camera, _middle, config.shuts_behind)
	):
		_hold()


## Nobody touched it.
func _hold() -> void:
	set_process(false)
	holding = true
	var was_open: bool = door.is_open()
	for passage: Passage in get_tree().get_nodes_in_group(Passage.GROUP):
		if passage.far_door == door and passage.inside and not passage.finished:
			passage.finish()
			was_open = true
	door.locked = true
	if was_open:
		door.fall_shut()
		$Shut.global_position = _middle
		$Shut.play()
	$Groan.global_position = window.global_position + Vector3(0.0, 2.0, -7.0)
	$Groan/Pause.start(GameState.config.groan_seconds)
	await get_tree().create_timer(GameState.config.first_groan_seconds, false).timeout
	if holding:
		$Groan.play()
		_thoughts.think("cracking")


func _on_refused() -> void:
	if holding and not _refused:
		_refused = true
		_thoughts.think("held_in")


func _on_collapse_finished(index: int) -> void:
	_let_go()
	facade.collapse(index, true)
	GameState.confirm_pillar_fall(index)


func _let_go() -> void:
	set_process(false)
	$Groan/Pause.stop()
	if not holding:
		return
	holding = false
	_refused = false
	door.locked = false
	$Latch.global_position = _middle
	$Latch.play()
	if Sight.is_behind(_camera, _middle, GameState.config.shuts_behind):
		door.set_ajar(GameState.config.let_go_degrees)
