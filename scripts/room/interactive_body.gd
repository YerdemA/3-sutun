class_name InteractiveBody
extends PhysicsBody3D

## Attach to any physics body on layer 1 the player can use by looking at it.
## Bodies with their own script can define `interact(actor)` instead.

signal interacted(actor: CharacterBody3D)

## Also answers when the player stands on it, whatever they look at.
@export var works_underfoot: bool = false
## How the arm is shown when the player uses this. "none" shows no arm.
@export_enum("none", "press", "write") var hand: String = "none"


func interact(actor: CharacterBody3D) -> void:
	interacted.emit(actor)
