extends Node3D

@export var dim_per_round: float = .12
@export var minimum_light: float = .28
@export var fade_seconds: float = .65

var _fade: Tween


func show_time(remaining: float, rate: float) -> void:
	$WallClock.show_time(remaining, rate)


func show_round(index: int) -> void:
	$WallClock.reset_face()
	_fade_lights(maxf(minimum_light, 1.0 - dim_per_round * maxi(index - 1, 0)))


func show_failure() -> void:
	_fade_lights(0)


func show_pass() -> void:
	$Building.collapse(1)


func _fade_lights(energy: float) -> void:
	if _fade:
		_fade.kill()
	_fade = create_tween().set_parallel()
	for light: OmniLight3D in $Hall/Lights.get_children():
		_fade.tween_property(light, "light_energy", energy, fade_seconds)
