extends Resource

## When a mirror shows somebody who is not there. Looks are counted over the whole night.

@export var haunted_looks: Array[int] = [2, 5, 9, 14, 20]
## A look counts after so long, and is over after so long without one.
@export var look_seconds: float = 0.6
@export var away_seconds: float = 0.8
@export var fade_seconds: float = 3.2
## Once it is there it leans closer, in metres and seconds.
@export var approach: float = 0.35
@export var approach_seconds: float = 6.0
## It stands this far behind the player, seen from the glass, and this far to the side.
@export var behind: float = 0.75
@export var beside: float = 0.34
@export var strength: float = 0.94
