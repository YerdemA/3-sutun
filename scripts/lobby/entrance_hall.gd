extends StaticBody3D

const TEXT: Resource = preload("res://data/lobby_text.tres")


func _ready() -> void:
	$PosterTitle.text = TEXT.get_meta("missing_title")
