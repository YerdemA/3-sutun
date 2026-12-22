extends Node3D

## Child of the dorm. 07:40, the real room: the friends, the empty pouch, the hair on bed
## four, the heart on the hand and one crack in a pillar.

signal over

enum State { ASLEEP, WAKING, FREE, BUSY, LAST }

const EndingConfig = preload("res://scripts/ending/ending_config.gd")
const Eyes = preload("res://scripts/ending/eyes.gd")
const RoomSigns = preload("res://scripts/story/room_signs.gd")
const LINES: DialogueResource = preload("res://dialogue/ending.dialogue")
## See FINISHES in `dorm_room.gd`.
const LAMP_FINISH: int = 5
const LAMP_OFF: Color = Color(0.62, 0.63, 0.62)
const LOW: Vector3 = Vector3(0.0, -0.75, -0.25)
const WALLET_NEAR: Vector3 = Vector3(0.05, 0.05, -0.46)
const HAIR_NEAR: Vector3 = Vector3(0.02, -0.03, -0.36)
const PALM_NEAR: Vector3 = Vector3(0.02, -0.07, -0.42)
const PALM_TILT: float = 0.95

@export var config: EndingConfig = preload("res://data/ending_config.tres")
@export var interior: Environment
@export var sky: Environment
@export var sun_color: Color = Color(1.0, 0.86, 0.68)
@export var sun_energy: float = 2.2
@export var facade_energy: float = 7.0
@export var player: CharacterBody3D
@export var signs: RoomSigns
@export var window: Node3D
@export var facade: PackedScene
@export var facade_offset: Vector3 = Vector3(1.45, -4.8, -11.9)
@export var crack: PackedScene
@export var voices: Dictionary[StringName, AudioStream] = {}

var state: State = State.ASLEEP
var wallet_seen: bool = false
var hair_taken: bool = false

var _looked: float = 0.0
var _outside: Node3D
var _head_home: Basis

@onready var eyes: Eyes = $Eyes
@onready var room: Node3D = $Room
@onready var wallet: Node3D = $Room/Wallet
@onready var _wallet_hands: Node3D = $WalletHands
@onready var _right: Node3D = $WalletHands/Right
@onready var _pinch: Node3D = $HairHand
@onready var _strand: Node3D = $HairHand/Strand
@onready var _palm: Node3D = $Palm


func _ready() -> void:
	hide()
	room.process_mode = Node.PROCESS_MODE_DISABLED
	for hands: Node3D in [_wallet_hands, _pinch, _palm]:
		hands.hide()
	# This hand only holds the hair, the pouch stays where it is.
	_pinch.get_node("Left").hide()
	set_process(false)


func begin(residence: Node3D) -> void:
	show()
	room.process_mode = Node.PROCESS_MODE_INHERIT
	var sun: DirectionalLight3D = residence.get_node("Grounds/EveningSun")
	sun.light_color = sun_color
	sun.light_energy = sun_energy
	for lamp: Node in residence.get_node("Interior").get_children():
		if lamp is OmniLight3D:
			lamp.light_energy *= config.lamp_share
	_switch_off(residence.get_node("Interior"))
	_build_outside()
	signs.run_from.call_deferred(config.clock_starts_at)
	_lay_hair()
	_add_reach(wallet, Vector3(0.24, 0.16, 0.24), open_wallet)
	($Birds.stream as AudioStreamOggVorbis).loop = true
	$Birds.play()
	$CaptionTimer.timeout.connect($Subtitles.caption.hide)
	eyes.take(player)
	wake.call_deferred()


## The glass of the ceiling lamps, dark now.
func _switch_off(own_room: Node3D) -> void:
	for part: MeshInstance3D in own_room.find_children("*", "MeshInstance3D", true, false):
		for surface: int in part.mesh.get_surface_count():
			var paint: ShaderMaterial = part.get_active_material(surface) as ShaderMaterial
			if paint and paint.get_shader_parameter("finish") == LAMP_FINISH:
				var dark: ShaderMaterial = paint.duplicate()
				dark.set_shader_parameter("finish", 0)
				dark.set_shader_parameter("tint", LAMP_OFF)
				part.set_surface_override_material(surface, dark)


