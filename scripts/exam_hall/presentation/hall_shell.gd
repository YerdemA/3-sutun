extends StaticBody3D

## The model of the hall has its door only painted on. The scene has a real opening there.

const PAINTED: Array[String] = ["part_34", "part_35", "part_36"]


func _ready() -> void:
	for part: String in PAINTED:
		$Shell.find_child(part, true, false).hide()
