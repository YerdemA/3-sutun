class_name DoorLight
extends Node3D

## Light behind a door that leads somewhere it should not. The haze fills the doorway, so
## nobody sees what is really behind the leaf.

const HingedDoor = preload("res://scripts/room/hinged_door.gd")

@onready var _haze: ShaderMaterial = $Haze.material_override
@onready var _spill: ShaderMaterial = $Spill.material_override


func _ready() -> void:
	hide()


## The light falls on the side of the leaf where `viewer` stands. Many rooms are mirrored,
## so the way the door is turned says nothing about that.
func shine(door: HingedDoor, viewer: Vector3, energy: float) -> void:
	var leaf: Transform3D = door.closed_transform()
	var hinge: Vector3 = leaf.origin
	var lock: Vector3 = leaf * Vector3(door.width, 0, 0)
	var along: Vector3 = (lock - hinge).normalized()
	var behind: Vector3 = along.cross(Vector3.UP)
	if behind.dot(viewer - hinge) > 0.0:
		hinge = lock
		along = -along
		behind = -behind
	global_transform = Transform3D(Basis(along, Vector3.UP, behind), hinge)
	_haze.set_shader_parameter("energy", 0.0)
	_spill.set_shader_parameter("energy", energy)
	show()


func flood(energy: float, seconds: float) -> void:
	var grow: Tween = create_tween()
	grow.tween_method(
		func(value: float) -> void: _haze.set_shader_parameter("energy", value),
		0.0,
		energy,
		seconds
	)
