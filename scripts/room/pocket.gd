extends Node3D

## Everything the player finds stays here. Tab takes the next thing into the left hand,
## G empties the hand. Nothing leaves the hand by itself.

signal taken(id: StringName)

const Belonging = preload("res://scripts/room/belonging.gd")
const PocketConfig = preload("res://scripts/room/pocket_config.gd")
const Arm = preload("res://scripts/room/arm.gd")
const TEXT: Resource = preload("res://data/stress_text.tres")
## Small and close to the eyes, so that no wall cuts through it.
const SIZE: float = 0.42
const HELD: Vector3 = Vector3(-0.036, -0.079, -0.125)
const LOW: Vector3 = Vector3(-0.1, -0.4, -0.1)
const PAPERS: Array[String] = ["page", "note", "plan"]
## Large enough to be read in the coarse picture.
const PHONE_LETTER: float = 0.00042
const WALKING: float = 0.4

@export var config: PocketConfig = preload("res://data/pocket_config.tres")
@export var player: CharacterBody3D
@export var camera: Camera3D

## The thing in the hand, empty for none.
var shown: StringName

var _thing: Node3D
var _lift: Vector3
var _raised: float = 0.0
var _sunk: float = 0.0
var _looked: float = 0.0
var _day: float = 0.0
var _turn: Quaternion
var _motion: Tween
## New finds that still have to be looked at.
var _waiting: Array[StringName] = []


func _ready() -> void:
	top_level = true
	hide()
	set_process(false)
	_see_only_from_inside($Hand)
	GameState.item_kept.connect(_on_item_kept)
	GameState.item_given.connect(_on_item_given)


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo or is_away():
		return
	if key.physical_keycode == KEY_TAB:
		take_next()
	elif key.physical_keycode == KEY_G:
		put_away()


func _process(delta: float) -> void:
	_looked += delta
	if not _waiting.is_empty() and _looked >= config.look_seconds and not is_away():
		take(_waiting.pop_front())
	var ground: Vector2 = Vector2(player.velocity.x, player.velocity.z)
	var low: float = 0.0
	if is_away():
		low = 1.0
	elif player.is_physics_processing() and ground.length() > WALKING:
		low = config.walk_low
	_sunk = move_toward(_sunk, low, delta / config.walk_seconds)
	_place(delta)
	if shown == &"phone":
		_run_phone(delta)


## Scenes that move the head and the table under the pencil need both hands.
func is_away() -> bool:
	return (
		not player.is_physics_processing()
		or player.is_leaning()
		or GameState.chapter == GameState.Chapter.ENDING
	)


func take_next() -> void:
	var things: Array[StringName] = GameState.belongings
	_waiting.clear()
	if not things.is_empty():
		take(things[(things.find(shown) + 1) % things.size()])


func take(id: StringName) -> void:
	if id == shown:
		return
	_restart()
	if shown:
		_motion.tween_property(self, "_raised", 0.0, config.lift_seconds * 0.5)
	shown = id
	_looked = 0.0
	_motion.tween_callback(_hold.bind(id))
	_motion.tween_property(self, "_raised", 1.0, config.lift_seconds)
	taken.emit(id)


## The hand is empty again. The thing stays in the pocket.
func put_away() -> void:
	_waiting.clear()
	if not shown:
		return
	shown = &""
	_restart()
	_motion.tween_property(self, "_raised", 0.0, config.lift_seconds)
	_motion.tween_callback(_let_go)


func _on_item_kept(id: StringName, is_seen: bool) -> void:
	if not is_seen:
		return
	if _waiting.is_empty() and (not shown or _looked >= config.look_seconds):
		take(id)
	else:
		_waiting.append(id)


func _on_item_given(id: StringName) -> void:
	_waiting.erase(id)
	if shown == id:
		put_away()


func _restart() -> void:
	if _motion:
		_motion.kill()
	_motion = create_tween().set_trans(Tween.TRANS_SINE)


func _hold(id: StringName) -> void:
	_let_go()
	_thing = Belonging.build(id)
	_lift = Belonging.lift(id)
	add_child(_thing)
	_see_only_from_inside(_thing)
	# Some things bring the hand that holds them.
	$Hand.visible = _thing.find_child("Hand", true, false) == null
	if PAPERS.any(String(id).begins_with):
		$Paper.play()
	else:
		$Cloth.play()
	_turn = camera.global_basis.get_rotation_quaternion()
	show()
	set_process(true)
	_place(0.0)


func _let_go() -> void:
	if _thing:
		_thing.free()
		_thing = null
	hide()
	set_process(false)


func _place(delta: float) -> void:
	var view: Transform3D = camera.global_transform
	_turn = _turn.slerp(view.basis.get_rotation_quaternion(), 1.0 - exp(-config.follow * delta))
	var up: float = _raised * (1.0 - smoothstep(0.0, 1.0, _sunk))
	visible = up > 0.02
	var spot: Vector3 = view.origin + _turn * LOW.lerp(HELD + _lift, up)
	var tilt: Basis = Basis(_turn) * Basis.from_euler(Vector3(-0.9 * (1.0 - up) - 0.12, 0, 0.05))
	global_transform = Transform3D(tilt.scaled_local(Vector3.ONE * SIZE), spot)


## Its date does not stand still in the night of the exam.
func _run_phone(delta: float) -> void:
	# The last thing is still on its way down.
	if _thing == null or not _thing.has_node("Glow"):
		return
	(_thing.get_node("Glow") as Light3D).light_energy = config.phone_energy * _raised
	if GameState.chapter == GameState.Chapter.STRESS:
		_day += delta / config.phone_seconds
	var words: Label3D = _thing.get_node("Screen/Words")
	words.pixel_size = PHONE_LETTER
	words.text = TEXT.get_meta("phone") % (1 + int(_day * 7.0) % 30)


func _see_only_from_inside(part: Node) -> void:
	for piece: Node in part.find_children("*", "GeometryInstance3D", true, false):
		(piece as VisualInstance3D).layers = Arm.LAYER
