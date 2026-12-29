extends Node

## The thoughts of the player about what is found, one after the other. A thought waits
## until everybody else has finished speaking and nothing big is happening. One that had to
## wait too long is never spoken, it belongs to something long past.

const LINES: DialogueResource = preload("res://dialogue/findings.dialogue")

@export var seconds_per_letter: float = 0.055
@export var least_seconds: float = 2.4
@export var pause_seconds: float = 0.7

## A thought older than this is let go.
@export var stale_seconds: float = 20.0

## Each with the time it came up.
var _waiting: Array[Array] = []
var _clock: float = 0.0
var _busy: bool = false


## The world around the player is drawn small and coarse, the words are not.
func _enter_tree() -> void:
	$Subtitles.custom_viewport = get_tree().root


func _ready() -> void:
	GameState.item_kept.connect(_on_item_kept)
	GameState.traces.trace_found.connect(_on_trace_found)


func _process(delta: float) -> void:
	_clock += delta


## Every thought comes once, unknown ones are passed over.
func think(id: String) -> void:
	if id in LINES.get_cues():
		_waiting.append([id, _clock])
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
		var next: Array = _waiting.pop_front()
		var cue: String = next[0]
		await _pause(pause_seconds)
		await _wait_for_silence()
		if _clock - next[1] > stale_seconds:
			continue
		while true:
			var line: DialogueLine = await LINES.get_next_dialogue_line(cue)
			if line == null:
				break
			if Subtitles.is_scene(get_tree()):
				remove_from_group(Subtitles.TALK)
			await _wait_for_silence()
			add_to_group(Subtitles.TALK)
			var reading: float = line.text.length() * seconds_per_letter
			var seconds: float = Subtitles.duration(line, maxf(reading, least_seconds))
			$Subtitles.say(line, seconds)
			await _pause(seconds + pause_seconds * 0.5)
			cue = line.next_id
		remove_from_group(Subtitles.TALK)
	_busy = false


func _wait_for_silence() -> void:
	while Subtitles.is_someone_speaking(get_tree()) or Subtitles.is_scene(get_tree()):
		await _pause(0.2)


func _pause(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout
