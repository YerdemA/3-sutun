extends Node3D

## The rescue of Defne: the scarf, her color, the heart on the hand and the warm light.
## The player only watches, through the eyes of the character.

signal spoken(line_id: StringName)

enum State { WAITING, PLAYING, OVER }

const LoneConfig = preload("res://scripts/loneliness/loneliness_config.gd")
const FIGURE: Shader = preload("res://shaders/figure.gdshader")
## Where the scarf is held before it is lifted, seen from the eyes.
const LOW: Vector3 = Vector3(0, -0.85, -0.3)
const PALM_LOW: Vector3 = Vector3(0.16, -0.95, -0.2)
## The hand held up to look at the heart.
const PALM_NEAR: Vector3 = Vector3(0.02, -0.3, -0.42)
const PALM_TILT: float = 0.75

@export var config: LoneConfig
@export var figure: Node3D
@export var stand: Marker3D
@export var hands: Node3D
@export var palm: Node3D
@export var warm: OmniLight3D
@export var cloth: AudioStreamPlayer3D
@export var pencil_sound: AudioStreamPlayer3D
@export var light_sound: AudioStreamPlayer

var state: State = State.WAITING

var _player: CharacterBody3D
var _camera: Camera3D
var _hands_from: Transform3D
var _palm_from: Transform3D
var _pencil_home: Vector3
var _wide: float

@onready var _body: MeshInstance3D = figure.get_node("Defne")
@onready var _scarf: MeshInstance3D = figure.get_node("Scarf")
@onready var _pencil: MeshInstance3D = figure.get_node("Pencil")
@onready var _heart: MeshInstance3D = palm.get_node("Heart")
@onready var _face: Marker3D = $Face
@onready var _neck: Marker3D = $Neck
@onready var _hand_spot: Marker3D = $HandSpot


func _ready() -> void:
	_pencil_home = _pencil.position
	hands.hide()
	palm.hide()
	_scarf.hide()
	_pencil.hide()
	warm.light_energy = 0.0


## Gives her and the hands their own surfaces.
func prepare() -> void:
	for root: Node in [figure, hands, palm]:
		for part: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			for surface: int in part.mesh.get_surface_count():
				var original: BaseMaterial3D = part.mesh.surface_get_material(surface)
				var paint: ShaderMaterial = ShaderMaterial.new()
				paint.shader = FIGURE
				paint.set_shader_parameter("tint", original.albedo_color)
				part.set_surface_override_material(surface, paint)
	_paint(config.faded_presence, "presence", _body)
	_paint(0.0, "vivid", _body)
	_paint(0.0, "presence", _scarf)
	_paint(0.0, "presence", _pencil)
	_paint(0.0, "drawn", _heart)


func play(player: CharacterBody3D) -> void:
	state = State.PLAYING
	_player = player
	_camera = player.get_node("Camera3D")
	_wide = _camera.fov
	player.call("set_held", true)
	await _approach()
	await _wrap()
	await _return_color()
	await _draw_heart()
	await _say_goodbye()
	GameState.finish_chapter(GameState.Chapter.LONELINESS)
	state = State.OVER
	player.call("set_held", false)


func _approach() -> void:
	var step: Tween = _tween()
	step.tween_property(_player, "global_position", stand.global_position, config.approach_seconds)
	_look_at(
		step, stand.global_position, _face.global_position, config.approach_seconds, config.face_fov
	)
	await step.finished


## Both hands bring the scarf up and lay it around her neck.
func _wrap() -> void:
	var level: Basis = _player.global_basis
	_hands_from = Transform3D(level, _camera.global_position + level * LOW)
	hands.global_transform = _hands_from
	hands.show()
	_scarf.show()
	cloth.play()
	var lift: Tween = _tween()
	lift.tween_method(_move_hands, 0.0, 1.0, config.wrap_seconds * 0.6)
	await lift.finished
	var lay: Tween = _tween()
	lay.tween_method(_paint.bind("presence", _scarf), 0.0, 1.0, config.wrap_seconds * 0.4)
	lay.tween_method(_fade_held_scarf, 1.0, 0.0, config.wrap_seconds * 0.4)
	await lay.finished
	var lower: Tween = _tween()
	lower.tween_method(_move_hands, 1.0, 0.0, config.wrap_seconds * 0.5)
	await lower.finished
	hands.hide()


func _return_color() -> void:
	var back: Tween = _tween()
	var from: float = config.faded_presence
	back.tween_method(_paint.bind("presence", _body), from, 1.0, config.color_seconds)
	back.tween_method(_paint.bind("vivid", _body), 0.0, 1.0, config.color_seconds)
	await back.finished


