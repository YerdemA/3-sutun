extends Node3D

signal collapse_finished(index: int)

const FACADE: PackedScene = preload("res://scenes/exam_hall/pillar_backdrop.tscn")

@export var final_door: bool = false
@export var facade_offset: Vector3 = Vector3(1.45, -4.8, -11.9)
@export var viewing_distance: float = 1.55
@export var hold_seconds: float = .65

var _observer: Camera3D
var _building: StaticBody3D
var _target: Vector3
var _index: int
var _held: float = 0


func _ready() -> void:
	set_process(false)


# Arm on entry to the story location. Normal room visits keep the original view.
func arm(index: int, observer: Camera3D) -> void:
	if index <= _index or index > 3 or final_door != (index == 3):
		return
	if not _building:
		var backdrop: Node3D = FACADE.instantiate()
		backdrop.position = facade_offset
		add_child(backdrop)
		_building = backdrop.get_node("Building")
		_building.collapse_finished.connect(_on_collapse_finished)
	for earlier: int in range(1, index):
		_building.collapse(earlier, true)
	_index = index
	_observer = observer
	var pillar: Node3D = _building.get_node("Pillar%d" % index)
	_target = pillar.to_global(Vector3(0, 2.8, 2.4))
	_held = 0
	set_process(true)


func _process(delta: float) -> void:
	if not _can_see_pillar():
		_held = 0
		remove_from_group(Subtitles.SCENE)
		return
	add_to_group(Subtitles.SCENE)
	_held += delta
	if _held >= hold_seconds:
		set_process(false)
		_building.collapse(_index)


func _on_collapse_finished(index: int) -> void:
	remove_from_group(Subtitles.SCENE)
	collapse_finished.emit(index)


func _can_see_pillar() -> bool:
	if not is_instance_valid(_observer) or not _observer.is_position_in_frustum(_target):
		return false
	var eye: Vector3 = to_local(_observer.global_position)
	if eye.z <= 0 or eye.z > viewing_distance:
		return false
	# The wall and centre mullion can hide the pier even within the camera frustum.
	var goal: Vector3 = to_local(_target)
	var pane: Vector3 = eye.lerp(goal, eye.z / (eye.z - goal.z))
	var right_edge: float = .91 if final_door else .63
	return (
		absf(pane.x) > .1
		and pane.x > -.87
		and pane.x < right_edge
		and pane.y > .95
		and pane.y < 2.22
	)
