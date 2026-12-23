extends Node3D

## Turns the residence into the empty building the player wakes up in: most lamps are
## dead, the last ones hum, and the light changes only where nobody is looking.

## The building is empty from now on.
signal started

const Sight = preload("res://scripts/atmosphere/sight.gd")
const NightConfig = preload("res://scripts/atmosphere/night_config.gd")
const SURFACE: Shader = preload("res://shaders/ps1_surface.gdshader")
const Nightfall = preload("res://scripts/atmosphere/nightfall.gd")
const DEAD_TINT: Color = Color(0.3, 0.31, 0.3)

@export var config: NightConfig
## False while the building still has its ordinary evening.
var begun: bool = false
## Corridor lamps, one list for each floor.
var corridors: Array[Array] = []

## Lamps that went out during the roll call and come back after it.
var _taken: Array[OmniLight3D] = []
## Lamps that have to stay on, by the thing they stand over.
var _kept: Dictionary[StringName, OmniLight3D] = {}
var _fixtures: Dictionary[OmniLight3D, MeshInstance3D] = {}
var _dead: ShaderMaterial = _surface(DEAD_TINT, 0)
var _glow: ShaderMaterial
var _change_in: float
var _far_in: float
var _flicker_in: float
var _flicker_left: float = 0.0
var _flickering: OmniLight3D
var _unsteady: ShaderMaterial

@onready var _unseen: Node3D = $Unseen
@onready var _tone: AudioStreamPlayer = $Tone
@onready var _far: AudioStreamPlayer3D = $Far
@onready var _click: AudioStreamPlayer3D = $Click
@onready var _buzz: AudioStreamPlayer3D = $Buzz


func _ready() -> void:
	set_process(false)


func begin(residence: Node3D) -> void:
	_glow = _surface(config.lamp_color, 13)
	_unsteady = _surface(config.lamp_color, 13)
	var sun: DirectionalLight3D = residence.get_node("Grounds/EveningSun")
	sun.light_color = config.moon_color
	sun.light_energy = config.moon_energy
	var fall: Nightfall = Nightfall.new(config, _dead)
	fall.darken_room(residence.get_node("Interior"), true)
	fall.moonbeam(residence.get_node("Interior"))
	var block: Node3D = residence.get_node("Block")
	for index: int in block.levels.size():
		fall.darken_level(block.levels[index], index)
	corridors = fall.corridors
	_fixtures = fall.fixtures
	for lamp: OmniLight3D in _fixtures:
		_set_lit(lamp, lamp in fall.lit_lamps)
	_unseen.begin(residence)
	_tone.volume_db = config.tone_volume_db
	_far.volume_db = config.far_volume_db
	_click.volume_db = config.click_volume_db
	_buzz.volume_db = config.buzz_volume_db
	(_tone.stream as AudioStreamOggVorbis).loop = true
	(_buzz.stream as AudioStreamOggVorbis).loop = true
	_tone.play()
	_buzz.play()
	_change_in = _between(config.change_seconds)
	_far_in = _between(config.far_seconds)
	_flicker_in = _between(config.flicker_seconds)
	begun = true
	set_process(true)
	started.emit()


func keep_shut(door: Node3D) -> void:
	_unseen.keep_shut(door)


func is_lit(lamp: OmniLight3D) -> bool:
	return lamp.visible


## Puts out one lamp behind the camera and wakes another. Returns false when every
## candidate could be seen.
func move_light(camera: Camera3D) -> bool:
	if not _taken.is_empty():
		return false
	var lit: Array[OmniLight3D] = []
	var dead: Array[OmniLight3D] = []
	for lamp: OmniLight3D in _near_lamps(camera.global_position):
		if Sight.is_behind(camera, lamp.global_position, config.change_distance):
			if lamp not in _kept.values():
				(lit if is_lit(lamp) else dead).append(lamp)
	if lit.is_empty() or dead.is_empty():
		return false
	var old: OmniLight3D = lit.pick_random()
	_set_lit(old, false)
	_set_lit(dead.pick_random(), true)
	_click.global_position = old.global_position
	_click.play()
	return true


## Keeps the corridor lamp next to `spot` on, and puts out another one of that floor.
## Does nothing when no lamp is near.
func hold_light(key: StringName, spot: Vector3) -> void:
	var nearest: OmniLight3D = null
	var closest: float = config.keep_distance
	var spare: Array[OmniLight3D] = []
	for lamp: OmniLight3D in _near_lamps(spot - Vector3.UP):
		var away: Vector3 = lamp.global_position - spot
		away.y = 0.0
		if away.length() < closest:
			closest = away.length()
			nearest = lamp
		if is_lit(lamp) and lamp not in _kept.values():
			spare.append(lamp)
	if nearest == null:
		return
	_kept[key] = nearest
	if is_lit(nearest):
		return
	_set_lit(nearest, true)
	if not spare.is_empty():
		_set_lit(spare.pick_random(), false)


## Puts a lamp that is held out, or on again.
func set_held_light(key: StringName, lit: bool) -> void:
	if not _kept.has(key) or is_lit(_kept[key]) == lit:
		return
	_set_lit(_kept[key], lit)
	_click.global_position = _kept[key].global_position
	_click.play()


## The lamp stays as it is, but may go out later.
func release_light(key: StringName) -> void:
	_kept.erase(key)


