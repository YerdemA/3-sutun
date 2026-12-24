extends GutTest

const SCHOOL: PackedScene = preload("res://scenes/longing/school_chapter.tscn")
const PLAYER: PackedScene = preload("res://scenes/room/player.tscn")
const LongingConfig = preload("res://scripts/longing/longing_config.gd")
const Endless = preload("res://scripts/longing/endless_corridor.gd")
const LeaveHair = preload("res://scripts/longing/leave_hair.gd")
const MotherFigure = preload("res://scripts/longing/mother_figure.gd")
const PillarView = preload("res://scripts/exam_hall/presentation/pillar_view.gd")

var config: LongingConfig


func before_each() -> void:
	GameState.reset()
	GameState.chapter = GameState.Chapter.LONGING
	GameState.fallen_pillars = 2
	config = load("res://data/longing_config.tres").duplicate()
	config.film_seconds = [0.3, 0.3, 0.3] as Array[float]
	config.line_at = [0.0, 0.1, 0.1] as Array[float]
	for property: String in [
		"frozen_seconds",
		"board_seconds",
		"figure_delay",
		"figure_seconds",
		"figure_stays",
		"hair_step_seconds",
		"hair_rise_seconds",
		"hair_lift_seconds",
		"hair_look_seconds",
		"hair_lay_seconds",
		"lamp_gap"
	]:
		config.set(property, 0.05)


func after_each() -> void:
	GameState.reset()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func test_memories_only_count_in_order_and_are_saved() -> void:
	GameState.see_memory(2)
	assert_eq(GameState.memories_seen, 0)
	GameState.hear_call()
	assert_false(GameState.mother_called)
	for index: int in [1, 2, 3]:
		GameState.see_memory(index)
	GameState.hear_call()
	var data: Dictionary = GameState.to_save()
	GameState.reset()
	assert_eq(GameState.memories_seen, 0)
	assert_true(GameState.from_save(data))
	assert_eq(GameState.memories_seen, 3)
	assert_true(GameState.mother_called)
	data.erase("memories_seen")
	assert_true(GameState.from_save(data), "older saves still load")
	assert_false(GameState.mother_called)


func test_lines_and_voices_exist() -> void:
	var lines: DialogueResource = load("res://dialogue/longing.dialogue")
	for id: String in ["memory_table", "memory_window", "mother_call"]:
		assert_not_null(await lines.get_next_dialogue_line(id), id)
		assert_true(ResourceLoader.exists("res://assets/audio/vo/%s.ogg" % id), id)


func test_the_mother_has_no_face() -> void:
	for path: String in ["mother", "memory_crib", "memory_table", "memory_window"]:
		var model: Node = autofree(load("res://assets/models/%s.glb" % path).instantiate())
		for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			for surface: int in part.mesh.get_surface_count():
				var paint: String = part.mesh.surface_get_material(surface).resource_name
				assert_false(paint in ["lip", "eye", "mouth"], path)


func test_boards_play_in_order_until_she_calls() -> void:
	var chapter: Node3D = add_child_autofree(SCHOOL.instantiate())
	var story: Node = chapter.get_node("SchoolStory")
	var player: CharacterBody3D = chapter.get_node("%Player")
	var school: Node3D = chapter.get_node("School")
	story.config = config
	for board: Node3D in story.boards:
		board.config = config
		board.film.config = config
	player.set_physics_process(false)
	assert_true(story.exit.locked)
	for index: int in [1, 2, 3]:
		var room: Node3D = school.get_node("Classroom%d" % index)
		assert_false(room.get_node("Door").locked)
		if index < 3:
			assert_true(school.get_node("Classroom%d/Door" % (index + 1)).locked)
		assert_false(story.boards[index - 1].running)
		player.global_position = room.global_position + Vector3(0, 0.02, 0.5)
		await wait_physics_frames(2)
		await wait_process_frames(3)
		assert_true(story.boards[index - 1].running or GameState.memories_seen == index)
		await wait_seconds(0.7)
		assert_eq(GameState.memories_seen, index)
	await wait_seconds(0.6)
	assert_true(GameState.mother_called)
	assert_false(story.exit.locked)
	assert_eq(story.figure.presence, 0.0)


