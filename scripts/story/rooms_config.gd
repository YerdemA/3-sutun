extends Resource

## Which rooms of the building open in which chapter, and how the locked ones answer.

## Doors that open, for each chapter: x, floor and z of the door in its level.
@export var open: Dictionary[int, Array]
## The locked doors that answer, counted over all the tries of a game.
@export var answers: Array[int] = [3, 8, 14, 23]
@export var answer_seconds: Vector2 = Vector2(1.6, 3.0)
@export var light_energy: float = 0.4
@export var light_seconds: float = 2.6
