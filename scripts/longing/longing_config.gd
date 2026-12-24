extends Resource

## Tunable numbers of Bölüm 3.

@export_group("Memories")
## Length of each home video, and how long its last picture stands still.
@export var film_seconds: Array[float] = [16.0, 15.0, 19.0]
@export var frozen_seconds: float = 2.2
## When the line of the mother is heard, 0 for none.
@export var line_at: Array[float] = [0.0, 8.5, 13.5]
@export var board_seconds: float = 0.9
@export var board_energy: float = 1.6
## The board starts once the player is this close.
@export var board_reach: float = 5.0

## Share of the ceiling light while a film runs, and while the figure stands there.
@export_range(0, 1) var film_light: float = 0.12
@export_range(0, 1) var call_light: float = 0.4

@export_group("Call")
@export var figure_delay: float = 3.0
@export var figure_seconds: float = 2.5
@export var figure_stays: float = 6.5

@export_group("Endless corridor")
@export var segment_length: float = 6.0
@export var segments_ahead: int = 4
@export var segments_behind: int = 2
## The order in which the corridor goes on. The last one repeats.
@export var order: Array[StringName] = []
## After the last of `order`, the bed stands in every nth segment.
@export var bed_every: int = 4
## The lamp above a bed never gets darker than this share, so that nobody misses it.
@export_range(0, 1) var bed_light: float = 0.6
## Deep in the corridor the lamps reach less far, and every nth one is nearly out.
@export_range(0, 1) var narrowest: float = 0.68
@export var weak_every: int = 3
@export_range(0, 1) var weak_light: float = 0.3
## The door behind the player closes unseen after this many meters.
@export var door_closes_at: float = 15.0
## How far ahead the figure of the mother stays.
@export var figure_ahead: float = 13.0
@export_range(0, 1) var darkest: float = 0.12
## How near she lets the player come once the hair is given back.
@export var figure_goodbye: float = 2.2
## She waits this many segments after the start of the one with the bed.
@export var figure_waits: float = 1.4
## The hum of the building dies away once the hair is given back.
@export var tone_fade_seconds: float = 6.0
@export var clock_distance: float = 9.0
## The glass door stands this many segments after the bed.
@export var end_after_bed: int = 3
## The air of the corridor at its darkest, as a share of the light at the entrance.
@export_range(0, 1) var darkest_air: float = 0.3
## The eyes get used to the dark at the bed.
@export_range(0, 1) var bed_air: float = 0.85
## Every lamp of the corridor when it is fully lit, and its light on the way back.
@export var lamp_energy: float = 0.85
## The lamps come back one after the other.
@export var lamp_gap: float = 0.7
@export var hair_step_seconds: float = 1.4
@export var hair_rise_seconds: float = 2.2
@export var hair_lift_seconds: float = 1.8
@export var hair_look_seconds: float = 2.4
@export var hair_lay_seconds: float = 2.6
@export var hair_fov: float = 48.0
## The step into the light behind the last door.
@export var white_seconds: float = 4.0

@export_group("Residence")
## The doors that lead to the three classrooms: x and z on the floor, y is the floor.
@export var class_doors: Array[Vector3] = []
@export var haze_energy: float = 0.5
