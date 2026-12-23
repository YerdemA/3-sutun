extends AnimatableBody3D

signal toggled(opening: bool)
## Somebody tried the handle while it was locked.
signal refused

@export var swing_seconds: float = 0.55
@export var width: float = 1.0
@export var height: float = 2.12
@export var swing_degrees: float = 90.0
## A locked leaf moves a little in its frame and falls back.
@export var locked: bool = false

var _opening: bool = false
var _angle: float = 0.0
var _clearance: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()

@onready var _closed: Transform3D = transform
@onready var _panel: CollisionShape3D = $Panel


func _ready() -> void:
	$Leaf.scale.x = width
	_panel.position = Vector3(width / 2.0, height / 2.0 + 0.015, 0.0)
	var slab: BoxShape3D = _panel.shape.duplicate()
	slab.size.x = width
	slab.size.y = height
	_panel.shape = slab
	_clearance.shape = _panel.shape
	_clearance.collision_mask = 2
	set_physics_process(false)


func interact(_actor: CharacterBody3D) -> void:
	toggle()


func toggle() -> void:
	if locked:
		rattle()
		refused.emit()
		return
	set_open(not _opening)
	toggled.emit(_opening)


func rattle() -> void:
	if is_physics_processing() or not is_zero_approx(_angle):
		return
	var shake: Tween = create_tween()
	for degrees: float in [0.7, 0.0, 0.5, 0.0]:
		var pose: Transform3D = _closed.rotated_local(Vector3.UP, deg_to_rad(degrees))
		shake.tween_property(self, "transform", pose, 0.06)


func set_open(opening: bool) -> void:
	_opening = opening
	set_physics_process(true)


## Where the leaf stands when it is shut, whatever it does now.
func closed_transform() -> Transform3D:
	return (get_parent() as Node3D).global_transform * _closed


func is_open() -> bool:
	return _opening


func shut_at_once() -> void:
	_opening = false
	_angle = 0.0
	transform = _closed
	set_physics_process(false)


## Leaves the door standing partly open at once. The next use opens it fully, even if it
## was locked before.
func set_ajar(degrees: float) -> void:
	locked = false
	_opening = false
	_angle = deg_to_rad(degrees)
	transform = _closed.rotated_local(Vector3.UP, _angle)


func _physics_process(delta: float) -> void:
	var arc: float = deg_to_rad(swing_degrees)
	var target: float = arc if _opening else 0.0
	var next: float = move_toward(_angle, target, delta * absf(arc) / swing_seconds)
	var pose: Transform3D = _closed.rotated_local(Vector3.UP, next)
	# Wait instead of pushing a player standing in the swing arc.
	_clearance.transform = (
		global_transform.rotated_local(Vector3.UP, next - _angle) * _panel.transform
	)
	if not get_world_3d().direct_space_state.intersect_shape(_clearance, 1).is_empty():
		return
	transform = pose
	_angle = next
	if is_equal_approx(_angle, target):
		set_physics_process(false)