func test_a_film_does_not_start_through_the_wall() -> void:
	var chapter: Node3D = add_child_autofree(SCHOOL.instantiate())
	var story: Node = chapter.get_node("SchoolStory")
	var player: CharacterBody3D = chapter.get_node("%Player")
	player.set_physics_process(false)
	var screen: Vector3 = story.boards[0].global_position
	player.global_position = Vector3(0.9, 0.02, screen.z)
	await wait_physics_frames(4)
	assert_lt(player.global_position.distance_to(screen), config.board_reach)
	assert_false(story.boards[0].running)


func _segment(part_name: String) -> Node3D:
	var part: Node3D = Node3D.new()
	part.name = part_name
	var lamps: Node3D = Node3D.new()
	lamps.name = "Lamps"
	var lamp: OmniLight3D = OmniLight3D.new()
	lamps.add_child(lamp)
	part.add_child(lamps)
	if part_name == "Bed":
		var spot: Marker3D = Marker3D.new()
		spot.name = "HairSpot"
		spot.position = Vector3(0, 0.5, -3)
		part.add_child(spot)
	if part_name == "End":
		var view: Node3D = Node3D.new()
		view.set_script(PillarView)
		view.final_door = true
		part.add_child(view)
	return part


## The walls do not matter here, so plain nodes stand in for the segments.
func _corridor() -> Endless:
	var corridor: Node3D = Node3D.new()
	corridor.set_script(Endless)
	var templates: Node3D = Node3D.new()
	corridor.add_child(templates)
	for part_name: String in [
		"Full", "Sparse", "Bare", "Traces1", "Traces2", "Traces3", "Remains", "Bed", "End"
	]:
		templates.add_child(_segment(part_name))
	var door: Node3D = load("res://scenes/room/hinged_door.tscn").instantiate()
	door.set_script(InteractiveDoor)
	corridor.add_child(door)
	var player: CharacterBody3D = PLAYER.instantiate()
	corridor.add_child(player)
	var figure: Node3D = load("res://assets/models/mother.glb").instantiate()
	figure.set_script(MotherFigure)
	corridor.add_child(figure)
	var hair: Node3D = Node3D.new()
	hair.set_script(LeaveHair)
	hair.hands = load("res://assets/models/arm_hair.glb").instantiate()
	hair.add_child(hair.hands)
	var wallet: Node3D = load("res://assets/models/open_wallet.glb").instantiate()
	wallet.name = "Wallet"
	hair.hands.add_child(wallet)
	hair.let_go = AudioStreamPlayer.new()
	hair.add_child(hair.let_go)
	hair.cloth = AudioStreamPlayer.new()
	hair.add_child(hair.cloth)
	hair.config = config
	corridor.add_child(hair)
	corridor.config = config
	corridor.templates = templates
	corridor.door = door
	corridor.player = player
	corridor.figure = figure
	corridor.hair = hair
	add_child_autofree(corridor)
	player.set_physics_process(false)
	return corridor


func _walk(corridor: Endless, meters: float) -> void:
	corridor.player.global_position = Vector3(0, 0, -meters)
	await wait_physics_frames(3)


func test_she_stays_ahead_and_the_light_goes() -> void:
	var corridor: Endless = _corridor()
	await _walk(corridor, 2)
	assert_almost_eq(corridor.figure.position.z, -2 - config.figure_ahead, 0.1)
	await _walk(corridor, 40)
	assert_almost_eq(corridor.figure.position.z, -40 - config.figure_ahead, 0.1)
	await _walk(corridor, 30)
	assert_almost_eq(corridor.figure.position.z, -40 - config.figure_ahead, 0.1, "never nearer")
	assert_gt(corridor.light_at(1), corridor.light_at(8))
	assert_null(corridor.segment(0), "what lies behind is taken away")


func test_the_door_only_closes_unseen_and_stays_shut() -> void:
	var corridor: Endless = _corridor()
	corridor.door.set_open(true)
	await _walk(corridor, config.door_closes_at - 3)
	assert_false(corridor.door.locked)
	corridor.player.rotation.y = PI
	await _walk(corridor, config.door_closes_at + 3)
	assert_false(corridor.door.locked, "not before the eyes of the player")
	corridor.player.rotation.y = 0
	await _walk(corridor, config.door_closes_at + 3)
	assert_true(corridor.door.locked)


