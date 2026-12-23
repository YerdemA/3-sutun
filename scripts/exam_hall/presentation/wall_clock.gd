extends Node3D

@export var lens: ShaderMaterial
@export var sweep_seconds: float = .18
## Won time turns the hands back slowly enough to notice.
@export var rewind_seconds: float = .7
var _shown: float = 0
var _target: float = 0
var _speed: float = 0
var _snap_next: bool = true


func _ready() -> void:
	for part: MeshInstance3D in $Glass.find_children("*", "MeshInstance3D", true, false):
		part.material_override = lens
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	reset_face()


func reset_face() -> void:
	_snap_next = true
	set_process(false)


# Interpolate only as far as the last sample. This clock never owns exam time.
func show_time(remaining: float, rate: float) -> void:
	_target = maxf(remaining, 0)
	if _snap_next:
		_snap_next = false
		_draw_hands(_target)
		return
	var sweep: float = rewind_seconds if _target > _shown else sweep_seconds
	_speed = maxf(absf(rate), absf(_shown - _target) / sweep)
	set_process(true)


func _process(delta: float) -> void:
	_draw_hands(move_toward(_shown, _target, delta * _speed))
	# is_equal_approx() is too generous for a time of day in seconds.
	if absf(_shown - _target) < 0.001:
		set_process(false)


func _draw_hands(seconds: float) -> void:
	_shown = seconds
	$Second.rotation.z = TAU * seconds / 60.0
	$Minute.rotation.z = TAU * seconds / 3600.0
	$Hour.rotation.z = TAU * seconds / 43200.0