## She takes the pencil, the player holds out a hand and looks down at it.
func _draw_heart() -> void:
	_pencil.show()
	var level: Basis = _player.global_basis
	_palm_from = Transform3D(level, _camera.global_position + level * PALM_LOW)
	palm.global_transform = _palm_from
	palm.show()
	var seconds: float = config.reach_seconds
	var reach: Tween = _tween()
	reach.tween_property(_body, "blend_shapes/Open", 1.0, seconds)
	reach.tween_method(_paint.bind("presence", _pencil), 0.0, 1.0, seconds * 0.4).set_delay(
		seconds * 0.6
	)
	reach.tween_method(_move_palm, 0.0, 1.0, seconds * 0.9).set_delay(seconds * 0.15)
	_look_at(reach, stand.global_position, _hand_spot.global_position, seconds, config.heart_fov)
	await reach.finished
	pencil_sound.play()
	var line: Tween = create_tween()
	line.tween_method(_draw, 0.0, 1.0, config.draw_seconds)
	await line.finished
	pencil_sound.stop()
	await _show_heart()
	seconds = config.face_seconds
	var look: Tween = _tween()
	_look_at(look, stand.global_position, _face.global_position, seconds, config.face_fov)
	look.tween_property(
		_pencil, "position", _pencil_home + Vector3(-0.02, 0.03, -0.02), seconds * 0.7
	)
	look.tween_property(_body, "blend_shapes/Smile", 1.0, seconds * 0.9).set_delay(seconds * 0.6)
	await look.finished
	spoken.emit(&"rescue_heart")
	await get_tree().create_timer(config.line_seconds, false).timeout


## The character lifts the hand and looks at what she drew.
func _show_heart() -> void:
	_palm_from = palm.global_transform
	var level: Basis = _player.global_basis
	var near: Vector3 = stand.global_position + Vector3.UP * _camera.position.y + level * PALM_NEAR
	var goal: Transform3D = Transform3D(level.rotated(level.x, PALM_TILT), near)
	var lift: Tween = _tween()
	lift.tween_method(
		func(amount: float) -> void:
			palm.global_transform = _palm_from.interpolate_with(goal, amount),
		0.0,
		1.0,
		config.lift_seconds
	)
	_look_at(lift, stand.global_position, near, config.lift_seconds, config.heart_fov)
	await lift.finished
	await get_tree().create_timer(config.heart_seconds, false).timeout
	_palm_from = Transform3D(level, near - level.y * 0.7)


## She leaves in a warm light. The red of her scarf is the last thing to go.
func _say_goodbye() -> void:
	var seconds: float = config.farewell_seconds
	light_sound.play()
	var leave: Tween = _tween()
	leave.tween_property(palm, "global_transform", _palm_from, seconds * 0.4)
	leave.tween_method(_paint.bind("presence", _pencil), 1.0, 0.0, 0.8)
	leave.tween_property(warm, "light_energy", config.warm_energy, seconds * 0.6)
	for part: MeshInstance3D in [_body, _scarf]:
		leave.tween_method(_paint.bind("warmth", part), 0.0, 1.0, seconds * 0.7)
	leave.tween_method(_paint.bind("presence", _body), 1.0, 0.0, seconds * 0.6).set_delay(
		seconds * 0.4
	)
	await leave.finished
	palm.hide()
	figure.get_parent().process_mode = Node.PROCESS_MODE_DISABLED
	var last: Tween = _tween()
	last.tween_method(_paint.bind("presence", _scarf), 1.0, 0.0, config.scarf_seconds)
	last.tween_property(warm, "light_energy", 0.0, config.scarf_seconds * 1.3)
	last.tween_property(_camera, "fov", _wide, config.scarf_seconds * 1.3)
	await last.finished
	figure.hide()


func _move_hands(amount: float) -> void:
	var goal: Transform3D = Transform3D(_player.global_basis, _neck.global_position)
	hands.global_transform = _hands_from.interpolate_with(goal, amount)


func _move_palm(amount: float) -> void:
	var goal: Transform3D = Transform3D(_player.global_basis, _hand_spot.global_position)
	palm.global_transform = _palm_from.interpolate_with(goal, amount)


## The tip of the pencil follows the end of the line.
func _draw(amount: float) -> void:
	_paint(amount, "drawn", _heart)
	var turn: float = TAU * (0.02 + 1.02 * amount)
	var along: Vector3 = Vector3(
		16.0 * pow(sin(turn), 3.0) * 0.00118,
		0.0,
		-(13.0 * cos(turn) - 5.0 * cos(2.0 * turn) - 2.0 * cos(3.0 * turn)) * 0.00142
	)
	var world: Vector3 = palm.global_basis * along
	_pencil.position = _pencil_home + figure.global_basis.inverse() * world


func _fade_held_scarf(amount: float) -> void:
	for part: MeshInstance3D in hands.find_children("*", "MeshInstance3D", true, false):
		for surface: int in part.mesh.get_surface_count():
			if part.mesh.surface_get_material(surface).resource_name == "scarf":
				_apply(part, surface, "presence", amount)


func _look_at(tween: Tween, from: Vector3, target: Vector3, seconds: float, fov: float) -> void:
	var eyes: Vector3 = from + Vector3.UP * _camera.position.y
	var way: Vector3 = target - eyes
	var yaw: float = atan2(-way.x, -way.z)
	var turn: float = _player.rotation.y + angle_difference(_player.global_rotation.y, yaw)
	var pitch: float = atan2(way.y, Vector2(way.x, way.z).length())
	tween.tween_property(_player, "rotation:y", turn, seconds)
	tween.tween_property(_camera, "rotation:x", pitch, seconds)
	tween.tween_property(_camera, "fov", fov, seconds)


func _tween() -> Tween:
	return create_tween().set_parallel().set_trans(Tween.TRANS_SINE)


func _paint(value: float, parameter: String, part: MeshInstance3D) -> void:
	for surface: int in part.mesh.get_surface_count():
		_apply(part, surface, parameter, value)


func _apply(part: MeshInstance3D, surface: int, parameter: String, value: float) -> void:
	var paint: ShaderMaterial = part.get_surface_override_material(surface)
	paint.set_shader_parameter(parameter, value)
