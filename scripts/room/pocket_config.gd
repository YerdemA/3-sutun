extends Resource

## How things are taken out, held and put away again.

@export var lift_seconds: float = 0.5
## A new find stays up at least this long before the next one replaces it.
@export var look_seconds: float = 3.2
## How far the hand sinks while the player walks, 1 is out of sight.
@export var walk_low: float = 0.2
@export var walk_seconds: float = 0.45
## How quickly the hand follows the head.
@export var follow: float = 14.0
## The light of the phone.
@export var phone_energy: float = 0.34
## The date on the phone jumps this often in Bölüm 1.
@export var phone_seconds: float = 0.7
