extends GutTest

## Nothing in the game may hang in the air or end in it. Every part has to touch a wall,
## a floor or something that does.

const SupportScan = preload("res://tests/support_scan.gd")
const DORM: PackedScene = preload("res://scenes/room/dorm_room.tscn")
const HALL: PackedScene = preload("res://scenes/exam_hall/exam_hall.tscn")
const STUDY: PackedScene = preload("res://scenes/exam_hall/study_hall.tscn")
const CORRIDOR: PackedScene = preload("res://scenes/exam_hall/final_corridor.tscn")
const CANTEEN: PackedScene = preload("res://scenes/loneliness/canteen.tscn")
## Only seen once Defne holds it in her outstretched hand.
const IN_HAND: String = "Figure/Pencil"
## Stands far beside the building and has its own test.
const PLACES: String = "Canteen/"
## Floors 4 to 9 repeat floor 3, and most rooms repeat the first ones.
const FLOORS: String = "Level[4-9]/|Stop[4-9]/|Mullions"
const ROOMS: String = "Level(2|3|10)/(Interior[2-9]|Interior1\\d|Plate)"
## The frame of the roof sign reaches past its supports, and the far fence ends out of sight.
const FREE_ENDS: String = "sign_rail|Access/Architecture"


func after_each() -> void:
	GameState.reset()


func _check(scene: PackedScene, skip: String, least: int) -> void:
	var place: Node3D = add_child_autofree(scene.instantiate())
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await wait_physics_frames(3)
	place.process_mode = Node.PROCESS_MODE_DISABLED
	await _scan(place, skip, least)


func _scan(place: Node3D, skip: String, least: int) -> void:
	var scan: SupportScan = SupportScan.new(place, skip)
	await wait_physics_frames(2)
	gut.p("%d parts" % scan.count())
	assert_eq(scan.floating(least), [] as Array[String], "parts that touch nothing")
	var allowed: RegEx = RegEx.create_from_string(FREE_ENDS)
	var loose: Array[String] = scan.loose_ends().filter(
		func(part: String) -> bool: return allowed.search(part) == null
	)
	assert_eq(loose, [] as Array[String], "ends in the air")
	scan.free_bodies()


func test_nothing_floats_in_the_dorm() -> void:
	GameState.chapter = GameState.Chapter.LONELINESS
	await _check(DORM, "|".join([FLOORS, ROOMS, IN_HAND, PLACES]), 1000)


func test_nothing_floats_in_the_exam_hall() -> void:
	await _check(HALL, "", 100)


func test_nothing_floats_in_the_study_hall() -> void:
	await _check(STUDY, "", 100)


func test_nothing_floats_in_the_cafeteria() -> void:
	await _check(CANTEEN, "", 8)


func test_nothing_floats_in_the_final_corridor() -> void:
	await _check(CORRIDOR, "", 100)


func test_the_scan_finds_a_floating_part_and_a_loose_rail() -> void:
	var place: Node3D = add_child_autofree(Node3D.new())
	for spot: Array in [
		[Vector3(4, 0.2, 4), Vector3.ZERO],
		[Vector3(0.1, 1, 0.1), Vector3(0, 0.6, 0)],
		[Vector3(2, 0.05, 0.05), Vector3(0.95, 1, 0)],
		[Vector3(0.3, 0.3, 0.3), Vector3(-1, 1, 0)],
	]:
		var part: MeshInstance3D = MeshInstance3D.new()
		var box: BoxMesh = BoxMesh.new()
		box.size = spot[0]
		part.mesh = box
		part.position = spot[1]
		part.name = "Part%d" % place.get_child_count()
		place.add_child(part)
	var scan: SupportScan = SupportScan.new(place)
	await wait_physics_frames(2)
	assert_eq(scan.floating(2), ["Part3"] as Array[String])
	assert_eq(scan.loose_ends(), ["Part2"] as Array[String])
	scan.free_bodies()


func test_nothing_floats_in_school() -> void:
	await _check(preload("res://scenes/longing/school.tscn"), "", 100)


func test_nothing_floats_in_storage_corridor() -> void:
	await _check(preload("res://scenes/longing/storage_corridor.tscn"), "", 100)


func test_nothing_floats_in_the_linen_store() -> void:
	await _check(preload("res://scenes/lobby/linen_store.tscn"), "", 100)


func test_the_morning_layer_rests_on_room_furniture() -> void:
	await _check(preload("res://scenes/ending/morning_preview.tscn"), "", 100)


func test_the_crack_is_supported_by_the_middle_pillar() -> void:
	var building: Node3D = add_child_autofree(
		preload("res://scenes/exterior/building.tscn").instantiate()
	)
	var pillar: Node3D = building.get_node("Pillar2")
	pillar.add_child(preload("res://scenes/ending/pillar_crack.tscn").instantiate())
	var count: int = pillar.find_children("*", "MeshInstance3D", true, false).size()
	assert_gt(count, 5)
	await _scan(pillar, "", count)


func test_the_hill_and_pinned_menu_have_supports() -> void:
	await _check(preload("res://scenes/opening/board_preview.tscn"), "Mullions", 100)


func test_garden_students_and_guard_have_supports() -> void:
	# The dribbled ball is checked in motion in test_revision_places.
	await _check(preload("res://scenes/opening/garden_preview.tscn"), "Mullions|Dribble/Ball/", 100)


func test_the_evening_room_has_no_floating_parts() -> void:
	await _check(preload("res://scenes/opening/evening_preview.tscn"), "", 100)


func test_open_wallet_and_window_rest_in_the_hand() -> void:
	await _check(preload("res://assets/models/open_wallet.glb"), "", 5)
