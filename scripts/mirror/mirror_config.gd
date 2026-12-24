extends Resource

## When a mirror shows somebody who is not there.

## How likely a look into any mirror is not a lonely one.
@export_range(0, 1) var chance: float = 0.6
## After so many empty looks in a row somebody is there for sure.
@export var most_misses: int = 1
## Whoever keeps looking tries again after so long.
@export var again_seconds: float = 5.0
## After somebody was there, the mirrors are empty for so long.
@export var rest_seconds: float = 14.0
## 1 is straight at the glass, 0 is beside it. In a lift it stands at the edge of the eye.
@export_range(0, 1) var look_share: float = 0.5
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
## How many shapes the shader knows.
@export var forms: int = 5

@export_group("In one place")
## It has stood there all the time, this far to the side of the glass.
@export var corner: float = 0.62
@export var still_seconds: float = 1.4

@export_group("Passing by")
@export var passing_seconds: float = 2.6
## Half of its way, and how far behind the player it goes.
@export var passing_reach: float = 1.0
@export var passing_behind: float = 0.6
