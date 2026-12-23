class_name Passage
extends Node3D

## Joins two doorways that are nowhere near each other. Through the open door the other
## place is seen, and walking through leads there without any cut.

signal entered
signal returned
## The door has shut behind the player. The other place is all there is now.
signal closed

const GROUP: StringName = &"passages"
const HingedDoor = preload("res://scripts/room/hinged_door.gd")
const Sight = preload("res://scripts/atmosphere/sight.gd")
const SHADER: Shader = preload("res://shaders/passage.gdshader")
## The pane hangs a little behind the threshold, so the eyes never touch it.
const DEPTH: float = 0.1
## The pane reaches into the wall around the opening.
const MARGIN: float = 0.1
const VIEW_LAYERS: int = ~(3 << 9)

@export var pixels_per_metre: float = 220.0
@export var view_distance: float = 14.0
## How far the player has to go before the door shuts unseen.
@export var shut_distance: float = 2.4

var player: CharacterBody3D
var near_door: HingedDoor
var far_door: HingedDoor
## The air on the other side. Null is the air of the dorm.
var far_air: Environment
## The player comes back. The passage is over when that has happened after `done`.
var round_trip: bool = false
var done: bool = false
var inside: bool = false
var finished: bool = false

var _camera: Camera3D
var _near: Transform3D
var _far: Transform3D
var _size: Vector2
var _before: float = 0.0
var _near_air: Environment
var _view: SubViewport = SubViewport.new()
var _eye: Camera3D = Camera3D.new()
var _pane: MeshInstance3D = MeshInstance3D.new()


## `front` is a point on the side the player comes from, `room` one inside the other place.
func join(near: HingedDoor, front: Vector3, far: HingedDoor, room: Vector3) -> void:
	near_door = near
	far_door = far
	_near = doorway(near, front)
	_far = doorway(far, room).rotated_local(Vector3.UP, PI)
	_size = Vector2(near.width, near.height) + Vector2.ONE * MARGIN
	_open_towards(near, front)
	near.toggled.connect(_on_toggled)
	if near.is_open():
		_on_toggled(true)


## The middle of a threshold. +Z points to the side where `towards` lies.
static func doorway(door: HingedDoor, towards: Vector3) -> Transform3D:
	var shut: Transform3D = door.closed_transform()
	var along: Vector3 = (shut * Vector3.RIGHT - shut.origin).normalized()
	var middle: Vector3 = shut * Vector3(door.width / 2.0, 0, 0)
	var out: Vector3 = along.cross(Vector3.UP)
	if out.dot(towards - middle) < 0.0:
		out = -out
	return Transform3D(Basis(Vector3.UP.cross(out), Vector3.UP, out), middle)


## From a spot at this door to the same spot at the other one.
func shift() -> Transform3D:
	return _far * _near.affine_inverse()


func _init() -> void:
	set_physics_process(false)
	set_process(false)
	# After the player has moved.
	process_physics_priority = 10


func _ready() -> void:
	add_to_group(GROUP)
	_camera = player.get_node("Camera3D")
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_view.size = Vector2i(_size * pixels_per_metre)
	_view.positional_shadow_atlas_size = 1024
	_eye.cull_mask = VIEW_LAYERS
	_eye.environment = far_air
	_view.add_child(_eye)
	add_child(_view)
	var quad: QuadMesh = QuadMesh.new()
	quad.size = _size
	var surface: ShaderMaterial = ShaderMaterial.new()
	surface.shader = SHADER
	surface.set_shader_parameter("view", _view.get_texture())
	_pane.mesh = quad
	_pane.material_override = surface
	_pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pane.top_level = true
	_pane.hide()
	add_child(_pane)


func _on_toggled(opening: bool) -> void:
	if not opening:
		return
	_set_leaf(far_door, false)
	_before = _depth()
	_near_air = _camera.environment
	set_physics_process(true)
	set_process(true)


func _process(_delta: float) -> void:
	var from: Vector3 = _side().affine_inverse() * _camera.global_position
	var seen: bool = from.z > -DEPTH * 0.5 and from.length() < view_distance
	_pane.visible = seen
	_view.render_target_update_mode = (
		SubViewport.UPDATE_ALWAYS if seen else SubViewport.UPDATE_DISABLED
	)
	if not seen:
		return
	var here: Transform3D = _side()
	var there: Transform3D = _other_side()
	var center: Vector3 = Vector3(0, near_door.height / 2.0, -DEPTH)
	_pane.global_transform = here * Transform3D(Basis.IDENTITY, center)
	_eye.global_transform = Transform3D(there.basis, there * from)
	_eye.set_frustum(_size.y, Vector2(-from.x, center.y - from.y), from.z + DEPTH, 60.0)


func _physics_process(_delta: float) -> void:
	var from: Vector3 = _side().affine_inverse() * _camera.global_position
	var through: bool = _before > 0.0 and from.z <= 0.0 and absf(from.x) < _size.x / 2.0
	_before = from.z
	if through and from.y > 0.0 and from.y < _size.y + 0.4:
		_cross()
	elif _is_left_behind():
		finish()


## The doorway the player stands at, and the one behind the pane. +Z points at the player.
func _side() -> Transform3D:
	return _far.rotated_local(Vector3.UP, PI) if inside else _near


func _other_side() -> Transform3D:
	return _near.rotated_local(Vector3.UP, PI) if inside else _far


func _depth() -> float:
	return (_side().affine_inverse() * _camera.global_position).z


func _cross() -> void:
	var move: Transform3D = shift().affine_inverse() if inside else shift()
	player.global_transform = move * player.global_transform
	player.velocity = move.basis * player.velocity
	player.reset_physics_interpolation()
	inside = not inside
	_before = _depth()
	_camera.environment = far_air if inside else _near_air
	_eye.environment = _near_air if inside else far_air
	get_tree().call_group(&"carried", &"snap")
	(entered if inside else returned).emit()


func _is_left_behind() -> bool:
	if round_trip:
		return done and not inside and Sight.is_behind(_camera, _near.origin, shut_distance)
	return inside and Sight.is_behind(_camera, _far.origin, shut_distance)


## Unseen, both leaves stand in their frames again.
func finish() -> void:
	if finished:
		return
	finished = true
	near_door.shut_at_once()
	_set_leaf(far_door, true)
	far_door.shut_at_once()
	near_door.toggled.disconnect(_on_toggled)
	_pane.hide()
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	set_process(false)
	set_physics_process(false)
	closed.emit()


static func _set_leaf(door: HingedDoor, there: bool) -> void:
	door.visible = there
	door.get_node("Panel").set_deferred("disabled", not there)


## The leaf must not swing through the pane.
static func _open_towards(door: HingedDoor, front: Vector3) -> void:
	var shut: Transform3D = door.closed_transform()
	var angle: float = deg_to_rad(absf(door.swing_degrees))
	var leaf: Vector3 = shut.rotated_local(Vector3.UP, angle) * Vector3.RIGHT - shut.origin
	var inwards: bool = leaf.dot(front - shut.origin) > 0.0
	door.swing_degrees = absf(door.swing_degrees) * (1.0 if inwards else -1.0)
