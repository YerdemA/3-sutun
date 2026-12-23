extends RichTextEffect

## Lets the letters appear one after the other and keeps them as restless as the voice.

const VoiceLook = preload("res://scripts/dialogue/voice_look.gd")
const APPEAR_SECONDS: float = 0.35
const SHIVERS_PER_SECOND: float = 9.0

var bbcode: String = "voice"
var age: float = 0.0

var _look: VoiceLook


func begin(look: VoiceLook) -> void:
	age = 0.0
	_look = look


func _process_custom_fx(letter: CharFXTransform) -> bool:
	if _look == null:
		return true
	var index: int = letter.range.x
	var since: float = age - index / _look.letters_per_second
	var shown: float = clampf(since / APPEAR_SECONDS, 0.0, 1.0)
	var tick: int = int(age * SHIVERS_PER_SECOND)
	letter.offset.y += (_noise(index, 0) - 0.5) * 2.0 * _look.unrest
	letter.offset += (
		Vector2(_noise(index, tick) - 0.5, _noise(tick, index) - 0.5) * 2.0 * _look.shiver
	)
	# Comes out of the dark from slightly below.
	letter.offset.y += (1.0 - shown) * 4.0
	if _look.gaps > 0.0 and _noise(index * 3, tick) < _look.gaps:
		shown *= 0.25
	letter.color.a *= shown
	return true


static func _noise(a: int, b: int) -> float:
	return fposmod(sin(a * 12.9898 + b * 78.233) * 43758.5453, 1.0)
