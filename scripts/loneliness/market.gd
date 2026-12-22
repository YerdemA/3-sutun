extends StaticBody3D

## The corridor behind the laundry. It is a ring: the call for a lost child always comes
## from the next bend, and whoever follows it ends up where they started.

## Something Defne whispers. The story plays it from her direction.
signal whispered(line_id: StringName)
signal announced(line_id: StringName)
## The announcement was cut off.
signal hushed

const LoneConfig = preload("res://scripts/loneliness/loneliness_config.gd")
const SURFACE: Shader = preload("res://shaders/ps1_surface.gdshader")
const TEXT: Resource = preload("res://data/lobby_text.tres")
const DEAD_TINT: Color = Color(0.3, 0.31, 0.3)
const LAMP_TINT: Color = Color(0.86, 0.9, 0.74)

@export var config: LoneConfig
@export var bends: Array[Marker3D]
@export var lamps: Array[OmniLight3D]
@export var crowd: AudioStreamPlayer3D
@export var speaker: AudioStreamPlayer3D

## Only then there are sounds. The ring itself stays.
var haunted: bool = false
## The bend the voice comes from.
var target: int = 1
var laps: int = 0

var _last: int = 0
var _direction: int = 1
var _walked: int = 0
var _inside: bool = false
var _quiet: float = 0.0
var _call_in: float = 0.0
var _whisper_in: float = 0.0
var _glow: ShaderMaterial = _surface(LAMP_TINT, 13)
var _dead: ShaderMaterial = _surface(DEAD_TINT, 0)


func _ready() -> void:
	for label: Label3D in find_children("*", "Label3D", false, false):
		var is_desk: bool = label.name.begins_with("Desk")
		label.text = TEXT.get_meta("information" if is_desk else "girls_dorm")
	(crowd.stream as AudioStreamOggVorbis).loop = true
	crowd.volume_db = config.market_volume_db
	for lamp: OmniLight3D in lamps:
		lamp.hide()


## After the night has put out its lamps. Only the bend ahead is lit here.
func begin() -> void:
	_move_voice()


func is_inside() -> bool:
	return _inside


## Called every frame with the position of the player's eyes. `muted` while something
## else is speaking.
func follow(eyes: Vector3, delta: float, muted: bool = false) -> void:
	var from: Vector3 = to_local(eyes)
	_inside = GameState.traces.is_area_open(&"girls_corridor") and _is_in_ring(from)
	if _inside:
		_track(from)
	if not haunted or not _inside or muted:
		_hush()
		return
	if _whisper_in > 0.0:
		_whisper_in -= delta
		if _whisper_in <= 0.0:
			whispered.emit(&"whisper_market")
	if _quiet > 0.0:
		_quiet -= delta
		return
	if not crowd.playing:
		crowd.play(randf() * crowd.stream.get_length())
	crowd.position = crowd.position.move_toward(bends[target].position, delta * config.voice_speed)
	if speaker.playing:
		return
	_call_in -= delta
	if _call_in <= 0.0:
		_call_in = config.call_gap
		speaker.position = bends[target].position
		speaker.play()
		announced.emit(&"market_announcement")


func _is_in_ring(from: Vector3) -> bool:
	var low: Vector3 = bends[3].position
	var high: Vector3 = bends[1].position
	return (
		absf(from.y - 1.6) < 1.6
		and from.x > low.x - 1.1
		and from.x < high.x + 1.1
		and from.z > low.z - 1.1
		and from.z < high.z + 1.1
	)


func _track(from: Vector3) -> void:
	for index: int in bends.size():
		var away: Vector3 = bends[index].position - from
		away.y = 0.0
		if index != _last and away.length() < config.bend_reach:
			_reach(index)
			return


func _reach(index: int) -> void:
	if index != target:
		# The player turned around, so the voice is ahead on this side as well.
		_direction = -_direction
		_walked = 0
	_last = index
	target = posmod(index + _direction, bends.size())
	_walked += 1
	if _walked == bends.size():
		_walked = 0
		laps += 1
		if laps == 1 and haunted:
			_fall_silent()
	_move_voice()


## Back at the start for the first time: the market is gone, only Defne is left.
func _fall_silent() -> void:
	_hush()
	_quiet = config.market_quiet
	_whisper_in = config.market_quiet * 0.3
	_call_in = config.call_gap


func _hush() -> void:
	crowd.stop()
	if speaker.playing:
		speaker.stop()
		hushed.emit()


func _move_voice() -> void:
	for index: int in lamps.size():
		var lit: bool = index == target
		lamps[index].visible = lit
		var fixture: MeshInstance3D = (
			bends[index].get_node("Fixture").find_children("*", "MeshInstance3D", true, false)[0]
		)
		fixture.set_surface_override_material(0, _glow if lit else _dead)


func _surface(tint: Color, finish: int) -> ShaderMaterial:
	var surface: ShaderMaterial = ShaderMaterial.new()
	surface.shader = SURFACE
	surface.set_shader_parameter("tint", tint)
	surface.set_shader_parameter("finish", finish)
	return surface
