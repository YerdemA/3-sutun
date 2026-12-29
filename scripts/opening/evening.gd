extends Node3D

## Child of the dorm. 19:47, the last ordinary evening: two friends, the wallet with the
## hair of the mother, the bed. All of it goes by itself, the player only looks round.

signal asleep

enum State { WAITING, HOME, GONE }

const OpeningConfig = preload("res://scripts/opening/opening_config.gd")
const Eyes = preload("res://scripts/ending/eyes.gd")
const Stroll = preload("res://scripts/opening/stroll.gd")
const Eyelids = preload("res://scripts/opening/eyelids.gd")
const RoomSigns = preload("res://scripts/story/room_signs.gd")
const LINES: DialogueResource = preload("res://dialogue/opening.dialogue")
const WALLET_NEAR: Vector3 = Vector3(0.05, 0.05, -0.46)
## Where a story without the way home begins.
const STAND: Vector3 = Vector3(0.3, 0.01, 0.4)
## Between the beds, right in front of the nightstand, and bent down to it.
const BESIDE_TABLE: Vector3 = Vector3(0.0, 0.01, -0.88)
const BENT: Vector3 = Vector3(-0.98, -0.3, -0.88)
## The player is in the room, and not only in the little hall in front of it.
const INSIDE: AABB = AABB(Vector3(-2.6, -0.5, -6.0), Vector3(5.2, 2.0, 7.6))

@export var config: OpeningConfig
@export var player: CharacterBody3D
@export var signs: RoomSigns
@export var bare_bed: Node3D

var state: State = State.GONE

@onready var eyes: Eyes = $Eyes
@onready var lids: Eyelids = $Lids
@onready var stroll: Stroll = $Stroll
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
	state = State.WAITING
	set_process(true)


## Starts in the room, without the way home.
func begin() -> void:
	prepare()
	player.global_position = to_global(STAND)
	player.set_held(true, true)


func end() -> void:
	state = State.GONE
	hide()
	room.process_mode = Node.PROCESS_MODE_DISABLED
	lids.closed = 0.0


func _process(_delta: float) -> void:
	if INSIDE.has_point(to_local(player.global_position)):
		set_process(false)
		_greet()


## They talk while the player comes in, then the day is over.
func _greet() -> void:
	state = State.HOME
	var head: Node3D = room.get_node("MateDesk/Head")
	await _say("evening_hello", null)
	eyes.meet(head, config.friend_turn, config.friend_seconds)
	await _say("evening_welcome", head)
	await _say("evening_other", room.get_node("MateBed"))
	await _say("evening_tired", null)
	stroll.begin(player, config.room_speed)
	await stroll.to(to_global(BESIDE_TABLE))
	stroll.end()
	await _put_down_wallet()
	await _lie_down()


func _say(id: String, who: Node3D) -> void:
	var line: DialogueLine = await LINES.get_next_dialogue_line(id)
	var seconds: float = Subtitles.duration(line, config.line_seconds)
	$Subtitles.say(line, seconds)
	var voice: String = "res://assets/audio/vo/%s.ogg" % id
	# The character himself is whispered by the subtitles.
	if who and ResourceLoader.exists(voice):
		$Voice.stream = load(voice)
		$Voice.global_position = who.global_position
		$Voice.play()
	await eyes.pause(seconds + config.line_pause)


## Leans over the nightstand, so the hands never let go of anything out of reach.
func _put_down_wallet() -> void:
	var place: Vector3 = wallet.global_position
	# The hands belong to this view. For these few seconds the head stays with them.
	player.set_held(true)
	await eyes.look(to_global(BENT), place, config.glance_seconds, config.near_fov)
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
	player.set_held(true, true)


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
