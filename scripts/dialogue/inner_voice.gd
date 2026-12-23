extends Node

## The thoughts of the player about what is found, one after the other. A thought waits
## until everybody else has finished speaking.

const LINES: DialogueResource = preload("res://dialogue/findings.dialogue")
const VOICE: String = "res://assets/audio/vo/%s.ogg"

@export var seconds_per_letter: float = 0.055
@export var least_seconds: float = 2.4
@export var pause_seconds: float = 0.7

var _waiting: Array[String] = []
var _busy: bool = false


## The world around the player is drawn small and coarse, the words are not.
func _enter_tree() -> void:
	$Subtitles.custom_viewport = get_tree().root


func _ready() -> void:
	GameState.item_kept.connect(_on_item_kept)
	GameState.traces.trace_found.connect(_on_trace_found)


## Every thought comes once, unknown ones are passed over.
func think(id: String) -> void:
	if id in LINES.get_cues():
		_waiting.append(id)
		if not _busy:
			_speak()


func _on_item_kept(id: StringName, _is_seen: bool) -> void:
	think(id)


## Writing on a wall is no thing to keep.
func _on_trace_found(id: StringName, _total: int) -> void:
	if id in GameState.traces.config.writing_ids:
		think(id)


func _speak() -> void:
	_busy = true
	while not _waiting.is_empty():
		var cue: String = _waiting.pop_front()
		await _pause(pause_seconds)
		while true:
			var line: DialogueLine = await LINES.get_next_dialogue_line(cue)
			if line == null:
				break
			while Subtitles.is_someone_speaking(get_tree()):
				await _pause(0.2)
			var seconds: float = maxf(line.text.length() * seconds_per_letter, least_seconds)
			var voice: String = VOICE % line.static_id
			if ResourceLoader.exists(voice):
				$Voice.stream = load(voice)
				$Voice.play()
				seconds = maxf(seconds, $Voice.stream.get_length() + 0.4)
			$Subtitles.say(line, seconds)
			await _pause(seconds + pause_seconds * 0.5)
			cue = line.next_id
	_busy = false


func _pause(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout
