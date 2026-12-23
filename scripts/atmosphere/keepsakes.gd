extends Node3D

## Child of the dorm. Every upper floor keeps one thing beside the door its sound comes
## from, so that no two floors look the same at night.

const Night = preload("res://scripts/atmosphere/night.gd")
const Block = preload("res://scripts/lobby/block.gd")
const Keepsake = preload("res://scripts/atmosphere/keepsake.gd")

@export var night: Night
@export var block: Block
@export var player: CharacterBody3D

var things: Array[Keepsake] = []


func _ready() -> void:
	for thing: Keepsake in get_children():
		thing.player = player
		things.append(thing)
	_begin.call_deferred()
	night.started.connect(_update, CONNECT_DEFERRED)
	GameState.chapter_changed.connect(_update.unbind(1))


func _begin() -> void:
	for thing: Keepsake in things:
		thing.reparent(block.levels[thing.storey], false)
	_update()


## The evening before and the morning after, the corridors are tidy.
func _update() -> void:
	var there: bool = night.begun and GameState.chapter != GameState.Chapter.ENDING
	for thing: Keepsake in things:
		thing.visible = there
		thing.get_node("Bounds").disabled = not there
		# A lamp shows it from far away.
		if there:
			night.hold_light(thing.name, thing.global_position + Vector3.UP * 1.6)
		else:
			night.release_light(thing.name)
