extends GutTest

const SUBTITLES: PackedScene = preload("res://scenes/dialogue/subtitles.tscn")
const SubtitleLayer = preload("res://scripts/dialogue/subtitles.gd")


func test_inner_voice_sequence() -> void:
	var ui: SubtitleLayer = SUBTITLES.instantiate()
	add_child_autofree(ui)
	watch_signals(ui)
	var lines: Array[String] = []
	for index: int in range(3):
		await ui.advance()
		assert_true(ui.caption.visible)
		assert_false(ui.caption.text.is_empty())
		assert_false(lines.has(ui.caption.text))
		lines.append(ui.caption.text)
	await ui.advance()
	assert_false(ui.caption.visible)
	assert_signal_emitted(ui, "finished")
