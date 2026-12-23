class_name Subtitles
extends CanvasLayer

## What is heard, written into the dark instead of on a bar. Every voice has its own look,
## and the words stand on the side the voice comes from.

const GROUP: StringName = &"subtitles"
## The camera of the player. The words may be drawn in another viewport.
const EYES: StringName = &"eyes"
const LetterEffect = preload("res://scripts/dialogue/letter_effect.gd")
const VoiceLook = preload("res://scripts/dialogue/voice_look.gd")
## How far the words move to the side, as a share of the width.
const SIDE: float = 0.27
## From the lower edge of the screen to the last line.
const BOTTOM: float = 60.0
const FADE_SECONDS: float = 0.6

## Keyed by the name in front of the line, "" for the thoughts of the player.
@export var looks: Dictionary[String, VoiceLook] = {}
@export var other_look: VoiceLook

var words: String = ""

var _source: Node3D
var _left: float = 0.0
var _clarity: float = 1.0
var _look: VoiceLook
var _effect: LetterEffect = LetterEffect.new()

@onready var caption: RichTextLabel = $Caption


static func is_someone_speaking(tree: SceneTree) -> bool:
	for layer: Node in tree.get_nodes_in_group(GROUP):
		if (layer as Subtitles).caption.visible:
			return true
	return false


func _ready() -> void:
	add_to_group(GROUP)
	caption.install_effect(_effect)
	hush()


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		hush()
		return
	_effect.age += delta
	caption.modulate.a = _clarity * clampf(_left / FADE_SECONDS, 0.0, 1.0)
	caption.position.x = lerpf(caption.position.x, _side_position(), 1.0 - exp(-4.0 * delta))


## `from` is where the voice comes from. Without it the words stand in the middle.
func say(line: DialogueLine, seconds: float, clarity: float = 1.0, from: Node3D = null) -> void:
	if line == null:
		return
	get_tree().call_group(GROUP, "hush")
	_look = looks.get(line.character, other_look)
	words = line.text.to_upper() if _look.is_loud else line.text
	_source = from
	_left = seconds
	_clarity = clarity
	_effect.begin(_look)
	caption.add_theme_font_size_override("normal_font_size", _look.size)
	caption.add_theme_color_override("default_color", _look.color)
	caption.text = "[center][voice]%s[/voice][/center]" % words
	caption.position = Vector2(_side_position(), _screen().y - caption.size.y - BOTTOM)
	caption.modulate.a = clarity
	caption.show()
	set_process(true)


func hush() -> void:
	caption.hide()
	words = ""
	set_process(false)


## A control only knows the viewport it is a child of, not the one it is drawn in.
func _screen() -> Vector2:
	var viewport: Viewport = custom_viewport as Viewport
	return (viewport if viewport else get_viewport()).get_visible_rect().size


func _side_position() -> float:
	var middle: float = (_screen().x - caption.size.x) / 2.0
	var camera: Camera3D = get_tree().get_first_node_in_group(EYES)
	if camera == null or not is_instance_valid(_source) or not _source.is_inside_tree():
		return middle
	var way: Vector3 = (
		camera.global_basis.inverse() * (_source.global_position - camera.global_position)
	)
	var flat: Vector2 = Vector2(way.x, way.z)
	if flat.length() < 0.3:
		return middle
	return middle + flat.normalized().x * _screen().x * SIDE
