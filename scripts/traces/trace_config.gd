extends Resource

@export var scarf_ids: Array[StringName]
## On the door of the hidden room. Completes the scarf even if pieces were missed.
@export var final_scarf_id: StringName
@export var page_ids: Array[StringName]
@export var writing_ids: Array[StringName]
## Area ID to the number of traces that opens it.
@export var area_thresholds: Dictionary[StringName, int]


func all_ids() -> Array[StringName]:
	return scarf_ids + page_ids + writing_ids
