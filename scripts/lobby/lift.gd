extends Node3D

enum State { CLOSED, OPENING, OPEN, CLOSING, TRAVELLING }

const SETTINGS: Resource = preload("res://data/lift.tres")

const LANDING: PackedScene = preload("res://scenes/lobby/lift_landing.tscn")
const DEAD: Color = Color(0.13, 0.12, 0.12)
const KEY: PackedScene = preload("res://scenes/lobby/lift_key.tscn")

var _state: State = State.CLOSED
var _casts: bool = true
var _casters: Array[MeshInstance3D] = []
var _floor: int = 1
var _target: int = 1
var _landings: Array[StaticBody3D] = []
var _stops: PackedStringArray = SETTINGS.get_meta("stops")
var _selected: StaticBody3D
var _elapsed: float = 0.0
## The keys that still work, from the lowest to the highest floor.
var _lowest: int = 0
var _highest: int = _stops.size() - 1

@onready var cabin: AnimatableBody3D = $Cabin


func _ready() -> void:
	for part: MeshInstance3D in cabin.find_children("*", "MeshInstance3D", true, false):
		if part.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
			_casters.append(part)
	var height: float = SETTINGS.get_meta("storey")
	for index: int in _stops.size():
		var landing: StaticBody3D = LANDING.instantiate()
		landing.position.y = (index - 1) * height
		landing.name = "Stop%d" % index
		add_child(landing)
		_landings.append(landing)
		landing.connect("interacted", _on_part_used.bind(landing))
		var button: StaticBody3D = KEY.instantiate()
		button.name = "Floor%d" % index
		var x: float = 0 if index == 0 else (-.069 if index % 2 else .069)
		button.position = Vector3(x, .81 + .14 * ceilf(index * .5), -2.087)
		button.get_node("Cap/Digit").text = _stops[index]
		button.connect("interacted", _press.bind(index, button))
		cabin.add_child(button)
	_show_floor(_floor)


func _on_part_used(actor: CharacterBody3D, body: PhysicsBody3D) -> void:
	request(body, actor)


func request(body: PhysicsBody3D, actor: CharacterBody3D) -> void:
	if _state != State.CLOSED and _state != State.OPEN:
		return
	var index: int = _landings.find(body)
	if index >= 0:
		_select(index, actor)


func _press(actor: CharacterBody3D, index: int, button: StaticBody3D) -> void:
	if _state != State.OPEN or not _clear_threshold(actor):
		return
	var feet: Vector3 = cabin.to_local(actor.global_position)
	if feet.z >= 0 or feet.z < -2.1 or absf(feet.x) > .95 or absf(feet.y) > .5:
		return
	if _selected:
		return
	_selected = button
	var cap: Node3D = button.get_node("Cap")
	if _works(index):
		cap.get_node("Digit").modulate = Color(1, .68, .22)
		cap.get_node("Glow").light_energy = .14
		cap.get_node("Glow").show()
	var push: Tween = create_tween()
	push.tween_property(cap, "position:z", -.015, .1)
	push.tween_property(cap, "position:z", 0.0, .17)
	if index == _floor or not _works(index):
		push.tween_callback(_release_key)
	else:
		_select(index, actor)


func _works(index: int) -> bool:
	return index >= _lowest and index <= _highest


## The keys of all other floors go dark and do nothing.
func set_limits(lowest: int, highest: int) -> void:
	_lowest = lowest
	_highest = highest
	for index: int in _stops.size():
		var digit: Label3D = cabin.get_node("Floor%d/Cap/Digit" % index)
		digit.modulate = Color.WHITE if _works(index) else DEAD


func _release_key() -> void:
	if _selected:
		var index: int = int(String(_selected.name).trim_prefix("Floor"))
		_selected.get_node("Cap/Digit").modulate = Color.WHITE if _works(index) else DEAD
		_selected.get_node("Cap/Glow").light_energy = 0
		_selected.get_node("Cap/Glow").hide()
		_selected = null


## The cabin stands at `index` with its doors wide open.
func waits_at(index: int) -> bool:
	return _floor == index and _state == State.OPEN


func _select(index: int, actor: CharacterBody3D) -> void:
	if index == _floor:
		if _state == State.CLOSED:
			_state = State.OPENING
		return
	if _state == State.OPEN and not _clear_threshold(actor):
		return
	_target = index
	_set_barriers(true)
	_state = State.CLOSING if _state == State.OPEN else State.TRAVELLING


func _clear_threshold(actor: CharacterBody3D) -> bool:
	var feet: Vector3 = cabin.to_local(actor.global_position)
	return absf(feet.y) > 1.0 or absf(feet.z) > float(SETTINGS.get_meta("threshold_clearance"))


func _physics_process(delta: float) -> void:
	if _state == State.OPEN or _state == State.CLOSED:
		return
	_elapsed += delta
	var moving: bool = _state == State.TRAVELLING
	if moving == _casts:
		_cast_shadows(not moving)
	var duration: float = SETTINGS.get_meta("travel_seconds" if moving else "slide_seconds")
	if moving:
		duration *= abs(_target - _floor)
	var fraction: float = smoothstep(0.0, duration, _elapsed)
	if moving:
		_show_floor(roundi(lerpf(_floor, _target, fraction)))
		cabin.position.y = lerpf(
			_landings[_floor].position.y, _landings[_target].position.y, fraction
		)
	else:
		_slide(fraction if _state == State.OPENING else 1.0 - fraction)
	if _elapsed < duration:
		return
	_elapsed = 0.0
	match _state:
		State.CLOSING:
			_state = State.TRAVELLING
		State.TRAVELLING:
			_release_key()
			_floor = _target
			_show_floor(_floor)
			_state = State.OPENING
		State.OPENING:
			_set_barriers(false)
			_state = State.OPEN


## Behind closed doors nobody sees its shadow, but every lamp it passes would draw it.
func _cast_shadows(on: bool) -> void:
	_casts = on
	for part: MeshInstance3D in _casters:
		part.cast_shadow = (
			GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			if on
			else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		)


func _set_barriers(closed: bool) -> void:
	for body: PhysicsBody3D in [cabin, _landings[_floor]]:
		var barrier: CollisionShape3D = body.get_node("BarrierCollision")
		barrier.disabled = not closed


func _slide(progress: float) -> void:
	var offset: float = lerpf(0.3155, 0.956, progress)
	for body: PhysicsBody3D in [cabin, _landings[_floor]]:
		body.get_node("Left").position.x = -offset
		body.get_node("Right").position.x = offset


func _show_floor(index: int) -> void:
	cabin.get_node("Display").text = _stops[index]
	for landing: StaticBody3D in _landings:
		landing.get_node("Display").text = _stops[index]
