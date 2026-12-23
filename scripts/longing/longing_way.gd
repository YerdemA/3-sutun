extends Way

## The way through Bölüm 3 without a cut: one door on each of three floors leads into a
## classroom of the school and back, then the storage leads into the endless corridor.

const SCHOOL: PackedScene = preload("res://scenes/longing/school_chapter.tscn")
const CORRIDOR: PackedScene = preload("res://scenes/longing/corridor_chapter.tscn")
## Seen from the middle of a classroom, and from the first step of the corridor.
const CLASS_SPOT: Vector3 = Vector3(0, 0, 1.0)
const CORRIDOR_SPOT: Vector3 = Vector3(0, 0, -2.0)

var school: Node3D
var corridor: Node3D
var story: Node


func prepare(residence: Node3D, visitor: CharacterBody3D) -> void:
	if school:
		return
	dorm = residence
	player = visitor
	school = Places.bring(SCHOOL, dorm, player, 3, 0.0)
	story = school.get_node("SchoolStory")
	corridor = Places.bring(CORRIDOR, dorm, player, 4, 0.0)


## `index` is the classroom, 1 to 3. The player comes back through the same door.
func open_classroom(index: int, door: HingedDoor, front: Vector3) -> void:
	var room: Node3D = school.get_node("School/Classroom%d" % index)
	var passage: Passage = join(
		door, front, room.get_node("Door"), room.to_global(CLASS_SPOT), school.get_meta("air")
	)
	passage.round_trip = true


func open_corridor(door: HingedDoor, front: Vector3) -> void:
	var passage: Passage = join(
		door,
		front,
		corridor.endless.door,
		corridor.to_global(CORRIDOR_SPOT),
		corridor.get_meta("air")
	)
	# The door of the corridor shuts later, once the player is deep inside.
	passage.shut_distance = corridor.config.door_closes_at
	passage.entered.connect(corridor.arrive)
