extends Node3D

## Child of the dorm. 03:33: the room is dark and empty, both friends are called and
## cannot be reached. Then the phone and the wallet are taken and the night is free.

const OpeningConfig = preload("res://scripts/opening/opening_config.gd")
const Eyes = preload("res://scripts/ending/eyes.gd")
const Eyelids = preload("res://scripts/opening/eyelids.gd")
const RoomSigns = preload("res://scripts/story/room_signs.gd")
const Arm = preload("res://scripts/room/arm.gd")
const TEXT: Resource = preload("res://data/opening_text.tres")
const LINES: DialogueResource = preload("res://dialogue/opening.dialogue")
const STAND: Vector3 = Vector3(0.3, 0.01, -0.35)
## The beds and desks of the friends, empty now.
const EMPTY: Array[Vector3] = [Vector3(-1.6, 0.8, -3.4), Vector3(1.3, 1.1, -2.1)]
## The lecture note on the desk is what the player sees first.
const NOTE: Vector3 = Vector3(1.6, 0.8, -1.05)
const PHONE_NEAR: Vector3 = Vector3(0.01, -0.015, -0.21)
const PHONE_LOW: Vector3 = Vector3(0.05, -0.35, -0.16)

@export var config: OpeningConfig
@export var player: CharacterBody3D
@export var signs: RoomSigns

@onready var eyes: Eyes = $Eyes
@onready var _phone: Node3D = $Phone
@onready var _lids: Eyelids = $Lids


func _ready() -> void:
	hide()
	for part: MeshInstance3D in _phone.find_children("*", "MeshInstance3D", true, false):
		part.layers = Arm.LAYER
	$Phone/Screen/Words.text = TEXT.get_meta("calling")


func begin() -> void:
	GameState.came_from = &""
	show()
	_phone.hide()
	_lids.closed = 1.0
	eyes.take(player)
	_play.call_deferred()


func _play() -> void:
	player.call("set_held", true)
	var lying: Marker3D = $WakeSpot
	var low: Vector3 = lying.global_position - Vector3.UP * eyes.camera.position.y
	player.global_position = low
	player.global_rotation.y = lying.global_rotation.y
	eyes.camera.rotation.x = lying.global_rotation.x
	await eyes.pause(config.dark_seconds)
	await _lids.move_to(0.55, config.eyes_open_seconds * 0.4)
	await _lids.move_to(0.85, config.eyes_open_seconds * 0.2)
	await _lids.move_to(0.0, config.eyes_open_seconds * 0.4)
	# Up on the edge of the bed.
	var stand: Vector3 = to_global(STAND)
	var edge: Vector3 = low.lerp(stand, 0.45)
	edge.y = lerpf(low.y, stand.y, 0.55)
	await eyes.look(edge, to_global(EMPTY[0]), config.rise_seconds)
	await eyes.pause(config.hold_seconds)
	await _call(edge, EMPTY[0])
	await eyes.look(edge, to_global(EMPTY[1]), config.glance_seconds)
	await eyes.pause(config.hold_seconds * 0.5)
	await _call(edge, EMPTY[1])
	await eyes.look(edge, signs.clock.global_position, config.glance_seconds, config.clock_fov)
	await eyes.pause(config.hold_seconds)
	await eyes.look(stand, $Wallet.global_position, config.rise_seconds)
	player.get_node("Camera3D/Arm").call("use", $Wallet, "press")
	await eyes.pause(0.2)
	$Cloth.play()
	$Wallet.hide()
	await eyes.pause(0.5)
	await eyes.look(stand, to_global(NOTE), config.glance_seconds)
	player.call("set_held", false)
	GameState.keep(&"phone", false)
	GameState.keep(&"wallet")
	GameState.checkpoint_reached.emit()


## The same announcement for each of them.
func _call(from: Vector3, empty: Vector3) -> void:
	$OnTable.hide()
	_phone.global_transform = eyes.before(PHONE_LOW)
	_phone.show()
	$Phone/Glow.light_energy = config.phone_energy
	await eyes.look(from, to_global(empty) + Vector3.UP * 0.35, 0.3)
	await eyes.bring(_phone, eyes.before(PHONE_NEAR, 0.0, 1.0), config.lift_seconds)
	$Ring.play()
	await eyes.pause(config.ring_seconds)
	$Ring.stop()
	$Call.play()
	var line: DialogueLine = await LINES.get_next_dialogue_line("call_unreachable")
	$Subtitles.say(line, config.call_seconds)
	await eyes.pause(config.call_seconds)
	await eyes.bring(_phone, eyes.before(PHONE_LOW), config.lift_seconds * 0.7)
	_phone.hide()
