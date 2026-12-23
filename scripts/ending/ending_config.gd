extends Resource

## Tunable numbers of the final morning.

@export_group("Waking")
## 07:40
@export var clock_starts_at: float = 27600.0
@export var lie_seconds: float = 4.5
@export var sit_seconds: float = 2.6
@export var stand_seconds: float = 1.8
## Beside bed one, on the floor.
@export var stand_spot: Vector3 = Vector3(0.3, 0.01, -0.35)
@export var line_pause: float = 0.7
@export var line_seconds: float = 4.2
## How far and how fast the friend turns his head.
@export var neck_turn: float = 1.5
@export var neck_seconds: float = 0.9
## The lamps of the room are off. Only this share of their light is left as daylight.
@export_range(0, 1) var lamp_share: float = 0.0

@export_group("Proofs")
@export var lift_seconds: float = 1.5
@export var look_seconds: float = 2.2
@export var turn_seconds: float = 1.6
## How far the empty wallet is turned over.
@export var turn_degrees: float = 125.0
@export var reach_seconds: float = 1.6
@export var hair_seconds: float = 3.0
@export var heart_seconds: float = 4.0
@export var near_fov: float = 50.0

@export_group("Last picture")
## The window has to be this close, and looked at.
@export var window_distance: float = 1.7
## To the left and right of the middle of the window.
@export var window_side: float = 1.2
@export var window_hold: float = 0.8
@export var window_spot: Vector3 = Vector3(0.12, 0.01, -5.72)
@export var glide_seconds: float = 5.0
@export var crack_seconds: float = 7.0
@export var crack_fov: float = 18.0
@export var dark_seconds: float = 4.0
@export var end_seconds: float = 6.0
