extends Node3D

## A page the player has just found, held up to be read. After the sixth one the pages
## are put together, and the last page shows where to go.

const LoneConfig = preload("res://scripts/loneliness/loneliness_config.gd")
const Ink = preload("res://scripts/loneliness/trace_ink.gd")
const Arm = preload("res://scripts/room/arm.gd")
## Small and close to the eyes, so that no wall cuts through it.
const SIZE: float = 0.42
const HELD: Vector3 = Vector3(-0.036, -0.079, -0.125)
const LOW: Vector3 = Vector3(-0.08, -0.4, -0.1)
## From the grip to the middle of the sheet, at full size.
const SHEET: Vector3 = Vector3(0.06, 0.148, 0.0)
## How quickly the hand follows the head.
const FOLLOW: float = 14.0

@export var config: LoneConfig = preload("res://data/loneliness_config.tres")

## False for a hand that only shows what `read` is given.
@export var shows_traces: bool = true

var camera: Camera3D
## The page in the hand, 0 for none.
var shown: int = 0

var _raised: float = 0.0
var _sheet: Node3D
var _turn: Quaternion
var _motion: Tween


func _ready() -> void:
	top_level = true
	hide()
	set_process(false)
	for part: MeshInstance3D in $Hand.find_children("*", "MeshInstance3D", true, false):
		part.layers = Arm.LAYER
	if shows_traces:
		GameState.traces.trace_found.connect(_on_trace_found)


func _process(delta: float) -> void:
	if not is_instance_valid(camera):
		return
	var view: Transform3D = camera.global_transform
	_turn = _turn.slerp(view.basis.get_rotation_quaternion(), 1.0 - exp(-FOLLOW * delta))
	var spot: Vector3 = view.origin + _turn * LOW.lerp(HELD, _raised)
	var tilt: Basis = (
		Basis(_turn) * Basis.from_euler(Vector3(-0.9 * (1.0 - _raised) - 0.12, 0, 0.05))
	)
	global_transform = Transform3D(tilt.scaled_local(Vector3.ONE * SIZE), spot)


func _on_trace_found(id: StringName, _total: int) -> void:
	var pages: Array[StringName] = GameState.traces.config.page_ids
	var index: int = pages.find(id) + 1
	if index == 0 or camera == null:
		return
	if _motion:
		_motion.kill()
	_raised = 0.0
	_turn = camera.global_basis.get_rotation_quaternion()
	_motion = create_tween().set_trans(Tween.TRANS_SINE)
	_hold(index, config.page_seconds)
	if pages.all(GameState.traces.has):
		_hold(pages.size() + 1, config.last_page_seconds)
	_motion.tween_callback(_put_away)


## Holds up any sheet that lies flat, and returns once the hand is down again.
func read(sheet: Node3D, seconds: float) -> void:
	if _motion:
		_motion.kill()
	_raised = 0.0
	_turn = camera.global_basis.get_rotation_quaternion()
	_lift(sheet)
	_motion = create_tween().set_trans(Tween.TRANS_SINE)
	_motion.tween_property(self, "_raised", 1.0, config.page_lift_seconds)
	_motion.tween_interval(seconds)
	_motion.tween_property(self, "_raised", 0.0, config.page_lift_seconds)
	_motion.tween_callback(_put_away)
	await _motion.finished


func _hold(index: int, seconds: float) -> void:
	_motion.tween_callback(_take.bind(index))
	_motion.tween_property(self, "_raised", 1.0, config.page_lift_seconds)
	_motion.tween_interval(seconds)
	_motion.tween_property(self, "_raised", 0.0, config.page_lift_seconds)


func _take(index: int) -> void:
	var sheet: Node3D = Node3D.new()
	Ink.page(sheet, index)
	_lift(sheet)
	shown = index


func _lift(sheet: Node3D) -> void:
	_clear()
	_sheet = sheet
	_sheet.position = SHEET
	_sheet.rotation.x = PI / 2
	add_child(_sheet)
	for part: VisualInstance3D in _sheet.find_children("*", "VisualInstance3D", true, false):
		part.layers = Arm.LAYER
	$Paper.play()
	show()
	set_process(true)
	_process(0.0)


func _put_away() -> void:
	_clear()
	shown = 0
	hide()
	set_process(false)


func _clear() -> void:
	if _sheet:
		_sheet.free()
		_sheet = null
