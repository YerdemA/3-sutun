extends Control

## The last page after the end: who made the game and with what. Any key goes on.

const MAIN: String = "application/run/main_scene"

## The page cannot be skipped by a key that was still held.
@export var least_seconds: float = 2.0
@export var most_seconds: float = 60.0

var seconds: float = 0.0
var is_over: bool = false


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN


func _process(delta: float) -> void:
	seconds += delta
	if seconds > most_seconds:
		leave()


func _input(event: InputEvent) -> void:
	var is_press: bool = event is InputEventKey or event is InputEventMouseButton
	if is_press and event.is_pressed() and not event.is_echo() and seconds > least_seconds:
		get_viewport().set_input_as_handled()
		leave()


func leave() -> void:
	# While the page still fades in, no other fade can begin.
	if is_over or get_tree().root.has_node("SceneFade"):
		return
	is_over = true
	SceneFade.change_to(get_tree(), ProjectSettings.get_setting(MAIN))
