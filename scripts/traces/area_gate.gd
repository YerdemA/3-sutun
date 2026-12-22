class_name AreaGate
extends Node3D

## Blocks an area until enough traces were found. Its children are the barrier.
## The way opens only while the player is not looking, as places change unseen.

@export var area: StringName
@export var notifier: VisibleOnScreenNotifier3D


func _ready() -> void:
	if GameState.traces.is_area_open(area):
		_open()
		return
	GameState.traces.area_opened.connect(_on_area_opened)


func _on_area_opened(opened: StringName) -> void:
	if opened != area:
		return
	if notifier and notifier.is_on_screen():
		await notifier.screen_exited
	_open()


func _open() -> void:
	queue_free()
