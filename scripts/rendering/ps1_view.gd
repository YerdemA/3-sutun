extends SubViewportContainer

@export var target_height: int = 216


func _ready() -> void:
	resized.connect(_update_resolution)
	_update_resolution()


func _update_resolution() -> void:
	stretch_shrink = maxi(1, roundi(size.y / target_height))
