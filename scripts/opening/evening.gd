extends Node3D

## Child of the dorm. 19:47, the last ordinary evening: two friends, the wallet with the
## hair of the mother, the bed. The player walks in, says hello and lies down when ready.

signal asleep

enum State { WAITING, FREE, BUSY, GONE }

const OpeningConfig = preload("res://scripts/opening/opening_config.gd")
const Eyes = preload("res://scripts/ending/eyes.gd")
const Eyelids = preload("res://scripts/opening/eyelids.gd")
const RoomSigns = preload("res://scripts/story/room_signs.gd")
const LINES: DialogueResource = preload("res://dialogue/opening.dialogue")
const WALLET_NEAR: Vector3 = Vector3(0.05, 0.05, -0.46)
## Beside bed one, and the bare bed on the other side.
const STAND: Vector3 = Vector3(0.3, 0.01, -0.35)
## The player is in the room, and not only in the little hall in front of it.
const INSIDE: AABB = AABB(Vector3(-2.6, -0.5, -6.0), Vector3(5.2, 2.0, 7.6))
const BED: Vector3 = Vector3(1.1, 0.75, 2.1)
const TABLE: Vector3 = Vector3(0.6, 0.5, 0.6)

@export var config: OpeningConfig
@export var player: CharacterBody3D
@export var signs: RoomSigns
@export var bare_bed: Node3D

var state: State = State.GONE
var bed: InteractiveBody
var table: InteractiveBody

@onready var eyes: Eyes = $Eyes
@onready var lids: Eyelids = $Lids
@onready var room: Node3D = $Room
@onready var wallet: Node3D = $Wallet
@onready var _hands: Node3D = $WalletHands


func _ready() -> void:
	hide()
	room.process_mode = Node.PROCESS_MODE_DISABLED
	wallet.hide()
	_hands.hide()
	set_process(false)


## The room as it is when the player comes home.
func prepare() -> void:
	show()
	room.process_mode = Node.PROCESS_MODE_INHERIT
	wallet.global_position = room.get_node("WalletSpot").global_position
	signs.run_from.call_deferred(config.clock_starts_at)
	eyes.take(player)
	var lying: Vector3 = room.get_node("LieSpot").position
	bed = _touch("BedTouch", Vector3(lying.x, 0.4, lying.z - 0.35), BED, _on_bed_used)
	table = _touch("TableTouch", wallet.position + Vector3.DOWN * 0.2, TABLE, _on_table_used)
	state = State.WAITING
	set_process(true)


## Starts in the room, without the way home.
func begin() -> void:
	prepare()
	player.global_position = to_global(STAND)


func end() -> void:
	state = State.GONE
	hide()
	room.process_mode = Node.PROCESS_MODE_DISABLED
	lids.closed = 0.0
	bed.queue_free()
	table.queue_free()


func _process(_delta: float) -> void:
	if INSIDE.has_point(to_local(player.global_position)):
		set_process(false)
		_greet()


## Only reacts once the player is home.
func _touch(title: String, at: Vector3, size: Vector3, use: Callable) -> InteractiveBody:
	var body: StaticBody3D = StaticBody3D.new()
	body.set_script(InteractiveBody)
	var touch: InteractiveBody = body as Node as InteractiveBody
	touch.name = title
	touch.position = at
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.disabled = true
	touch.add_child(shape)
	add_child(touch)
	touch.interacted.connect(use.unbind(1))
	return touch


func _set_usable(touch: InteractiveBody, usable: bool) -> void:
	(touch.get_child(0) as CollisionShape3D).set_deferred("disabled", not usable)


## The feet stay free while they talk.
func _greet() -> void:
	var head: Node3D = room.get_node("MateDesk/Head")
	await _say("evening_hello", null)
	eyes.meet(head, config.friend_turn, config.friend_seconds)
	await _say("evening_welcome", head)
	await _say("evening_other", room.get_node("MateBed"))
	await _say("evening_tired", null)
	state = State.FREE
	_set_usable(bed, true)
	_set_usable(table, true)


func _say(id: String, who: Node3D) -> void:
	var line: DialogueLine = await LINES.get_next_dialogue_line(id)
	$Subtitles.say(line, config.line_seconds, 1.0, who)
	var voice: String = "res://assets/audio/vo/%s.ogg" % id
	if ResourceLoader.exists(voice):
		$Voice.stream = load(voice)
		$Voice.global_position = who.global_position if who else eyes.camera.global_position
		$Voice.play()
	await eyes.pause(config.line_seconds + config.line_pause)


func _on_table_used() -> void:
	if state != State.FREE:
		return
	state = State.BUSY
	_set_usable(table, false)
	player.call("set_held", true)
	await _put_down_wallet(player.global_position)
	await eyes.look(player.global_position, wallet.global_position, config.lift_seconds * 0.6)
	player.call("set_held", false)
	state = State.FREE


func _on_bed_used() -> void:
	if state != State.FREE:
		return
	state = State.BUSY
	_set_usable(bed, false)
	_set_usable(table, false)
	player.call("set_held", true)
	if not wallet.visible:
		await _put_down_wallet(to_global(STAND))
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
	# The bare bed is the last thing that is seen clearly.
	await eyes.pause(config.lie_seconds)
	await lids.give_in(config.lids)
	await eyes.pause(config.dark_seconds)
	GameState.fall_asleep()
	asleep.emit()
