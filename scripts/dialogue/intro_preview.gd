extends Node

## Shows the three thoughts of the exam night one after the other.

const LINES: DialogueResource = preload("res://dialogue/intro.dialogue")

var _cue: String = "inner_voice"


func _ready() -> void:
	$PreviewTimer.timeout.connect(advance)
	advance()


func advance() -> void:
	var line: DialogueLine = await LINES.get_next_dialogue_line(_cue)
	if line == null:
		$PreviewTimer.stop()
		return
	_cue = line.next_id
	$Subtitles.say(line, $PreviewTimer.wait_time)
