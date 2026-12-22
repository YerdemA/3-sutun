extends Node3D

const GLASS: Material = preload("res://data/lobby_glass.tres")


func _ready() -> void:
	for pane: MeshInstance3D in $Glass.find_children("*", "MeshInstance3D", true, false):
		pane.material_override = GLASS
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	$DoorView.arm(3, %Player.get_node("Camera3D"))
