extends Resource

## Tunable numbers of the opening: the gate, the evening and the waking.

@export_group("Gate")
@export var wind_seconds: float = 1.6
@export var turn_seconds: float = 1.8
@export var notice_seconds: float = 3.0
@export var notice_fov: float = 38.0
## The player is tired on this evening.
@export var walk_speed: float = 2.2
@export var passer_speed: float = 1.6
@export var line_seconds: float = 3.2
@export var line_pause: float = 0.5
## The two students speak when the player is this near.
@export var passer_distance: float = 7.5
@export var reader_distance: float = 4.0

@export_group("Evening")
## 19:47
@export var clock_starts_at: float = 71220.0
@export var friend_turn: float = 1.1
@export var friend_seconds: float = 0.9
@export var glance_seconds: float = 1.6
@export var hold_seconds: float = 2.0
@export var lift_seconds: float = 1.3
@export var hair_seconds: float = 2.6
@export var near_fov: float = 50.0
@export var clock_fov: float = 14.0
@export var lie_down_seconds: float = 2.4
@export var lie_seconds: float = 5.0
## How far the lids fall, and the seconds it takes.
@export var lids: Array[Vector2] = [
	Vector2(0.45, 2.2),
	Vector2(0.1, 1.3),
	Vector2(0.75, 2.6),
	Vector2(0.3, 1.8),
	Vector2(0.92, 2.8),
	Vector2(0.6, 1.6),
	Vector2(1.0, 3.2),
]

@export_group("Waking")
@export var dark_seconds: float = 2.0
@export var eyes_open_seconds: float = 3.0
@export var rise_seconds: float = 2.2
@export var ring_seconds: float = 3.4
@export var call_seconds: float = 3.8
@export var phone_energy: float = 0.9
