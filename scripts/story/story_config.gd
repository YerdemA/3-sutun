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
