extends Resource

## Tunable numbers of the way from the room to the exam.

@export_group("Calendar")
## The leaf that hangs there first, and the days the calendar runs through.
@export var opening_day: int = 14
@export var first_day: int = 11
@export var last_day: int = 24
## n in the lecture note. The exam is on day n(n + 1), which has to lie between them.
@export var note_number: int = 4
@export var look_distance: float = 1.2
## The days only run for somebody who is close enough to read them.
@export var read_distance: float = 5.0
## The inner voice speaks once this many days have gone.
@export var days_until_line: int = 2
@export var line_seconds: float = 4.0

## The day also counts when the player tears down to it and waits this long.
@export var still_seconds: float = 2.0

@export_group("Lead")
## Days tear off on their own this often, until somebody has seen the calendar.
@export var restless_seconds: float = 5.0
## The date on the phone runs, too.
@export var date_seconds: float = 0.9
## Torn leaves on the floor, from the door to the board: x, z and turn in degrees.
@export var trail: Array[Vector3] = []

@export_group("Doors")
## The board with the calendar, and the door that leads to the study hall.
@export var board_floor: int = 2
@export var study_floor: int = 4
@export var study_door: Vector3 = Vector3(1.7, 0, -8)
## The room that is noted on the torn paper, see lost_room in stress_text.tres.
@export var lost_floor: int = 3
@export var lost_door: Vector3 = Vector3(-1.74, 0, -11)
## The bell calls again this often.
@export var bell_seconds: float = 9.0
@export var spill_energy: float = 0.5
@export var note_lift_seconds: float = 0.7

@export_group("Study hall")
## Seats to take, in this order.
@export var seats: Array[int] = [2, 6, 12]
@export_range(0, 1) var dim_share: float = 0.3
@export var lamp_seconds: float = 0.8

## The answer of the lecture note.
var exam_day: int:
	get:
		return note_number * (note_number + 1)
