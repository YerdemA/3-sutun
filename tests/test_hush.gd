extends GutTest

const DORM: PackedScene = preload("res://scenes/room/dorm_room.tscn")
const HALL: PackedScene = preload("res://scenes/exam_hall/exam_hall.tscn")
const Hush = preload("res://scripts/atmosphere/hush.gd")
const FaultyLamps = preload("res://scripts/exam_hall/presentation/faulty_lamps.gd")
const GARDEN_GROUND: String = "Grounds/Garden/Ground"


func after_each() -> void:
	GameState.reset()


func test_the_building_is_silent_while_somebody_talks() -> void:
	var dorm: Node3D = add_child_autofree(DORM.instantiate())
	await wait_physics_frames(2)
	var hush: Hush = dorm.get_node("Hush")
	var bus: int = AudioServer.get_bus_index(Hush.BUS)
	assert_gt(bus, 0)
	for sound: AudioStreamPlayer3D in hush.sounds:
		assert_eq(sound.bus, Hush.BUS)
	assert_almost_eq(AudioServer.get_bus_volume_db(bus), 0.0, 0.01)
	var talker: Node = add_child_autofree(Node.new())
	talker.add_to_group(Subtitles.TALK)
	hush._process(hush.config.hush_seconds)
	assert_lt(AudioServer.get_bus_volume_db(bus), -60.0)
	# No whisper falls into the talk, and none comes right after it.
	var guide: WhisperGuide = dorm.get_node("Loneliness/WhisperGuide")
	guide.source = dorm
	watch_signals(guide)
	guide.advance(1000.0)
	talker.remove_from_group(Subtitles.TALK)
	guide.advance(1.0)
	assert_signal_not_emitted(guide, "whispered")
	guide.advance(1000.0)
	assert_signal_emitted(guide, "whispered")
	hush._process(hush.config.return_seconds)
	assert_almost_eq(AudioServer.get_bus_volume_db(bus), 0.0, 0.01)


func test_a_whisper_of_the_building_is_no_talk() -> void:
	var dorm: Node3D = add_child_autofree(DORM.instantiate())
	await wait_physics_frames(2)
	var line: DialogueLine = await (
		preload("res://dialogue/loneliness.dialogue").get_next_dialogue_line("whisper_anyone")
	)
	dorm.get_node("Loneliness/Subtitles").say(line, 2.0)
	assert_true(Subtitles.is_someone_speaking(get_tree()))
	assert_false(Subtitles.is_talk(get_tree()))


func test_the_snowy_ground_stays_out_of_the_cellar() -> void:
	var dorm: Node3D = add_child_autofree(DORM.instantiate())
	await wait_physics_frames(2)
	var block: Node3D = dorm.get_node("Block")
	var checked: int = 0
	for spot: Vector2 in [
		Vector2(12.9, -9.5),
		Vector2(-12.9, -9.5),
		Vector2(12.9, -5),
		Vector2(-10.5, -5),
		Vector2(9, -14),
		Vector2(-9, -14),
		Vector2(10.5, -20),
		Vector2(-10.5, -20),
	]:
		var floor_at: Vector3 = block.to_global(Vector3(spot.x, -3.5, spot.y))
		for part: MeshInstance3D in dorm.get_node(GARDEN_GROUND).find_children(
			"*", "MeshInstance3D", true, false
		):
			var inverse: Transform3D = part.global_transform.affine_inverse()
			var hit: Dictionary = part.mesh.generate_triangle_mesh().intersect_segment(
				inverse * floor_at, inverse * (floor_at + Vector3.UP * 3.0)
			)
			assert_eq(hit.size(), 0, "%s at %s" % [part.name, spot])
			checked += 1
	assert_gt(checked, 0)


func test_broken_lamps_go_out_and_come_back_until_it_is_calm() -> void:
	var hall: Node3D = add_child_autofree(HALL.instantiate())
	var lamps: FaultyLamps = hall.get_node("FaultyLamps")
	lamps.set_process(false)
	var light: OmniLight3D = hall.get_node("Hall/Lights/Light%d" % lamps.broken[0])
	var tube: MeshInstance3D = hall.get_node("Hall/Fixture%d" % lamps.broken[0]).find_child(
		"part_1", true, false
	)
	assert_eq(tube.material_override, lamps._tubes[light], "the tube goes dark too")
	assert_eq(lamps.level(hall.get_node("Hall/Lights/Light9")), 1.0, "works")
	assert_eq(lamps.level(hall.get_node("Hall/Lights/Light%d" % lamps.dead[0])), 0.0)
	var went_out: int = 0
	var was_dark: bool = false
	for i: int in 1200:
		lamps._process(0.05)
		var dark: bool = lamps._states[light] == FaultyLamps.State.DARK
		went_out += int(dark and not was_dark)
		was_dark = dark
	assert_gt(went_out, 1)
	lamps.is_calm = true
	for i: int in 200:
		lamps._process(0.05)
	for i: int in 400:
		lamps._process(0.05)
		assert_eq(lamps.level(light), 1.0)


func test_the_roll_call_waits_for_the_end_of_a_talk() -> void:
	GameState.chapter = GameState.Chapter.LONELINESS
	var dorm: Node3D = add_child_autofree(DORM.instantiate())
	await wait_physics_frames(6)
	var story: Node = dorm.get_node("Loneliness")
	var roll: RollCall = story.get_node("RollCall")
	roll.state = RollCall.State.PAUSED
	roll.set_process(true)
	add_to_group(Subtitles.TALK)
	story._process(0.1)
	remove_from_group(Subtitles.TALK)
	assert_false(roll.is_processing())


func test_defne_is_heard_while_the_building_is_silent() -> void:
	var dorm: Node3D = add_child_autofree(DORM.instantiate())
	await wait_physics_frames(2)
	var story: Node = dorm.get_node("Loneliness")
	story._on_rescue_started()
	assert_true(Subtitles.is_talk(get_tree()))
	assert_eq(story.get_node("Whisper").bus, &"Master")


func test_the_whole_building_stops_and_comes_back() -> void:
	var dorm: Node3D = add_child_autofree(DORM.instantiate())
	await wait_physics_frames(2)
	var hush: Hush = dorm.get_node("Hush")
	var hum: int = AudioServer.get_bus_index(Hush.HUM)
	assert_eq(dorm.get_node("Night/Tone").bus, Hush.HUM)
	get_tree().call_group(Hush.GROUP, "fall_silent", 5.0)
	hush._process(hush.config.hush_seconds)
	assert_lt(AudioServer.get_bus_volume_db(hum), -60.0)
	hush._process(5.0)
	hush._process(hush.config.return_seconds)
	assert_almost_eq(AudioServer.get_bus_volume_db(hum), 0.0, 0.01)


func test_nothing_is_heard_until_the_fourth_name_is_answered() -> void:
	GameState.chapter = GameState.Chapter.LONELINESS
	var dorm: Node3D = add_child_autofree(DORM.instantiate())
	await wait_physics_frames(6)
	var hush: Hush = dorm.get_node("Hush")
	var roll: RollCall = dorm.get_node("Loneliness/RollCall")
	roll.answer_expected.emit()
	hush._process(60.0)
	assert_eq(hush.hum_level, 0.0)
	roll.answered.emit()
	hush._process(hush.config.return_seconds)
	assert_eq(hush.hum_level, 1.0)
