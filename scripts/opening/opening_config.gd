extends Resource

## Tunable numbers of the opening: the gate, the evening and the waking.

@export_group("Gate")
@export var wind_seconds: float = 1.6
@export var turn_seconds: float = 1.8
@export var notice_seconds: float = 3.0
@export var notice_fov: float = 38.0
@export var walk_speed: float = 2.1
@export var step_length: float = 0.74
## Meters the two students walk behind the player before the second one answers.
@export var passer_speed: float = 1.25
@export var line_seconds: float = 3.2
@export var line_pause: float = 0.5
@export var reader_seconds: float = 0.7

@export_group("Evening")
## 19:47
@export var clock_starts_at: float = 71220.0
@export var room_seconds: float = 5.0
@export var glance_seconds: float = 1.6
@export var hold_seconds: float = 2.0
@export var lift_seconds: float = 1.3
@export var hair_seconds: float = 2.6
@export var near_fov: float = 50.0
@export var lie_down_seconds: float = 2.4
@export var lie_seconds: float = 5.0
@export var eyes_close_seconds: float = 3.5

@export_group("Waking")
@export var dark_seconds: float = 2.0
@export var eyes_open_seconds: float = 3.0
@export var rise_seconds: float = 2.2
@export var ring_seconds: float = 3.4
@export var call_seconds: float = 3.8
@export var phone_energy: float = 0.9
