extends GutTest

const ROOM: PackedScene = preload("res://scenes/room/dorm_room.tscn")

var room: Node3D
var night: Node3D
var story: Node3D
var player: CharacterBody3D


func after_each() -> void:
	GameState.reset()


func _open(chapter: GameState.Chapter) -> void:
	GameState.chapter = chapter
	GameState.fallen_pillars = chapter - 1
	room = add_child_autofree(ROOM.instantiate())
	night = room.get_node("Night")
	story = room.get_node("Loneliness")
	player = room.get_node("%Player")
	player.set_physics_process(false)
	await wait_physics_frames(2)
	story.set_process(false)
	night.set_process(false)


func _stand_in_corridor() -> void:
	# Looking along the corridor, as when walking.
	player.rotation.y = PI / 2
	player.global_position = night.corridors[2][5].global_position - Vector3(0, 2.75, 0)


func test_nothing_happens_before_the_second_chapter() -> void:
	await _open(GameState.Chapter.STRESS)
	_stand_in_corridor()
	story._process(1000.0)
	assert_eq(story._roll.state, RollCall.State.IDLE)
	assert_false(story._mirror.haunted)
	assert_false(story._guide.is_processing())


func test_roll_call_takes_the_lights_and_the_answer_returns_them() -> void:
	await _open(GameState.Chapter.LONELINESS)
	story._process(1000.0)
	assert_eq(story._roll.state, RollCall.State.IDLE, "not from inside the room")
	player.global_position = night.corridors[2][5].global_position + Vector3(0, -2.75, -2.2)
	story._process(1000.0)
	assert_eq(story._roll.state, RollCall.State.IDLE, "not from behind the door of the room")
	_stand_in_corridor()
	story._process(1000.0)
	var before: int = night.corridors[2].filter(night.is_lit).size()
	assert_gt(before, 2)
	var roll: RollCall = story._roll
	roll.set_process(false)
	assert_eq(roll.state, RollCall.State.READING)
	for i: int in roll.config.name_count - 1:
		roll.advance(roll.config.silence_after_name)
	assert_eq(night.corridors[2].filter(night.is_lit).size(), before - 3)
	assert_false(night.move_light(player.camera), "no swaps during the roll call")
	story._on_player_used(autofree(StaticBody3D.new()))
	assert_eq(roll.state, RollCall.State.WAITING, "a door is no answer")
	# Using nothing at all is the answer.
	player.camera.rotation = Vector3(PI / 3, 0, 0)
	player.interact()
	assert_eq(roll.state, RollCall.State.REPLYING)
	roll.advance(roll.config.reply_delay)
	assert_eq(night.corridors[2].filter(night.is_lit).size(), before)


func test_only_the_mirror_goes_dark() -> void:
	await _open(GameState.Chapter.LONELINESS)
	var mirror: Node3D = story._mirror
	var camera: Camera3D = player.camera
	camera.global_position = mirror.global_position + Vector3(0.1, 0.0, 1.2)
	camera.look_at(mirror.global_position)
	var real: OmniLight3D = room.get_node("Interior/Bathroom/BathLight")
	var energy: float = real.light_energy
	mirror.follow(camera, 60.0)
	assert_eq(mirror.gaze.lit, 0)
	assert_eq(mirror._lights, Vector4.ZERO)
	assert_eq(real.light_energy, energy)
	camera.rotate_y(PI / 2)
	mirror.follow(camera, 0.01)
	assert_eq(mirror._lights, Vector4.ONE)


func test_whispers_come_from_the_side_of_defne() -> void:
	await _open(GameState.Chapter.LONELINESS)
	for id: StringName in (
		story._guide.config.whisper_ids + [&"roll_call_answer", &"roll_call_reply"]
	):
		assert_not_null(story.voices.get(id), String(id))
	story._on_whispered(&"whisper_anyone", 0.5)
	var from: Vector3 = player.camera.global_position
	var heard: Vector3 = story._whisper.global_position - from
	var way: Vector3 = story._guide.source.global_position - from
	assert_almost_eq(heard.normalized().dot(way.normalized()), 1.0, 0.01)
	assert_lt(heard.length(), story._guide.config.whisper_reach + 0.01)


func test_an_ignored_roll_call_waits_for_the_corridor() -> void:
	await _open(GameState.Chapter.LONELINESS)
	_stand_in_corridor()
	story._process(1000.0)
	var roll: RollCall = story._roll
	for i: int in roll.config.name_count - 1:
		roll.advance(roll.config.silence_after_name)
	roll.advance(roll.config.answer_seconds)
	assert_eq(roll.state, RollCall.State.PAUSED)
	player.position = Vector3(0.4, 0.01, 0)
	story._process(0.1)
	assert_false(roll.is_processing())
	_stand_in_corridor()
	story._process(0.1)
	assert_true(roll.is_processing())


func test_the_market_yields_to_the_roll_call_and_takes_its_caption_along() -> void:
	await _open(GameState.Chapter.LONELINESS)
	for id: StringName in GameState.traces.config.all_ids().slice(0, 4):
		GameState.traces.collect(id)
	var market: Node3D = story._market
	var eyes: Vector3 = market.bends[0].global_position - Vector3(0, 1.2, 0)
	var caption: CanvasItem = story.get_node("Subtitles").caption
	story.set_process(false)
	market.follow(eyes, 0.1)
	await wait_process_frames(2)
	assert_true(caption.visible)
	story._roll.begin()
	assert_true(story._is_roll_heard())
	market.follow(eyes, 0.1, story._is_roll_heard())
	assert_false(market.speaker.playing)
	assert_false(caption.visible)


func test_the_floor_is_quiet_after_the_rescue() -> void:
	await _open(GameState.Chapter.LONELINESS)
	_stand_in_corridor()
	story._roll.begin()
	story._on_rescue_started()
	assert_eq(story._roll.state, RollCall.State.DONE)
	assert_false(story._is_roll_heard(), "not even the rest of a name")
	room.free()
	GameState.finish_chapter(GameState.Chapter.LONELINESS)
	await _open(GameState.Chapter.LONELINESS)
	_stand_in_corridor()
	story._process(1000.0)
	assert_eq(story._roll.state, RollCall.State.IDLE)
	assert_false(story._mirror.haunted)
	assert_false(story._guide.is_processing())
