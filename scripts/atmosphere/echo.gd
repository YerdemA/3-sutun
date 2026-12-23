class_name PlaceEcho
extends Resource

## A memory that a place keeps. It is heard until somebody comes too close.

@export var sound: AudioStream
@export var storey: int = 1
## x and z of the door it comes from, in the space of the level.
@export var spot: Vector2
## Without a door the sound comes from the spot itself.
@export var has_door: bool = true
@export var volume_db: float = -6.0
