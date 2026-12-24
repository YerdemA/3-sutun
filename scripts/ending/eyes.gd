extends Node

## Moves the eyes of the character through a scene, and brings hands before them.

var player: CharacterBody3D
var camera: Camera3D
var wide: float


func take(actor: CharacterBody3D) -> void:
	player = actor
	camera = actor.get_node("Camera3D")
	wide = camera.fov


## Stands on `from` and looks at `target`. `fov` below 0 opens the eyes to normal again.
func look(from: Vector3, target: Vector3, seconds: float, fov: float = -1.0) -> void:
	var way: Vector3 = target - from - Vector3.UP * camera.position.y
	var yaw: float = atan2(-way.x, -way.z)
	var turn: float = player.rotation.y + angle_difference(player.global_rotation.y, yaw)
	var pitch: float = atan2(way.y, Vector2(way.x, way.z).length())
	var move: Tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	move.tween_property(player, "global_position", from, seconds)
	move.tween_property(player, "rotation:y", turn, seconds)
	move.tween_property(camera, "rotation:x", pitch, seconds)
	move.tween_property(camera, "fov", fov if fov > 0.0 else wide, seconds)
	await move.finished


## A pose in front of the eyes, tilted with the head by `pitch_share`.
func before(offset: Vector3, tilt: float = 0.0, pitch_share: float = 0.0) -> Transform3D:
	var level: Basis = Basis(Vector3.UP, player.global_rotation.y)
	var pitch: float = camera.rotation.x * pitch_share + tilt
	return Transform3D(
		level * Basis(Vector3.RIGHT, pitch), camera.global_position + camera.global_basis * offset
	)


func bring(part: Node3D, goal: Transform3D, seconds: float) -> void:
	var from: Transform3D = part.global_transform
	var move: Tween = create_tween().set_trans(Tween.TRANS_SINE)
	move.tween_method(
		func(amount: float) -> void: part.global_transform = from.interpolate_with(goal, amount),
		0.0,
		1.0,
		seconds
	)
	await move.finished


func pause(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout


## Someone else looks up into these eyes. The face of the model points along +X.
func meet(head: Node3D, farthest: float, seconds: float) -> void:
	var way: Vector3 = head.get_parent_node_3d().to_local(camera.global_position) - head.position
	# Not all the way round, a neck only turns so far.
	var turn: float = clampf(atan2(-way.z, way.x), -farthest, farthest)
	var move: Tween = create_tween().set_trans(Tween.TRANS_SINE)
	move.tween_property(head, "basis", Basis(Vector3.UP, turn), seconds)
	await move.finished