## Wakes lamps behind the player until `count` of this floor are lit. False when it has
## to wait for the player to turn around.
func prepare_lights(camera: Camera3D, count: int) -> bool:
	var lamps: Array[OmniLight3D] = _near_lamps(camera.global_position)
	var missing: int = count - lamps.filter(is_lit).size()
	for lamp: OmniLight3D in lamps:
		if missing <= 0:
			break
		if is_lit(lamp):
			continue
		if Sight.is_behind(camera, lamp.global_position, config.change_distance):
			_set_lit(lamp, true)
			missing -= 1
	return missing <= 0


## Puts out the lit lamp closest to `from`, in plain view. Used by the roll call.
func take_light(from: Vector3) -> void:
	var lamp: OmniLight3D = _nearest_lit(from)
	if lamp == null:
		return
	_set_lit(lamp, false)
	_taken.append(lamp)
	_click.global_position = lamp.global_position
	_click.play()


func give_lights_back() -> void:
	for lamp: OmniLight3D in _taken:
		_set_lit(lamp, true)
	_taken.clear()


## The ceiling spot of a corridor lamp on this floor, or Vector3.INF outside a corridor.
func corridor_spot(from: Vector3, nearest: float) -> Vector3:
	var best: Vector3 = Vector3.INF
	var in_corridor: bool = false
	for lamp: OmniLight3D in _near_lamps(from):
		var away: Vector3 = lamp.global_position - from
		away.y = 0.0
		in_corridor = in_corridor or (absf(away.x) < 2.6 and absf(away.z) < 1.4)
		if (
			away.length() >= nearest
			and (best == Vector3.INF or away.length() < from.distance_to(best))
		):
			best = lamp.global_position
	return best if in_corridor else Vector3.INF


func _process(delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		camera = (get_parent().get_node("%Player") as Node3D).get_node("Camera3D")
	_change_in -= delta
	if _change_in <= 0.0:
		_change_in = _between(config.change_seconds) if move_light(camera) else 1.0
	_unseen.advance(delta, camera)
	_far_in -= delta
	if _far_in <= 0.0:
		_far_in = _between(config.far_seconds)
		_play_far(camera)
	var nearest: OmniLight3D = _nearest_lit(camera.global_position)
	_buzz.stream_paused = nearest == null
	if nearest:
		_buzz.global_position = nearest.global_position
	_flicker(nearest, delta)


func _flicker(nearest: OmniLight3D, delta: float) -> void:
	_flicker_in -= delta
	if _flicker_in <= 0.0:
		_flicker_in = _between(config.flicker_seconds)
		_steady()
		if nearest:
			_flickering = nearest
			_flicker_left = randf_range(0.15, 0.6)
			_paint(nearest, _unsteady)
	if _flickering == null:
		return
	_flicker_left -= delta
	if _flicker_left <= 0.0:
		_steady()
		return
	var level: float = 0.35 + 0.65 * absf(sin(_flicker_left * 41.0) * cos(_flicker_left * 17.0))
	_flickering.light_energy = config.lamp_energy * level
	_unsteady.set_shader_parameter("tint", config.lamp_color * level)
	_buzz.volume_db = config.buzz_volume_db - (1.0 - level) * 8.0


func _steady() -> void:
	if _flickering == null:
		return
	_flickering.light_energy = config.lamp_energy
	_paint(_flickering, _glow if is_lit(_flickering) else _dead)
	_flickering = null
	_buzz.volume_db = config.buzz_volume_db


func _play_far(camera: Camera3D) -> void:
	if config.far_sounds.is_empty() or _far.playing or Subtitles.is_talk(get_tree()):
		return
	# From behind or from the side, and never close.
	var turn: float = randf_range(PI * 0.4, PI * 1.6)
	var away: Vector3 = (-camera.global_basis.z).rotated(Vector3.UP, turn)
	away.y = 0.0
	_far.global_position = (
		camera.global_position + away.normalized() * _between(config.far_distance)
	)
	_far.stream = config.far_sounds.pick_random()
	_far.pitch_scale = randf_range(0.88, 1.05)
	_far.play()


func _set_lit(lamp: OmniLight3D, lit: bool) -> void:
	if lamp == _flickering:
		_steady()
	lamp.visible = lit
	_paint(lamp, _glow if lit else _dead)


func _paint(lamp: OmniLight3D, material: ShaderMaterial) -> void:
	var mesh: MeshInstance3D = _fixtures[lamp]
	if mesh:
		mesh.set_surface_override_material(0, material)


func _near_lamps(from: Vector3) -> Array[OmniLight3D]:
	var near: Array[OmniLight3D] = []
	for corridor: Array in corridors:
		for lamp: OmniLight3D in corridor:
			var height: float = lamp.global_position.y - from.y
			if height > -0.5 and height < 2.6:
				near.append(lamp)
	return near


func _nearest_lit(from: Vector3) -> OmniLight3D:
	var best: OmniLight3D = null
	for lamp: OmniLight3D in _near_lamps(from):
		if not is_lit(lamp):
			continue
		if (
			best == null
			or (
				from.distance_squared_to(lamp.global_position)
				< from.distance_squared_to(best.global_position)
			)
		):
			best = lamp
	return best


static func _surface(tint: Color, finish: int) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SURFACE
	material.set_shader_parameter("tint", tint)
	material.set_shader_parameter("finish", finish)
	return material


static func _between(limits: Vector2) -> float:
	return randf_range(limits.x, limits.y)
