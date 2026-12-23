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
	assert_true(ui.caption.visible)
	assert_string_contains(ui.caption.text, ui.words)
	assert_true(Subtitles.is_someone_speaking(get_tree()))
	await wait_seconds(0.5)
	assert_false(ui.caption.visible)
	assert_eq(ui.words, "")


func test_only_one_voice_stands_on_the_screen() -> void:
	var first: Subtitles = _open()
	var second: Subtitles = _open()
	first.say(await INTRO.get_next_dialogue_line("inner_voice"), 5.0)
	second.say(await DEFNE.get_next_dialogue_line("whisper_anyone"), 5.0)
	assert_false(first.caption.visible)
	assert_true(second.caption.visible)


func test_each_voice_has_its_own_look() -> void:
	var ui: Subtitles = _open()
	ui.say(await DEFNE.get_next_dialogue_line("whisper_anyone"), 5.0)
	var whisper: Color = ui.caption.get_theme_color("default_color")
	ui.say(await DEFNE.get_next_dialogue_line("market_announcement"), 5.0)
	assert_ne(ui.caption.get_theme_color("default_color"), whisper)
	assert_eq(ui.words, ui.words.to_upper(), "a loudspeaker")


func test_the_words_stand_where_the_voice_comes_from() -> void:
	var camera: Camera3D = Camera3D.new()
	add_child_autofree(camera)
	camera.add_to_group(Subtitles.EYES)
	var voice: Node3D = Node3D.new()
	add_child_autofree(voice)
	var ui: Subtitles = _open()
	voice.position = Vector3(-5, 0, -1)
	ui.say(await DEFNE.get_next_dialogue_line("whisper_anyone"), 5.0, 1.0, voice)
	var left: float = ui.caption.position.x
	voice.position.x = 5.0
	ui.say(await DEFNE.get_next_dialogue_line("whisper_anyone"), 5.0, 1.0, voice)
	assert_gt(ui.caption.position.x, left + 100.0)
