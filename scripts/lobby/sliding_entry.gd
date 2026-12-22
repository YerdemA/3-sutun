extends Node3D

const SETTINGS: Resource = preload("res://data/lobby_text.tres")


func _physics_process(delta: float) -> void:
	var target: float = 2.2 if $Sensor.has_overlapping_bodies() else 1.1
	var speed: float = SETTINGS.get_meta("entry_speed")
	var offset: float = move_toward($East.position.x, target, speed * delta)
	$West.position.x = -offset
	$East.position.x = offset
