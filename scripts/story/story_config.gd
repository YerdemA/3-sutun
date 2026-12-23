extends Resource

@export_enum("Intro", "Stress", "Loneliness", "Longing", "Ending") var first_chapter: int
## Quiet time in the hall after the exam is passed.
@export var exam_exit_delay: float
@export var fade_out_seconds: float
@export var fade_in_seconds: float
@export_file("*.tscn") var room_scene: String
## Where the player stands when a door leads back to the room, just inside the entrance.
@export var room_arrival: Vector3
## How far the player must be from bed four when it changes behind their back.
@export var bed_distance: float = 1.6

@export_group("Held in the room")
## The door shuts when it is this far behind the player, or this far away at the latest.
@export var shuts_behind: float = 1.3
@export var shuts_at_latest: float = 2.3
## The pillar cracks before it falls.
@export var first_groan_seconds: float = 2.2
@export var groan_seconds: float = 11.0
## How far the door opens by itself once the pillar has fallen.
@export var let_go_degrees: float = 24.0
