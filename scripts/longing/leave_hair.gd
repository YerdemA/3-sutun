extends Node3D

## The hands take the hair of the mother out of its pouch and lay it on bed four.

signal finished

const LongingConfig = preload("res://scripts/longing/longing_config.gd")
const LOW: Vector3 = Vector3(0.02, -0.7, -0.28)
const NEAR: Vector3 = Vector3(0.03, -0.12, -0.42)
## Where the player stands beside the bed, seen from the hair.
const STAND: Vector3 = Vector3(0.95, 0, 0.25)

@export var config: LongingConfig = preload("res://data/longing_config.tres")
@export var hands: Node3D
@export var let_go: AudioStreamPlayer
@export var cloth: AudioStreamPlayer

var _player: CharacterBody3D
var _camera: Camera3D
var _from: Transform3D
var _to: Transform3D

@onready var _strand: MeshInstance3D = hands.get_node("Strand")


func _ready() -> void:
	hands.hide()


## The bed has to be looked at. The body goes where the hair will lie.
func make_reach() -> PhysicsBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.set_script(InteractiveBody)
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(0.8, 0.12, 0.8)
	shape.shape = box
	body.add_child(shape)
	return body


func play(player: CharacterBody3D, spot: Marker3D) -> void:
	_player = player
	_camera = player.get_node("Camera3D")
	var wide: float = _camera.fov
	player.call("set_held", true)
	var at: Vector3 = spot.global_position
	var side: float = signf(player.global_position.x - at.x)
	var stand: Vector3 = at + Vector3(STAND.x * (side if side else 1.0), 0, STAND.z)
	stand.y = player.global_position.y
	await _look_at(stand, at + Vector3.UP * 0.25, 1.4, wide)
	# Out of the pocket, up to the eyes.
	_from = _seen(LOW)
	_to = _seen(NEAR)
	_move(0.0)
	hands.show()
	cloth.play()
	await _reach(config.hair_lift_seconds)
	await get_tree().create_timer(config.hair_look_seconds).timeout
	# Down to the sheet, where it stays.
	_from = _to
	_to = Transform3D(_from.basis, at + Vector3.UP * 0.05)
	_look_at(stand, at, config.hair_lay_seconds, config.hair_fov)
	await _reach(config.hair_lay_seconds)
	_lay_down(spot)
	let_go.play()
	await get_tree().create_timer(config.hair_look_seconds).timeout
	_from = _to
	_to = Transform3D(_from.basis, _from.origin - _camera.global_basis.y * 0.8)
	await _reach(config.hair_lift_seconds)
	hands.hide()
	await _look_at(stand, stand + Vector3(0, 1.5, -6.0), 2.2, wide)
	player.call("set_held", false)
	finished.emit()


func _lay_down(spot: Marker3D) -> void:
	_strand.reparent(spot)
	var flat: Tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	flat.tween_property(_strand, "position", Vector3(0, 0.004, 0), 0.5)
	flat.tween_property(_strand, "rotation", Vector3(PI / 2, 0.5, 0), 0.5)


func _seen(offset: Vector3) -> Transform3D:
	var level: Basis = Basis(Vector3.UP, _player.global_rotation.y)
	return Transform3D(level, _camera.global_position + _camera.global_basis * offset)


func _move(amount: float) -> void:
	hands.global_transform = _from.interpolate_with(_to, amount)


func _reach(seconds: float) -> void:
	var move: Tween = create_tween().set_trans(Tween.TRANS_SINE)
	move.tween_method(_move, 0.0, 1.0, seconds)
	await move.finished


func _look_at(from: Vector3, target: Vector3, seconds: float, fov: float) -> void:
	var way: Vector3 = target - from - Vector3.UP * _camera.position.y
	var yaw: float = atan2(-way.x, -way.z)
	var turn: float = _player.rotation.y + angle_difference(_player.global_rotation.y, yaw)
	var look: Tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	look.tween_property(_player, "global_position", from, seconds)
	look.tween_property(_player, "rotation:y", turn, seconds)
	look.tween_property(
		_camera, "rotation:x", atan2(way.y, Vector2(way.x, way.z).length()), seconds
	)
	look.tween_property(_camera, "fov", fov, seconds)
	await look.finished
