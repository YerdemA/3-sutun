class_name TraceProgress
extends RefCounted

## Counts the traces of Bölüm 2. Order never matters, only how many were found.

signal trace_found(id: StringName, total: int)
signal area_opened(area: StringName)
signal room_revealed
signal scarf_completed

const TraceConfig = preload("res://scripts/traces/trace_config.gd")

var config: TraceConfig = preload("res://data/trace_config.tres")

var _found: Array[StringName] = []


## Returns false for unknown traces, traces that were already found, and the last
## scarf piece while its door does not exist yet.
func collect(id: StringName) -> bool:
	if has(id) or id not in config.all_ids():
		return false
	if id == config.final_scarf_id and not is_room_revealed():
		return false
	var room_was_revealed: bool = is_room_revealed()
	_found.append(id)
	trace_found.emit(id, _found.size())
	for area: StringName in config.area_thresholds:
		if config.area_thresholds[area] == _found.size():
			area_opened.emit(area)
	if is_room_revealed() and not room_was_revealed:
		room_revealed.emit()
	if id == config.final_scarf_id:
		scarf_completed.emit()
	return true


func has(id: StringName) -> bool:
	return id in _found


func total() -> int:
	return _found.size()


func is_area_open(area: StringName) -> bool:
	return config.area_thresholds.has(area) and total() >= config.area_thresholds[area]


## The highest floor the stairs lead to, -1 for all of them.
func top_floor() -> int:
	var top: int = -1
	for step: Vector2i in config.floor_steps:
		if total() >= step.x:
			top = step.y
	return top


func is_room_revealed() -> bool:
	return not config.page_ids.is_empty() and config.page_ids.all(has)


func is_scarf_complete() -> bool:
	return has(config.final_scarf_id)


func to_save() -> Array[String]:
	var ids: Array[String] = []
	for id: StringName in _found:
		ids.append(String(id))
	return ids


## Restores silently: scenes read the state instead of replaying the signals.
func from_save(ids: Array) -> void:
	_found.clear()
	for value: Variant in ids:
		var id: StringName = StringName(str(value))
		if id in config.all_ids() and not has(id):
			_found.append(id)
