extends GutTest

const LINES: DialogueResource = preload("res://dialogue/loneliness.dialogue")


func _call() -> RollCall:
	var roll: RollCall = RollCall.new()
	roll.set_process(false)
	add_child_autofree(roll)
	roll.set_process(false)
	watch_signals(roll)
	return roll


func _read_to_last(roll: RollCall) -> void:
	for index: int in roll.config.name_count - 1:
		roll.advance(roll.config.silence_after_name)


func test_only_the_last_name_can_be_answered() -> void:
	var roll: RollCall = _call()
	assert_false(roll.answer())
	roll.begin()
	assert_false(roll.answer())
	_read_to_last(roll)
	assert_signal_emit_count(roll, "name_read", 4)
	assert_signal_emit_count(roll, "answer_expected", 1)
	assert_true(roll.answer())
	assert_false(roll.answer())
	assert_signal_emitted_with_parameters(roll, "voice_requested", [&"roll_call_answer"])
	roll.advance(roll.config.reply_delay)
	assert_signal_emitted_with_parameters(roll, "voice_requested", [&"roll_call_reply"])
	assert_signal_emit_count(roll, "answered", 1)


func test_unanswered_call_is_read_again() -> void:
	var roll: RollCall = _call()
	roll.begin()
	_read_to_last(roll)
	roll.advance(roll.config.answer_seconds)
	assert_signal_emit_count(roll, "unanswered", 1)
	assert_false(roll.answer())
	roll.advance(roll.config.repeat_delay)
	assert_signal_emit_count(roll, "name_read", 5)
	_read_to_last(roll)
	assert_true(roll.answer())


func test_whispers_get_clearer_nearby_and_never_repeat() -> void:
	var guide: WhisperGuide = WhisperGuide.new()
	guide.listener = Node3D.new()
	guide.source = Node3D.new()
	for node: Node in [guide.listener, guide.source, guide]:
		add_child_autofree(node)
	guide.set_process(false)
	assert_almost_eq(guide.clarity_at(500), guide.config.clarity_far, 0.001)
	assert_almost_eq(guide.clarity_at(0), guide.config.clarity_near, 0.001)
	assert_gt(guide.clarity_at(10), guide.clarity_at(20))
	var heard: Array[StringName] = []
	guide.whispered.connect(func(id: StringName, _clarity: float) -> void: heard.append(id))
	for index: int in 20:
		guide.advance(guide.config.whisper_gap_max)
	assert_eq(heard.size(), 20)
	for index: int in range(1, heard.size()):
		assert_ne(heard[index], heard[index - 1])


func test_mirror_lights_go_out_one_by_one_and_return() -> void:
	var mirror: MirrorGaze = MirrorGaze.new()
	add_child_autofree(mirror)
	mirror.look(true, mirror.config.look_grace * 0.9)
	assert_eq(mirror.lit, 4)
	mirror.look(true, mirror.config.look_grace * 0.1 + 0.01)
	assert_eq(mirror.lit, 3)
	mirror.look(true, mirror.config.seconds_per_light)
	assert_eq(mirror.lit, 2)
	mirror.look(true, 60)
	assert_eq(mirror.lit, 0)
	mirror.look(false, 0.1)
	assert_eq(mirror.lit, 4)


func test_every_line_exists_under_its_own_id() -> void:
	var ids: Array[StringName] = [
		&"whisper_market",
		&"roll_call_answer",
		&"roll_call_reply",
		&"market_announcement",
		&"rescue_heart",
	]
	var config: Resource = preload("res://data/loneliness_config.tres")
	ids.append_array(config.whisper_ids)
	for id: StringName in ids:
		var line: DialogueLine = await LINES.get_next_dialogue_line(String(id))
		assert_not_null(line, String(id))
		if line:
			assert_eq(line.static_id, String(id))
