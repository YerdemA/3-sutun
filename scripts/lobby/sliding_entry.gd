extends Node3D

const SETTINGS: Resource = preload("res://data/lobby_text.tres")

## How far each leaf stands from the middle. Its handle stops it before the wall.
@export var open_offset: float = 1.95


func _physics_process(delta: float) -> void:
	var target: float = open_offset if $Sensor.has_overlapping_bodies() else 1.1
	var speed: float = SETTINGS.get_meta("entry_speed")
	var offset: float = move_toward($East.position.x, target, speed * delta)
	$West.position.x = -offset
	$East.position.x = offset