func test_the_corridor_goes_on_past_the_bed() -> void:
	var corridor: Endless = _corridor()
	var bed: int = config.order.size() - 1
	assert_eq(corridor.kind(bed), &"Bed")
	assert_eq(corridor.kind(bed + 1), &"Bare")
	assert_eq(corridor.kind(bed + config.bed_every), &"Bed")


func test_the_bed_comes_back_until_somebody_stops() -> void:
	var corridor: Endless = _corridor()
	var beds: Array[int] = []
	for index: int in 40:
		if corridor.kind(index) == &"Bed":
			beds.append(index)
			assert_gte(corridor.light_at(index), config.bed_light)
	assert_lt(beds[0], 8, "the first one is not far")
	assert_lt(config.order.find(&"Remains"), beds[0], "nobody can miss the oldest loss")
	for i: int in range(1, beds.size()):
		assert_eq(beds[i] - beds[i - 1], config.bed_every)
	watch_signals(corridor)
	for index: int in 3:
		await _walk(corridor, (beds[index] + 1.5) * config.segment_length)
	await _walk(corridor, beds[1] * config.segment_length)
	await _walk(corridor, (beds[2] + 1.5) * config.segment_length)
	assert_signal_emit_count(corridor, "bed_passed", 3, "going back does not count")
	corridor.deepest = (beds[3] + 0.3) * config.segment_length - config.figure_ahead
	await _walk(corridor, corridor.deepest)
	var spot: Vector3 = corridor.segment(beds[3]).get_node("HairSpot").global_position
	var way: Vector3 = (spot - corridor.figure.global_position) * Vector3(1, 0, 1)
	assert_gt(corridor.figure.global_basis.z.dot(way.normalized()), 0.95, "she looks at the bed")
	var line: DialogueResource = load("res://dialogue/findings.dialogue")
	for times: int in [2, 3, 5]:
		assert_has(line.get_cues(), "bed_passed_%d" % times)


func test_leaving_the_hair_ends_the_corridor() -> void:
	var corridor: Endless = _corridor()
	var bed: int = config.order.size() - 1
	await _walk(corridor, bed * config.segment_length + 1.5)
	var spot: Marker3D = corridor.segment(bed).get_node("HairSpot")
	spot.get_child(0).interact(corridor.player)
	assert_eq(corridor.state, Endless.State.GIVING)
	await wait_for_signal(corridor.hair_given, 8.0)
	assert_eq(corridor.state, Endless.State.GIVEN)
	assert_eq(GameState.pending_pillar, 0, "she is still there")
	assert_eq(spot.get_child_count(), 2, "the hair stays on the bed")
	corridor.player.global_position = corridor.figure.global_position + Vector3(0, 0, 1.5)
	await wait_physics_frames(3)
	assert_eq(corridor.state, Endless.State.OPEN)
	assert_eq(GameState.pending_pillar, 0, "a save here still leads back to the storage")
	await wait_seconds(0.8)
	assert_eq(corridor.figure.presence, 0.0)
	assert_eq(corridor.kind(bed + config.end_after_bed), &"End")
	assert_null(corridor.segment(bed + config.end_after_bed + 1), "nothing behind the glass")
	var lamp: Light3D = corridor.segment(bed + 1).get_node("Lamps").get_child(0)
	assert_almost_eq(lamp.light_energy, config.lamp_energy, 0.01, "the light is back")
	if lamp is OmniLight3D:
		assert_almost_eq(lamp.get("omni_range"), lamp.get_meta(&"reach"), 0.01)
	var way_out: Node3D = corridor.segment(bed + config.end_after_bed)
	await _walk(corridor, 6)
	await _walk(corridor, bed * config.segment_length)
	assert_same(corridor.segment(bed + config.end_after_bed), way_out, "the way out stays")
	assert_eq(spot.get_child_count(), 2, "and so does the hair")
	corridor._on_pillar_fallen(3)
	assert_true(way_out.get_child(-1) is InteractiveBody)
	assert_eq(GameState.chapter, GameState.Chapter.ENDING)


