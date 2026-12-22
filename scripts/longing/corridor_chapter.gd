extends Node3D

## The storage corridor as a place to play. Sounds and the way in and out.

const LongingConfig = preload("res://scripts/longing/longing_config.gd")
const Endless = preload("res://scripts/longing/endless_corridor.gd")

@export var config: LongingConfig = preload("res://data/longing_config.tres")
@export var endless: Endless
@export var player: CharacterBody3D
@export var entry: Node3D

@onready var _tone: AudioStreamPlayer = $Tone
@onready var _clock: AudioStreamPlayer3D = $Clock


func _ready() -> void:
	(_tone.stream as AudioStreamOggVorbis).loop = true
	_tone.play()
	var spawn: Marker3D = entry.get_node("Spawn")
	player.global_position = spawn.global_position
	player.global_rotation.y = spawn.global_rotation.y
	# The player has just opened it.
	(entry.get_node("Door") as InteractiveDoor).set_open(true)
	endless.hair_given.connect(_on_hair_given)
	endless.pillar_fallen.connect(_on_pillar_fallen)
	endless.left.connect(_on_left)
	$Tick.timeout.connect(_clock.play)


func _on_hair_given() -> void:
	create_tween().tween_property(_tone, "volume_db", -60.0, config.tone_fade_seconds)


## Far away a clock begins to run.
func _on_pillar_fallen() -> void:
	_clock.global_position = player.global_position + Vector3(0, 1.0, -config.clock_distance)
	$Tick.start()


func _on_left() -> void:
	player.call("set_held", true)
	SceneFade.change_to(get_tree(), GameState.config.room_scene, Color.WHITE, config.white_seconds)
