extends Node3D

## Child of the dorm. 19:47, the last ordinary evening: two friends, the wallet with the
## hair of the mother, the bed. The player only turns the head.

const OpeningConfig = preload("res://scripts/opening/opening_config.gd")
const Eyes = preload("res://scripts/ending/eyes.gd")
const RoomSigns = preload("res://scripts/story/room_signs.gd")
const WALLET_NEAR: Vector3 = Vector3(0.05, 0.05, -0.46)
## Beside bed one, and the bare bed on the other side.
const STAND: Vector3 = Vector3(0.3, 0.01, -0.35)

@export var config: OpeningConfig
@export var player: CharacterBody3D
@export var signs: RoomSigns
@export var bare_bed: Node3D

@onready var eyes: Eyes = $Eyes
@onready var room: Node3D = $Room
@onready var wallet: Node3D = $Wallet
@onready var _hands: Node3D = $WalletHands


func _ready() -> void:
	hide()
	room.process_mode = Node.PROCESS_MODE_DISABLED
	wallet.hide()
	_hands.hide()


func begin() -> void:
	show()
	room.process_mode = Node.PROCESS_MODE_INHERIT
	wallet.global_position = room.get_node("WalletSpot").global_position
	signs.run_from.call_deferred(config.clock_starts_at)
	eyes.take(player)
	_play.call_deferred()


func _play() -> void:
	var stand: Vector3 = to_global(STAND)
	var friend: Vector3 = room.get_node("MateDesk/Head").global_position
	player.global_position = stand
	player.call("set_held", true)
	await eyes.look(stand, friend, 0.05)
	# A moment to look around in the room.
	player.set("rooted", true)
	player.call("set_held", false)
	await eyes.pause(config.room_seconds)
	player.call("set_held", true)
	var other: Vector3 = room.get_node("MateBed").global_position + Vector3.UP
	for target: Vector3 in [other, bare_bed.global_position]:
		await eyes.look(stand, target, config.glance_seconds)
		await eyes.pause(config.hold_seconds)
	await eyes.look(stand, signs.clock.global_position, config.glance_seconds, config.clock_fov)
	await eyes.pause(config.hold_seconds)
	await _put_down_wallet(stand)
	await _lie_down()


func _put_down_wallet(stand: Vector3) -> void:
	var place: Vector3 = wallet.global_position
	await eyes.look(stand, place, config.glance_seconds, config.near_fov)
	var low: Transform3D = eyes.before(Vector3(0, -0.6, -0.3))
	_hands.global_transform = low
	_hands.show()
	$Cloth.play()
	await eyes.bring(_hands, eyes.before(WALLET_NEAR, 0.0, 0.6), config.lift_seconds)
	$Warm.play()
	await eyes.pause(config.hair_seconds)
	var down: Transform3D = Transform3D(eyes.before(Vector3.ZERO).basis, place + Vector3.UP * 0.12)
	await eyes.bring(_hands, down, config.lift_seconds)
	wallet.show()
	$Cloth.play()
	await eyes.bring(_hands, low, config.lift_seconds * 0.6)
	_hands.hide()


func _lie_down() -> void:
	var lying: Marker3D = room.get_node("LieSpot")
	var low: Vector3 = lying.global_position - Vector3.UP * eyes.camera.position.y
	var ahead: Vector3 = lying.global_position - lying.global_basis.z * 2.0
	await eyes.look(low, ahead, config.lie_down_seconds)
	player.call("set_held", false)
	await eyes.pause(config.lie_seconds)
	var close: Tween = create_tween().set_trans(Tween.TRANS_SINE)
	close.tween_property($Lids/Shade, "color:a", 1.0, config.eyes_close_seconds)
	await close.finished
	GameState.fall_asleep()
	SceneFade.change_to(get_tree(), owner.scene_file_path, Color.BLACK, 0.0)
