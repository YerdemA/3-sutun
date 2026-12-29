extends Resource

## How the dorm looks and sounds after 03:33.

@export_group("Light")
@export var interior: Environment
@export var sky: Environment
@export var moon_color: Color = Color(0.42, 0.55, 0.85)
@export var moon_energy: float = 0.4
@export var window_energy: float = 0.4
@export var beam_energy: float = 9.0
@export var bathroom_energy: float = 0.5
@export var lamp_color: Color = Color(0.86, 0.93, 0.72)
@export var lamp_energy: float = 0.95
## One corridor lamp in this many still works.
@export var lit_every: int = 4
@export var exit_color: Color = Color(0.2, 0.85, 0.42)
@export var exit_energy: float = 0.45

@export_group("Lamps that move")
## Seconds between two changes. A change only happens behind the player.
@export var change_seconds: Vector2 = Vector2(16, 34)
@export var change_distance: float = 7.0
## A lamp this close to something the player can find stays on.
@export var keep_distance: float = 4.5
@export var flicker_seconds: Vector2 = Vector2(3, 9)

@export_group("Sound")
@export var far_sounds: Array[AudioStream] = []
## While somebody talks, sounds from afar are gone this fast and come back this slowly.
@export var hush_seconds: float = 0.35
@export var return_seconds: float = 2.5
## The building keeps silent this long after the door of room 306 has moved.
@export var door_silence_seconds: float = 7.0
@export var far_seconds: Vector2 = Vector2(18, 44)
@export var far_distance: Vector2 = Vector2(9, 16)
@export var far_volume_db: float = -10.0
@export var tone_volume_db: float = -20.0
@export var buzz_volume_db: float = -24.0
@export var click_volume_db: float = -16.0
