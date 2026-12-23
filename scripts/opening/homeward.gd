extends Node

## The way home on the last ordinary evening: down the garden, through the reader, up in the
## lift and into the own room. The character walks and uses everything by himself.

const OpeningConfig = preload("res://scripts/opening/opening_config.gd")
const Eyes = preload("res://scripts/ending/eyes.gd")
const Stroll = preload("res://scripts/opening/stroll.gd")
const HingedDoor = preload("res://scripts/room/hinged_door.gd")
const Block = preload("res://scripts/lobby/block.gd")
const FLOOR: int = 2

@export var config: OpeningConfig
@export var eyes: Eyes
@export var reader: Node3D
@export var block: Block
@export var door: HingedDoor

var _player: CharacterBody3D

@onready var stroll: Stroll = $Stroll


func go(player: CharacterBody3D) -> void:
	_player = player
	stroll.begin(player, config.walk_speed)
	await stroll.along(_points(config.way_to_reader, get_parent()))
	await _use(reader.touch, 0.0)
	reader.interact(player)
	await eyes.pause(config.use_seconds)
	await stroll.along(_points(config.way_to_lift, get_parent()))
	await _ride()
	await _enter_room()
	stroll.end()


func _ride() -> void:
	var lift: Node3D = block.get_node("EastNear")
	var line: float = block.to_local(lift.global_position).z
	await stroll.along(_points(config.way_in_hall, block))
	await stroll.to(block.to_global(Vector3(config.lift_front, 0, line)))
	var call_key: Node3D = lift.get_node("Stop1")
	await _use(call_key, 0.0)
	call_key.interact(_player)
	stroll.watch(lift.cabin.global_position + Vector3.UP * 1.5)
	await _until(lift.waits_at.bind(1))
	await stroll.to(lift.cabin.to_global(Vector3(0, 0, -1.0)))
	var key: Node3D = lift.cabin.get_node("Floor%d" % FLOOR)
	await _use(key, 0.0)
	key.interact(_player)
	await eyes.pause(config.use_seconds)
	stroll.watch(lift.cabin.to_global(Vector3(0, 1.55, 2.5)))
	while not lift.waits_at(FLOOR):
		stroll.watch(lift.cabin.to_global(Vector3(0, 1.55, 2.5)))
		await get_tree().physics_frame
	await stroll.to(block.to_global(Vector3(config.lift_front, 0, line)), false)


func _enter_room() -> void:
	var leaf: Transform3D = door.closed_transform()
	var middle: Vector3 = leaf * Vector3(door.width / 2.0, 0, 0)
	var room: Node3D = door.get_parent()
	var into: Vector3 = -room.global_basis.z
	await stroll.to(block.to_global(config.way_upstairs), false)
	await stroll.to(middle - into * 1.7)
	await _use(door, 0.35)
	door.toggle()
	await eyes.pause(config.use_seconds)
	await stroll.along([middle + into * 0.6, room.to_global(config.welcome_spot)] as Array[Vector3])


## Looks at the thing and lets the hand reach for it.
func _use(target: Node3D, along: float) -> void:
	var at: Vector3 = target.global_position
	if target is HingedDoor:
		at = target.closed_transform() * Vector3(target.width * 0.85, 1.05, 0)
	stroll.hold(true)
	await eyes.look(_player.global_position, at, config.aim_seconds)
	_player.get_node("Camera3D/Arm").use(target, "press")
	stroll.hold(false)
	await eyes.pause(along)


func _until(condition: Callable) -> void:
	while not condition.call():
		await get_tree().physics_frame


static func _points(spots: Array[Vector3], from: Node3D) -> Array[Vector3]:
	var points: Array[Vector3] = []
	for spot: Vector3 in spots:
		points.append(from.to_global(spot))
	return points
