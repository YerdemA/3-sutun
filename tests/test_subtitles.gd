extends GutTest

const SUBTITLES: PackedScene = preload("res://scenes/dialogue/subtitles.tscn")
const INTRO: DialogueResource = preload("res://dialogue/intro.dialogue")
const DEFNE: DialogueResource = preload("res://dialogue/loneliness.dialogue")


func _open() -> Subtitles:
	var ui: Subtitles = SUBTITLES.instantiate()
	add_child_autofree(ui)
	return ui


func test_a_line_goes_by_itself() -> void:
	var ui: Subtitles = _open()
	assert_false(Subtitles.is_someone_speaking(get_tree()))
	ui.say(await INTRO.get_next_dialogue_line("inner_voice"), 0.3)
	assert_true(ui.box.visible)
	assert_string_contains(ui.caption.text, ui.words)
	assert_true(Subtitles.is_someone_speaking(get_tree()))
	await wait_seconds(0.5)
	assert_false(ui.box.visible)
	assert_eq(ui.words, "")


func test_only_one_voice_stands_on_the_screen() -> void:
	var first: Subtitles = _open()
	var second: Subtitles = _open()
	first.say(await INTRO.get_next_dialogue_line("inner_voice"), 5.0)
	second.say(await DEFNE.get_next_dialogue_line("whisper_anyone"), 5.0)
	assert_false(first.box.visible)
	assert_true(second.box.visible)


func test_the_box_says_who_speaks() -> void:
	var ui: Subtitles = _open()
	ui.say(await INTRO.get_next_dialogue_line("inner_voice"), 5.0)
	var own: String = ui.title.text
	assert_string_contains(own, Subtitles.TEXT.get_meta("thought"))
	ui.say(await DEFNE.get_next_dialogue_line("market_announcement"), 5.0)
	assert_ne(ui.title.text, own)
	assert_eq(ui.words, ui.words.to_upper(), "a loudspeaker")


func test_only_the_thoughts_are_whispered() -> void:
	var ui: Subtitles = _open()
	var whisper: AudioStreamPlayer = ui.get_node("Whisper")
	ui.say(await INTRO.get_next_dialogue_line("inner_voice"), 5.0)
	assert_true(whisper.playing)
	ui.say(await DEFNE.get_next_dialogue_line("whisper_anyone"), 5.0)
	assert_false(whisper.playing)


func test_the_box_stays_low_and_in_the_middle() -> void:
	var ui: Subtitles = _open()
	ui.say(await INTRO.get_next_dialogue_line("inner_voice"), 5.0)
	await wait_process_frames(3)
	var screen: Vector2 = ui.get_viewport().get_visible_rect().size
	assert_almost_eq(ui.box.get_rect().get_center().x, screen.x / 2.0, 1.0)
	assert_gt(ui.box.position.y, screen.y * 0.6)
	assert_lt(ui.box.get_rect().end.y, screen.y)


func test_the_box_makes_room_for_a_big_scene() -> void:
	var ui: Subtitles = _open()
	add_to_group(Subtitles.SCENE)
	ui.say(await DEFNE.get_next_dialogue_line("rescue_heart"), 5.0)
	remove_from_group(Subtitles.SCENE)
	await wait_process_frames(3)
	var screen: Vector2 = ui.get_viewport().get_visible_rect().size
	assert_lt(ui.box.get_rect().end.x, screen.x * 0.36, "the middle stays free")
	assert_lt(ui.box.get_rect().end.y, screen.y)


func test_old_thoughts_are_let_go_after_a_big_scene() -> void:
	var player: Node = add_child_autofree(preload("res://scenes/room/player.tscn").instantiate())
	var voice: Node = player.get_node("InnerVoice")
	voice.pause_seconds = 0.05
	voice.stale_seconds = 0.4
	add_to_group(Subtitles.SCENE)
	voice.think("note")
	await wait_seconds(0.7)
	assert_false(Subtitles.is_someone_speaking(get_tree()), "nobody thinks into the scene")
	remove_from_group(Subtitles.SCENE)
	await wait_seconds(0.5)
	assert_false(Subtitles.is_someone_speaking(get_tree()), "too late for this one")
	voice.think("note")
	await wait_seconds(0.4)
	assert_true(Subtitles.is_someone_speaking(get_tree()))
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func test_a_recorded_line_of_the_character_is_whispered_word_for_word() -> void:
	var ui: Subtitles = _open()
	var line: DialogueLine = await DEFNE.get_next_dialogue_line("roll_call_answer")
	ui.say(line, 0.1)
	var whisper: AudioStreamPlayer = ui.get_node("Whisper")
	assert_eq(whisper.stream.resource_path, Subtitles.VOICE % "roll_call_answer")
	assert_gt(ui._left, whisper.stream.get_length(), "the words stay until they are said")
