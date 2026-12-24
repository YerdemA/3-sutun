extends Node3D

## What changes in the player's room with each fallen pillar: the clock on
## the desk tries to go on and falls back, and somebody prepares bed four a little more.

const Sight = preload("res://scripts/atmosphere/sight.gd")
const DigitalClock = preload("res://scripts/room/digital_clock.gd")
const Night = preload("res://scripts/atmosphere/night.gd")
## 03:33
const STOPPED_AT: float = 12780.0
const MINUTE: float = 60.0
## So long the clock shows the time that should have come.
const TRY_SECONDS: float = 1.6

@export var night: Night
@export var player: CharacterBody3D
@export var clock: DigitalClock
@export var bed: Node3D
@export var smooth_pillow: Node3D
@export var dented_pillow: Node3D
@export var open_cover: Node3D

## Time of day once the clock runs again, in seconds.
var _time: float = 0.0
## Runs only while the time is real.
var _second: Timer
## Pillars whose sign is on the bed already.
var _shown: int = 0

@onready var _camera: Camera3D = player.get_node("Camera3D")


func _ready() -> void:
	hide()
	set_process(false)
	night.started.connect(_begin, CONNECT_DEFERRED | CONNECT_ONE_SHOT)


func _begin() -> void:
	if _second:
		_second.queue_free()
		_second = null
	show()
	bed.show()
	clock.set_time_of_day(STOPPED_AT)
	_dress_bed(GameState.fallen_pillars)
	GameState.chapter_changed.connect(_on_chapter_changed)


## The real clock. It simply runs.
func run_from(time_of_day: float) -> void:
	show()
	bed.hide()
	_time = time_of_day
	clock.set_time_of_day(_time)
	_second = Timer.new()
	_second.timeout.connect(_on_second)
	add_child(_second)
	_second.start(1.0)


func _on_second() -> void:
	_time += 1.0
	clock.set_time_of_day(_time)
	$Tick.play()


func _process(_delta: float) -> void:
	if Sight.is_behind(_camera, bed.global_position, GameState.config.bed_distance):
		_dress_bed(GameState.fallen_pillars)
		set_process(false)


func _on_chapter_changed(_chapter: GameState.Chapter) -> void:
	_try_to_go_on(GameState.fallen_pillars)
	set_process(_shown != GameState.fallen_pillars)


## One minute more for every pillar, and then it is 03:33 again.
func _try_to_go_on(minutes: int) -> void:
	$Tick.play()
	clock.set_time_of_day(STOPPED_AT + minutes * MINUTE)
	await get_tree().create_timer(TRY_SECONDS, false).timeout
	if _second == null:
		clock.set_time_of_day(STOPPED_AT)
		$Tick.play()


func _dress_bed(pillars: int) -> void:
	_shown = pillars
	smooth_pillow.visible = pillars < 1
	dented_pillow.visible = pillars >= 1
	open_cover.visible = pillars >= 2
