extends Node

## Each lamp of the exam hall lights a pool of its own. Two are dead, and some are broken:
## they burn for a while, stutter, stay dark and
## come back by themselves. While the paper is left alone they calm down.

signal changed

enum State { BURNING, FAILING, DARK, WAKING }

## Numbers of the lamps under `lights`. Each has a fixture of the same number.
@export var broken: PackedInt32Array = [3, 4, 8]
@export var dead: PackedInt32Array = [2, 7]
@export var lights: Node3D
@export var hall: Node3D
@export var burn_seconds: Vector2 = Vector2(3.0, 9.0)
@export var dark_seconds: Vector2 = Vector2(1.5, 6.0)
@export var stutter_seconds: Vector2 = Vector2(0.5, 1.3)
## The shortest blink. Slow enough to be easy on the eyes.
@export var blink_seconds: Vector2 = Vector2(0.09, 0.24)
@export var dead_tint: Color = Color(0.16, 0.16, 0.15)
@export var glow: float = 1.1
## The pool of light under a lamp.
@export var reach: float = 5.6
@export var falloff: float = 1.25

var is_calm: bool = false

var _states: Dictionary[OmniLight3D, State] = {}
var _left: Dictionary[OmniLight3D, float] = {}
var _blink: Dictionary[OmniLight3D, float] = {}
var _levels: Dictionary[OmniLight3D, float] = {}
var _tubes: Dictionary[OmniLight3D, StandardMaterial3D] = {}

@onready var _click: AudioStreamPlayer3D = $Click


func _ready() -> void:
	for number: int in range(1, lights.get_child_count() + 1):
		var light: OmniLight3D = lights.get_node("Light%d" % number)
		light.omni_range = reach
		light.omni_attenuation = falloff
		_tubes[light] = _own_tube(hall.get_node("Fixture%d" % number))
		_levels[light] = 0.0 if number in dead else 1.0
		if number in broken:
			_enter(light, State.BURNING)


## Between 0 and 1, always 1 for a lamp that works.
func level(light: OmniLight3D) -> float:
	return _levels[light]


## The tube is as bright as its light.
func shine(light: OmniLight3D, energy: float, full: float) -> void:
	light.light_energy = energy * level(light)
	var share: float = clampf(light.light_energy / full, 0.0, 1.0)
	_tubes[light].albedo_color = dead_tint
	_tubes[light].emission = light.light_color
	_tubes[light].emission_energy_multiplier = glow * sqrt(share)


func _process(delta: float) -> void:
	for light: OmniLight3D in _states:
		_left[light] -= delta
		var state: State = _states[light]
		if _left[light] <= 0.0:
			_next(light, state)
		elif state in [State.FAILING, State.WAKING]:
			_blink[light] -= delta
			if _blink[light] <= 0.0:
				_blink[light] = _between(blink_seconds)
				_set_level(light, randf_range(0.5, 1.0) if level(light) < 0.3 else 0.08)


func _next(light: OmniLight3D, state: State) -> void:
	match state:
		State.BURNING:
			_enter(light, State.BURNING if is_calm else State.FAILING)
		State.FAILING:
			_enter(light, State.WAKING if is_calm else State.DARK)
		State.DARK:
			_enter(light, State.WAKING)
		State.WAKING:
			_enter(light, State.BURNING)


func _enter(light: OmniLight3D, state: State) -> void:
	_states[light] = state
	_blink[light] = 0.0
	match state:
		State.BURNING:
			_left[light] = _between(burn_seconds)
			_set_level(light, 1.0)
		State.DARK:
			_left[light] = _between(dark_seconds)
			_set_level(light, 0.0)
			_click.global_position = light.global_position
			_click.play()
		_:
			_left[light] = _between(stutter_seconds)


func _set_level(light: OmniLight3D, value: float) -> void:
	if is_equal_approx(level(light), value):
		return
	_levels[light] = value
	changed.emit()


## The part of the fixture that shines gets a material for itself.
func _own_tube(fixture: Node3D) -> StandardMaterial3D:
	var look: StandardMaterial3D = StandardMaterial3D.new()
	look.emission_enabled = true
	for part: MeshInstance3D in fixture.find_children("*", "MeshInstance3D", true, false):
		if part.get_active_material(0).resource_name == "lamp":
			part.material_override = look
	return look


static func _between(limits: Vector2) -> float:
	return randf_range(limits.x, limits.y)
