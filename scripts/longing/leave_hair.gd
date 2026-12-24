extends Node3D

## The hands take the hair of the mother out of the wallet and lay it on bed four.

## The hair lies on the bed, and the eyes are still on it.
signal laid
signal finished

const LongingConfig = preload("res://scripts/longing/longing_config.gd")
const LOW: Vector3 = Vector3(0.02, -0.7, -0.28)
## The left hand sinks out of the picture while the right one lays the hair down.
const WALLET_AWAY: Vector3 = Vector3(-0.45, -0.35, 0.3)
const NEAR: Vector3 = Vector3(0.03, -0.12, -0.42)
## Where the player stands beside the bed, seen from the hair.
const STAND: Vector3 = Vector3(0.85, 0, 0.3)

@export var config: LongingConfig = preload("res://data/longing_config.tres")
@export var hands: Node3D
@export var let_go: AudioStreamPlayer
@export var cloth: AudioStreamPlayer

var _player: CharacterBody3D
var _camera: Camera3D
var _from: Transform3D
var _to: Transform3D

@onready var _wallet: Node3D = hands.get_node("Wallet")
@onready var _strand: MeshInstance3D = hands.get_node("Strand")


func _ready() -> void:
	hands.hide()
	# The right hand holds the hair, which is no longer behind the window of the wallet.
	hands.get_node("Left").hide()
	_wallet.get_node("Right").hide()
	_wallet.get_node("Hair").hide()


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
	var stand: Vector3 = at + STAND
	stand.y = player.global_position.y
	await _look_at(stand, at + Vector3.UP * 0.25, config.hair_step_seconds, wide)
	# Out of the pocket, up to the eyes.
	_from = _seen(LOW)
	_to = _seen(NEAR)
	_move(0.0)
	hands.show()
	cloth.play()
	await _reach(config.hair_lift_seconds)
	await get_tree().create_timer(config.hair_look_seconds, false).timeout
	# Down to the sheet, where it stays.
	# The arms come from above, so they stay clear of the bed.
	_from = _to
	var down: Vector3 = at - stand - Vector3.UP * _camera.position.y
	var pitch: float = atan2(down.y, Vector2(down.x, down.z).length())
	var yaw: Basis = Basis(Vector3.UP, atan2(-down.x, -down.z))
	_to = Transform3D(yaw * Basis(Vector3.RIGHT, pitch), at + Vector3.UP * 0.05)
	_look_at(stand, at, config.hair_lay_seconds, config.hair_fov)
	var away: Tween = create_tween().set_trans(Tween.TRANS_SINE)
	away.tween_property(_wallet, "position", WALLET_AWAY, config.hair_lay_seconds * 0.7)
	await _reach(config.hair_lay_seconds)
	_lay_down(spot)
	let_go.play()
	laid.emit()
	await get_tree().create_timer(config.hair_look_seconds, false).timeout
	_from = _to
	_to = Transform3D(_from.basis, _from.origin - _camera.global_basis.y * 0.8)
	await _reach(config.hair_lift_seconds)
	hands.hide()
	await _look_at(stand, stand + Vector3(0, 1.5, -6.0), config.hair_rise_seconds, wide)
	player.call("set_held", false)
	finished.emit()


func _lay_down(spot: Marker3D) -> void:
	_strand.reparent(spot)
	var flat: Tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	flat.tween_property(_strand, "position", Vector3(0, 0.008, 0.06), 0.5)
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
