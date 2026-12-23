extends Node3D

## What changes in the player's room with each fallen pillar: the second hand of the
## stopped clock moves once, and somebody prepares bed four a little more.

const Sight = preload("res://scripts/atmosphere/sight.gd")
const WallClock = preload("res://scripts/exam_hall/presentation/wall_clock.gd")
const Night = preload("res://scripts/atmosphere/night.gd")
const HALF_DAY: float = 43200.0
## 03:33
const STOPPED_AT: float = 12780.0

@export var night: Night
@export var player: CharacterBody3D
@export var clock: WallClock
@export var bed: Node3D
@export var smooth_pillow: Node3D
@export var dented_pillow: Node3D
@export var open_cover: Node3D

## Time of day once the clock runs again, in seconds.
var _time: float = 0.0
## Pillars whose sign is on the bed already.
var _shown: int = 0

@onready var _camera: Camera3D = player.get_node("Camera3D")


func _ready() -> void:
	_begin.call_deferred()


## The night begins after this node is ready.
func _begin() -> void:
	if GameState.chapter == GameState.Chapter.ENDING:
		set_process(false)
		return
	visible = night.begun
	set_process(false)
	if not night.begun:
		return
	_set_clock(GameState.fallen_pillars)
	_dress_bed(GameState.fallen_pillars)
	GameState.chapter_changed.connect(_on_chapter_changed)


## The real clock. It simply runs.
func run_from(time_of_day: float) -> void:
	show()
	bed.hide()
	_time = time_of_day
	clock.show_time(HALF_DAY - fmod(_time, HALF_DAY), 1.0)
	var second: Timer = Timer.new()
	second.timeout.connect(_on_second)
	add_child(second)
	second.start(1.0)


func _on_second() -> void:
	_time += 1.0
	clock.show_time(HALF_DAY - fmod(_time, HALF_DAY), 1.0)
	$Tick.play()


func _process(_delta: float) -> void:
	if Sight.is_behind(_camera, bed.global_position, GameState.config.bed_distance):
		_dress_bed(GameState.fallen_pillars)
		set_process(false)


func _on_chapter_changed(_chapter: GameState.Chapter) -> void:
	_set_clock(GameState.fallen_pillars)
	$Tick.play()
	set_process(_shown != GameState.fallen_pillars)


## The clock of the exam counts down, so it is given the time left until twelve.
func _set_clock(ticks: int) -> void:
	clock.show_time(HALF_DAY - STOPPED_AT - ticks, 1.0)


func _dress_bed(pillars: int) -> void:
	_shown = pillars
	smooth_pillow.visible = pillars < 1
	dented_pillow.visible = pillars >= 1
	open_cover.visible = pillars >= 2