## What the window shows: the entrance with its three pillars, one of them cracked.
func _build_outside() -> void:
	_outside = facade.instantiate()
	_outside.position = facade_offset
	window.add_child(_outside)
	for lamp: Node in _outside.find_children("Wash*", "SpotLight3D", true, false):
		# The morning sun lights the front of the building.
		lamp.light_color = sun_color
		lamp.light_energy = facade_energy
	_outside.get_node("Building/Pillar2").get_parent().add_child(crack.instantiate())


func _lay_hair() -> void:
	var spot: Marker3D = room.get_node("HairSpot")
	_strand.reparent(spot)
	_strand.position = Vector3(0, 0.006, 0.06)
	_strand.rotation = Vector3(PI / 2, 0.5, 0)
	_add_reach(spot, Vector3(0.5, 0.12, 0.5), take_hair)


func _add_reach(parent: Node3D, size: Vector3, action: Callable) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "Reach"
	body.set_script(InteractiveBody)
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	parent.add_child(body)
	body.connect("interacted", func(_actor: CharacterBody3D) -> void: action.call())


func wake() -> void:
	state = State.WAKING
	player.call("set_held", true)
	var lying: Marker3D = room.get_node("WakeSpot")
	var low: Vector3 = lying.global_position - Vector3.UP * eyes.camera.position.y
	player.global_position = low
	player.global_rotation.y = lying.global_rotation.y
	eyes.camera.rotation.x = lying.global_rotation.x
	await eyes.pause(config.lie_seconds)
	# Up on the edge of the bed, then on the feet.
	var friend: Node3D = room.get_node("MateDesk/Head")
	var stand: Vector3 = to_global(config.stand_spot)
	var edge: Vector3 = low.lerp(stand, 0.45)
	edge.y = lerpf(low.y, stand.y, 0.55)
	await eyes.look(edge, friend.global_position + Vector3.UP * 0.1, config.sit_seconds)
	await eyes.look(stand, friend.global_position, config.stand_seconds)
	await _turn_head(friend)
	await _say(&"roommate_what")
	await _say(&"roommate_slept")
	_turn_back(friend)
	_set_free()


## He looks up from his book. The face of the model points along +X.
func _turn_head(head: Node3D) -> void:
	_head_home = head.basis
	var way: Vector3 = head.get_parent_node_3d().to_local(eyes.camera.global_position)
	way -= head.position
	# Not all the way round, a neck only turns so far.
	var turn: float = clampf(atan2(-way.z, way.x), -config.neck_turn, config.neck_turn)
	var move: Tween = create_tween().set_trans(Tween.TRANS_SINE)
	move.tween_property(head, "basis", Basis(Vector3.UP, turn), config.neck_seconds)
	await move.finished


func _turn_back(head: Node3D) -> void:
	var move: Tween = create_tween().set_trans(Tween.TRANS_SINE)
	move.tween_property(head, "basis", _head_home, config.neck_seconds)


func _say(id: StringName) -> void:
	await eyes.pause(config.line_pause)
	$Voice.stream = voices.get(id)
	$Voice.global_position = room.get_node("MateDesk/Head").global_position
	$Voice.play()
	var line: DialogueLine = await LINES.get_next_dialogue_line(String(id))
	$Subtitles.caption.text = line.text
	$Subtitles.caption.show()
	$CaptionTimer.start(config.line_seconds)
	await eyes.pause(config.line_seconds)


func _set_free() -> void:
	state = State.FREE
	player.call("set_held", false)
	set_process(wallet_seen and hair_taken)


## The wallet lies where it was put last night. The pouch in it is empty.
func open_wallet() -> void:
	if state != State.FREE:
		return
	state = State.BUSY
	player.call("set_held", true)
	await eyes.look(player.global_position, wallet.global_position, 0.8, config.near_fov)
	$Cloth.play()
	wallet.hide()
	var home: Transform3D = Transform3D(
		eyes.before(Vector3.ZERO).basis, wallet.global_position + Vector3.UP * 0.12
	)
	_wallet_hands.global_transform = home
	_wallet_hands.show()
	await eyes.bring(_wallet_hands, eyes.before(WALLET_NEAR, 0.0, 0.6), config.lift_seconds)
	await eyes.pause(config.look_seconds * 0.5)
	var turned: float = deg_to_rad(config.turn_degrees)
	var tip: Tween = create_tween().set_trans(Tween.TRANS_SINE)
	tip.tween_property(_right, "position", Vector3(-0.03, 0.03, 0.0), config.turn_seconds * 0.5)
	tip.tween_property(_right, "rotation:z", turned, config.turn_seconds)
	# Nothing falls out.
	tip.tween_interval(config.look_seconds)
	tip.tween_property(_right, "rotation:z", 0.0, config.turn_seconds * 0.7)
	tip.tween_property(_right, "position", Vector3.ZERO, config.turn_seconds * 0.4)
	await tip.finished
	await eyes.bring(_wallet_hands, home, config.lift_seconds * 0.8)
	_wallet_hands.hide()
	wallet.show()
	$Cloth.play()
	await eyes.look(player.global_position, _ahead(), 0.8)
	wallet_seen = true
	_set_free()