func _dorm() -> Node3D:
	var dorm: Node3D = load("res://scenes/room/dorm_room.tscn").instantiate()
	add_child_autofree(dorm)
	dorm.get_node("%Player").set_physics_process(false)
	await wait_physics_frames(3)
	return dorm


func test_the_lullaby_leads_up_from_door_to_door() -> void:
	var dorm: Node3D = await _dorm()
	var story: Node = dorm.get_node("Longing")
	var ways: Node = dorm.get_node("ClosedWays")
	assert_true(story.get_node("DoorLight").visible)
	assert_true(story.get_node("DoorLight/Lullaby").playing)
	assert_true(story._storage_door().locked)
	for index: int in [1, 2, 3]:
		assert_eq(ways.top, int(story.config.class_doors[index - 1].y))
		var passage: Passage = story.get_node("Way").get_children().back()
		assert_same(passage.near_door, story.class_doors[index - 1])
		assert_same(
			passage.far_door,
			story.get_node("Way").school.get_node("School/Classroom%d/Door" % index)
		)
		var door: Vector3 = passage.near_door.closed_transform() * Vector3(0.5, 1.2, 0)
		assert_lt(story.get_node("DoorLight/Lullaby").global_position.distance_to(door), 1.6)
		GameState.see_memory(index)
		if index == 3:
			GameState.hear_call()
		story.get_node("Way").story.went_on.emit()
		assert_true(passage.done)
		assert_false(passage.finished, "the way back stays open")
		passage.finish()
		await wait_physics_frames(2)
	assert_false(story._storage_door().locked)
	assert_eq(ways.top, ways.OPEN)
	var last: Passage = story.get_node("Way").get_children().back()
	assert_same(last.near_door, story._storage_door())


func test_an_open_door_closes_before_the_light_comes() -> void:
	GameState.chapter = GameState.Chapter.LONELINESS
	GameState.fallen_pillars = 1
	var dorm: Node3D = await _dorm()
	var story: Node = dorm.get_node("Longing")
	var door: Node3D = story.class_doors[0]
	var shut: Transform3D = door.global_transform
	door.set_ajar(30.0)
	GameState.finish_chapter(GameState.Chapter.LONELINESS)
	GameState.confirm_pillar_fall(2)
	assert_true(story.get_node("DoorLight").visible)
	await wait_seconds(0.8)
	assert_true(door.global_transform.is_equal_approx(shut))


func test_the_corridor_waits_for_the_player() -> void:
	for index: int in [1, 2, 3]:
		GameState.see_memory(index)
	GameState.hear_call()
	var dorm: Node3D = await _dorm()
	var player: Node3D = dorm.get_node("%Player")
	var way: Node = dorm.get_node("Longing/Way")
	var passage: Passage = way.get_children().back()
	assert_eq(way.corridor.endless.deepest, 0.0)
	passage.near_door.toggle()
	for depth: float in [0.6, 0.2, -0.05]:
		player.global_position = passage._near * Vector3(0.0, 0.01, depth)
		player.global_rotation.y = passage._near.basis.get_euler().y
		await wait_physics_frames(2)
	assert_true(passage.inside)
	assert_true(way.corridor.endless.is_physics_processing())
	assert_almost_eq(way.corridor.endless.deepest, 0.05, 0.1)


func test_other_chapters_keep_both_ways_shut() -> void:
	GameState.chapter = GameState.Chapter.LONELINESS
	GameState.fallen_pillars = 1
	var dorm: Node3D = await _dorm()
	var story: Node = dorm.get_node("Longing")
	assert_false(story.get_node("DoorLight").visible)
	assert_true(story._storage_door().locked)


func test_the_corridor_chapter_starts_with_an_open_door() -> void:
	var chapter: Node3D = load("res://scenes/longing/corridor_chapter.tscn").instantiate()
	add_child_autofree(chapter)
	await wait_physics_frames(3)
	var endless: Endless = chapter.get_node("Endless")
	assert_false(endless.door.locked)
	assert_true(endless.door._opening)
	for index: int in config.segments_ahead:
		assert_not_null(endless.segment(index).get_node_or_null("Lamps"), "segment %d" % index)
	var names: Array[StringName] = config.order.duplicate()
	names.append(&"End")
	for part_name: StringName in names:
		assert_true(endless.templates.has_node(NodePath(part_name)), part_name)
