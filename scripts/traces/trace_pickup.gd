class_name TracePickup
extends StaticBody3D

## A trace the player finds by using it. Pages and scarf pieces are taken along,
## wall writing stays on the wall.

@export var trace_id: StringName
## The arm reaches for it, see InteractiveBody.
@export_enum("none", "press", "write") var hand: String = "press"


func _ready() -> void:
	GameState.traces.room_revealed.connect(_refresh)
	_refresh()


func interact(_actor: CharacterBody3D) -> void:
	if GameState.traces.collect(trace_id):
		GameState.checkpoint_reached.emit()
		_refresh()


func _refresh() -> void:
	var traces: TraceProgress = GameState.traces
	var waiting: bool = trace_id == traces.config.final_scarf_id and not traces.is_room_revealed()
	var found: bool = traces.has(trace_id)
	var stays: bool = trace_id in traces.config.writing_ids
	var present: bool = not waiting and not found
	visible = present or (found and stays)
	for shape: Node in find_children("*", "CollisionShape3D", true, false):
		shape.set_deferred("disabled", not present)