## She gives it to him a second time. The hand that takes it wears the heart.
func take_hair() -> void:
	if state != State.FREE or hair_taken:
		return
	state = State.BUSY
	player.call("set_held", true)
	var at: Vector3 = _strand.global_position
	await eyes.look(player.global_position, at, 1.0, config.near_fov)
	_pinch.global_transform = eyes.before(LOW, 0.0, 1.0)
	_pinch.show()
	var touch: Transform3D = eyes.before(Vector3.ZERO, 0.0, 1.0)
	touch.origin = at + Vector3.UP * 0.01
	await eyes.bring(_pinch, touch, config.reach_seconds)
	_strand.reparent(_pinch)
	var hang: Tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	hang.tween_property(_strand, "position", Vector3.ZERO, 0.6)
	hang.tween_property(_strand, "rotation", Vector3.ZERO, 0.6)
	await eyes.bring(_pinch, eyes.before(HAIR_NEAR), config.lift_seconds)
	await eyes.pause(config.hair_seconds)
	await eyes.bring(_pinch, eyes.before(LOW), config.lift_seconds)
	_pinch.hide()
	await _show_heart()
	await eyes.look(player.global_position, _ahead(), 0.8)
	hair_taken = true
	_set_free()


func _show_heart() -> void:
	_palm.global_transform = eyes.before(LOW)
	_palm.show()
	await eyes.bring(_palm, eyes.before(PALM_NEAR, PALM_TILT, 1.0), config.lift_seconds)
	$Warm.play()
	await eyes.pause(config.heart_seconds)
	await eyes.bring(_palm, eyes.before(LOW), config.lift_seconds)
	_palm.hide()


## A point at eye height in front of the player.
func _ahead() -> Vector3:
	var forward: Vector3 = -player.global_basis.z
	return player.global_position + Vector3.UP * eyes.camera.position.y + forward * 2.0


## With both proofs seen, a look out of the window ends the game.
func _process(delta: float) -> void:
	if state != State.FREE:
		return
	var local: Vector3 = window.to_local(eyes.camera.global_position)
	var ahead: float = (-eyes.camera.global_basis.z).dot(-window.global_basis.z)
	var there: bool = local.z > 0.0 and local.z < config.window_distance and ahead > 0.8
	_looked = _looked + delta if there else 0.0
	if _looked >= config.window_hold:
		_show_crack()


func _show_crack() -> void:
	state = State.LAST
	set_process(false)
	player.call("set_held", true)
	var pillar: Node3D = _outside.get_node("Building/Pillar2")
	var target: Vector3 = pillar.to_global(Vector3(0, 2.6, 2.4))
	var spot: Vector3 = to_global(config.window_spot)
	await eyes.look(spot, target, config.glide_seconds)
	await eyes.look(spot, target, config.crack_seconds, config.crack_fov)
	await eyes.pause(config.crack_seconds * 0.4)
	var line: DialogueLine = await LINES.get_next_dialogue_line("the_end")
	$End/Word.text = line.text
	var dark: Tween = create_tween()
	dark.tween_property($End/Shade, "color:a", 1.0, config.dark_seconds)
	dark.parallel().tween_property($Birds, "volume_db", -50.0, config.dark_seconds * 1.6)
	dark.tween_property($End/Word, "modulate:a", 1.0, 1.5)
	dark.tween_interval(config.end_seconds)
	dark.tween_property($End/Word, "modulate:a", 0.0, 1.5)
	await dark.finished
	over.emit()
