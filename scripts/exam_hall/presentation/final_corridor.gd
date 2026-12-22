extends Node3D

const WEAR: Material = preload("res://data/wear_overlay.tres")
const GLASS: Material = preload("res://data/lobby_glass.tres")


func _ready() -> void:
	for part: MeshInstance3D in $Corridor.find_children("*", "MeshInstance3D", true, false):
		part.material_overlay = WEAR
	($Tone.stream as AudioStreamOggVorbis).loop = true
	$Tone.play()
	for pane: MeshInstance3D in $Glass.find_children("*", "MeshInstance3D", true, false):
		pane.material_override = GLASS
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	$DoorView.arm(3, %Player.get_node("Camera3D"))
