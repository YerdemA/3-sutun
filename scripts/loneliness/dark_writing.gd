extends Node

## Writing on floor 4 that only shows without light. The lamp above it goes out as soon as
## the player is near, and comes back once the words were read.

const Night = preload("res://scripts/atmosphere/night.gd")

const NEAR: float = 4.2
## The same spot one floor above or below does not count.
const SAME_FLOOR: float = 1.8

var night: Night
var player: CharacterBody3D
var writing: TracePickup

var _ink: StandardMaterial3D


func begin(trace: TracePickup) -> void:
	writing = trace
	_ink = trace.get_node("Ink").material_override
	if GameState.traces.has(trace.trace_id):
		set_physics_process(false)
		return
	_ink.albedo_color.a = 0.0
	trace.hide()
	for shape: CollisionShape3D in trace.find_children("*", "CollisionShape3D", true, false):
		shape.set_deferred("disabled", true)


func _physics_process(_delta: float) -> void:
	var gap: Vector3 = writing.global_position - player.global_position - Vector3.UP * 1.4
	if gap.length() > NEAR or absf(gap.y) > SAME_FLOOR:
		return
	set_physics_process(false)
	await get_tree().create_timer(0.8, false).timeout
	night.set_held_light(writing.trace_id, false)
	await get_tree().create_timer(1.4, false).timeout
	# Chalk that kept some of the light.
	_ink.albedo_color = Color(1, 1, 1, 0)
	_ink.emission_enabled = true
	_ink.emission_texture = null
	_ink.emission = Color(0.42, 0.62, 0.55)
	_ink.emission_energy_multiplier = 0.7
	create_tween().tween_property(_ink, "albedo_color:a", 1.0, 3.0)
	writing.refresh()
