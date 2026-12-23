extends GutTest

const DORM: PackedScene = preload("res://scenes/room/dorm_room.tscn")
const STUDY: PackedScene = preload("res://scenes/exam_hall/study_hall.tscn")


func before_each() -> void:
	GameState.reset()


func after_each() -> void:
	GameState.reset()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _open(scene: PackedScene) -> Node3D:
	var place: Node3D = add_child_autofree(scene.instantiate())
	place.get_node("%Player").set_physics_process(false)
	await wait_physics_frames(3)
	return place


func test_the_note_names_a_day_the_calendar_reaches() -> void:
	var stress: Node = (await _open(DORM)).get_node("Stress")
	var config: Resource = stress.config
	assert_between(config.exam_day, config.first_day, config.last_day)
	assert_true(stress.note.visible)


func test_the_room_on_the_torn_note_holds_the_missing_number() -> void:
	var dorm: Node3D = await _open(DORM)
	var stress: Node = dorm.get_node("Stress")
	var room: Node3D = stress.lost_room
	var level: Node3D = dorm.get_node("Block").levels[stress.config.lost_floor]
	var noted: String = load("res://data/stress_text.tres").get_meta("lost_room")
	var plates: Array[Node] = level.get_children().filter(
		func(node: Node) -> bool:
			return node.has_node("Number") and node.get_node("Number").text == noted
	)
	assert_lt(plates[0].global_position.distance_to(room.door.global_position), 3.0)
	assert_false(room.door.locked)
	assert_true(room.get_node("Pencil").playing, "somebody writes in there")
	room.door.set_open(true)
	await wait_seconds(0.3)
	assert_false(room.get_node("Pencil").playing, "and stops")
	room.dark_seconds = 0.1
	room.tally.interact(room.player)
	assert_eq(room.get_node("Lamp/Light").light_energy, 0.0)
	await wait_seconds(1.1)
	assert_true(room.last_sheet.visible)
	assert_gt(room.get_node("Lamp/Light").light_energy, 0.0)


func test_a_day_is_gone_each_time_the_player_looks_away() -> void:
	var dorm: Node3D = await _open(DORM)
	var stress: Node = dorm.get_node("Stress")
	var player: CharacterBody3D = dorm.get_node("%Player")
	var day: int = stress.calendar.day
	var front: Vector3 = stress.calendar.global_position + Vector3(0, -1.55, 1.6)
	player.global_position = front
	player.global_rotation.y = PI
	await wait_process_frames(3)
	assert_eq(stress.calendar.day, day, "nobody has seen it yet")
	player.global_rotation.y = 0.0
	await wait_process_frames(3)
	assert_eq(stress.calendar.day, day)
	player.global_rotation.y = PI
	await wait_process_frames(3)
	assert_eq(stress.calendar.day, day + 1)


func test_the_right_day_opens_the_way() -> void:
	var stress: Node = (await _open(DORM)).get_node("Stress")
	assert_false(stress.get_node("DoorLight").visible)
	var tries: int = 0
	while stress.calendar.running and tries < 30:
		tries += 1
		stress.calendar.touch()
	assert_eq(stress.calendar.day, stress.config.exam_day)
	assert_true(stress.get_node("DoorLight").visible)
	stress.calendar.touch()
	assert_eq(stress.calendar.day, stress.config.exam_day, "time stands still")


func test_waiting_on_the_right_day_is_enough() -> void:
	var dorm: Node3D = await _open(DORM)
	var calendar: Node = dorm.get_node("Stress").calendar
	var player: CharacterBody3D = dorm.get_node("%Player")
	player.global_position = calendar.global_position + Vector3(0, -1.55, 1.6)
	player.global_rotation.y = 0.0
	while calendar.day != calendar.config.exam_day:
		calendar.touch()
	assert_true(calendar.running)
	await wait_process_frames(2)
	calendar.follow(player.get_node("Camera3D"), calendar.config.still_seconds)
	assert_false(calendar.running)


func test_torn_leaves_and_the_phone_lead_to_the_calendar() -> void:
	var dorm: Node3D = await _open(DORM)
	var stress: Node = dorm.get_node("Stress")
	var lead: Node = stress.get_node("Lead")
	assert_eq(lead._trail.size(), stress.config.trail.size())
	var last: Vector3 = lead._trail.back().global_position - stress.calendar.global_position
	assert_lt(Vector2(last.x, last.z).length(), 1.5)
	var day: int = stress.calendar.day
	dorm.get_node("%Player").set_physics_process(true)
	lead._process(stress.config.restless_seconds)
	assert_true(lead.get_node("Phone").visible)
	assert_eq(stress.calendar.day, day + 1, "it tears itself until somebody comes")
	stress.calendar.noticed = true
	lead._process(stress.config.restless_seconds)
	assert_eq(stress.calendar.day, day + 1)


func test_the_stairs_only_lead_to_the_study_hall_until_the_pillar_falls() -> void:
	var dorm: Node3D = await _open(DORM)
	var ways: Node = dorm.get_node("ClosedWays")
	assert_eq(ways._up.size(), 4, "four flights")
	var lift: Node3D = dorm.get_node("Block/WestNear")
	assert_true(lift._works(4))
	assert_false(lift._works(5), "a dead key")
	assert_false(lift._works(1))
	assert_eq(ways._down.size(), 4)
	assert_eq(ways._up[0].get_parent(), dorm.get_node("Block").levels[4])
	assert_eq(ways._down[0].get_parent(), dorm.get_node("Block").levels[2])
	GameState.finish_chapter(GameState.Chapter.STRESS)
	assert_eq(ways._down.size(), 4)
	GameState.confirm_pillar_fall(1)
	assert_eq(ways._down.size(), 0)
	assert_eq(ways.top, 2, "the next floors open with the traces")
	assert_true(lift._works(0))


func test_nothing_of_it_is_left_after_the_exam() -> void:
	GameState.chapter = GameState.Chapter.LONELINESS
	GameState.fallen_pillars = 1
	var stress: Node = (await _open(DORM)).get_node("Stress")
	assert_false(stress.calendar.running)
	assert_false(stress.note.visible)


func _seat(study: Node3D, number: int) -> Seat:
	var seating: Node = study.get_node("Seating")
	return seating.desks.get_child(seating.numbers.find(number)).get_node("Seat1")


func test_every_number_is_on_one_desk() -> void:
	var study: Node3D = await _open(STUDY)
	var numbers: Array[int] = study.get_node("Seating").numbers.duplicate()
	numbers.sort()
	assert_eq(numbers, range(1, 13) as Array[int])


func test_the_seats_open_the_door_only_in_order() -> void:
	var study: Node3D = await _open(STUDY)
	var seating: Node = study.get_node("Seating")
	var player: Node = study.get_node("%Player")
	assert_true(seating.door.locked)
	for number: int in [2, 6, 5]:
		player.sat_down.emit(_seat(study, number))
	assert_eq(seating.taken, 0, "a wrong seat starts over")
	for number: int in [2, 2, 6]:
		player.sat_down.emit(_seat(study, number))
	assert_eq(seating.taken, 2, "the same seat twice does no harm")
	assert_true(seating.door.locked)
	player.sat_down.emit(_seat(study, 12))
	assert_false(seating.door.locked)
	assert_true(seating.get_node("DoorLight").visible)
