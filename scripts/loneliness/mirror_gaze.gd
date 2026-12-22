class_name MirrorGaze
extends Node

## A long look into the mirror puts out its lights one by one. Looking away restores
## them at once. Only the mirror side darkens; the caller keeps the real lights on.

signal lights_changed(lit: int)

const LonelinessConfig = preload("res://scripts/loneliness/loneliness_config.gd")

@export var config: LonelinessConfig = preload("res://data/loneliness_config.tres")
@export var light_count: int = 4

var lit: int = 0

var _looked: float = 0.0


func _ready() -> void:
	lit = light_count


func look(is_looking: bool, delta: float) -> void:
	_looked = _looked + delta if is_looking else 0.0
	var out: int = 0
	if _looked >= config.look_grace:
		out = 1 + floori((_looked - config.look_grace) / maxf(config.seconds_per_light, 0.01))
	var now_lit: int = maxi(light_count - out, 0)
	if now_lit != lit:
		lit = now_lit
		lights_changed.emit(lit)
