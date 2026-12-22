extends CanvasLayer

signal finished

@export var dialogue: DialogueResource

var _cue: String = "inner_voice"
var _loading: bool = false

@onready var caption: Label = $Caption


func _ready() -> void:
	caption.hide()


func advance() -> void:
	if _loading:
		return
	_loading = true
	var line: DialogueLine = await dialogue.get_next_dialogue_line(_cue)
	_loading = false
	if line == null:
		caption.hide()
		caption.text = ""
		_cue = "inner_voice"
		finished.emit()
		return
	_cue = line.next_id
	caption.text = line.text
	caption.show()
