class_name Subtitles
extends CanvasLayer

## What is said and thought, in a dark box at the lower edge: above it who speaks, below
## the words. The character is only ever heard whispering, right in the ear.
## A line without a recording gets a whisper nobody can make out.

const GROUP: StringName = &"subtitles"
## Whoever is in the middle of a conversation or a thought, pauses included.
const TALK: StringName = &"talk"
## Whatever has to be looked at now, right in the middle: the box makes room for it.
const SCENE: StringName = &"big_scene"
## The camera of the player.
const EYES: StringName = &"eyes"
const LetterEffect = preload("res://scripts/dialogue/letter_effect.gd")
const VoiceLook = preload("res://scripts/dialogue/voice_look.gd")
const VOICE: String = "res://assets/audio/vo/%s.ogg"
const TEXT: Resource = preload("res://data/subtitle_text.tres")
## Share of the width of the screen.
const WIDTH: float = 0.5
## In a big scene, where the box stands in the corner.
const ASIDE_WIDTH: float = 0.3
const SIDE: float = 34.0
## From the lower edge of the screen to the box.
const BOTTOM: float = 26.0
const FADE_IN_SECONDS: float = 0.18
const FADE_SECONDS: float = 0.5

## Keyed by the name in front of the line, "" for the thoughts of the player.
@export var looks: Dictionary[String, VoiceLook] = {}
@export var other_look: VoiceLook
@export var whispers: Array[AudioStream] = []
## Voices of the building. They give way to a talk instead of being one.
@export var from_afar: bool = false

var words: String = ""

var _left: float = 0.0
var _age: float = 0.0
var _clarity: float = 1.0
## Settled when a line begins, so that no box jumps while it is read.
var _is_aside: bool = false
var _effect: LetterEffect = LetterEffect.new()

@onready var box: PanelContainer = $Box
@onready var title: Label = $Box/Lines/Title
@onready var caption: RichTextLabel = $Box/Lines/Caption
@onready var _whisper: AudioStreamPlayer = $Whisper
@onready var _loudness: float = _whisper.volume_db


static func is_someone_speaking(tree: SceneTree) -> bool:
	for layer: Node in tree.get_nodes_in_group(GROUP):
		if (layer as Subtitles).box.visible:
			return true
	return false


## True while the building should not interrupt.
static func is_talk(tree: SceneTree) -> bool:
	if tree.get_first_node_in_group(TALK):
		return true
	for layer: Node in tree.get_nodes_in_group(GROUP):
		if (layer as Subtitles).box.visible and not (layer as Subtitles).from_afar:
			return true
	return false


## True while something plays that nobody should miss.
static func is_scene(tree: SceneTree) -> bool:
	return tree.get_first_node_in_group(SCENE) != null


## `seconds`, or longer if the recording of the line needs it.
static func duration(line: DialogueLine, seconds: float) -> float:
	var file: String = VOICE % line.static_id
	if not ResourceLoader.exists(file):
		return seconds
	return maxf(seconds, (load(file) as AudioStream).get_length() + FADE_SECONDS)


func _ready() -> void:
	add_to_group(GROUP)
	caption.install_effect(_effect)
	hush()


func _process(delta: float) -> void:
	_left -= delta
	_age += delta
	if _left <= 0.0:
		hush()
		return
	_effect.age += delta
	_place()
	var shown: float = clampf(_left / FADE_SECONDS, 0.0, 1.0)
	box.modulate.a = shown * clampf(_age / FADE_IN_SECONDS, 0.0, 1.0)
	_whisper.volume_db = _loudness + linear_to_db(maxf(shown, 0.001))


## A voice that is hardly heard has a low `clarity`, its words are paler.
func say(line: DialogueLine, seconds: float, clarity: float = 1.0) -> void:
	if line == null:
		return
	get_tree().call_group(GROUP, "hush")
	var look: VoiceLook = looks.get(line.character, other_look)
	words = line.text.to_upper() if look.is_loud else line.text
	_left = duration(line, seconds) if look.is_whispered else seconds
	_age = 0.0
	_clarity = clarity
	_is_aside = is_scene(get_tree())
	_effect.begin(look)
	title.text = TEXT.get_meta("title") % _name_of(line, look)
	caption.add_theme_font_size_override("normal_font_size", look.size)
	caption.add_theme_color_override("default_color", Color(look.color, clarity))
	caption.text = "[center][voice]%s[/voice][/center]" % [TEXT.get_meta("line") % words]
	box.modulate.a = 0.0
	box.show()
	_place()
	set_process(true)
	if look.is_whispered:
		_whisper_line(line)


func hush() -> void:
	box.hide()
	words = ""
	_whisper.stop()
	set_process(false)


func _whisper_line(line: DialogueLine) -> void:
	var file: String = VOICE % line.static_id
	_whisper.volume_db = _loudness
	_whisper.pitch_scale = 1.0
	if ResourceLoader.exists(file):
		_whisper.stream = load(file)
		_whisper.play()
	elif not whispers.is_empty():
		_whisper.stream = whispers.pick_random()
		_whisper.pitch_scale = randf_range(0.93, 1.05)
		_whisper.play(randf_range(0.0, 0.6))


func _name_of(line: DialogueLine, look: VoiceLook) -> String:
	if look.title:
		return TEXT.get_meta(look.title)
	return line.character if line.character else TEXT.get_meta("voice")


## The box is as high as its lines and stands in the middle, or in the corner of a scene.
func _place() -> void:
	var screen: Vector2 = _screen()
	var aside: bool = _is_aside
	box.size = Vector2(screen.x * (ASIDE_WIDTH if aside else WIDTH), 0.0)
	var left: float = SIDE if aside else (screen.x - box.size.x) / 2.0
	box.position = Vector2(left, screen.y - box.size.y - BOTTOM)


## A control only knows the viewport it is a child of, not the one it is drawn in.
func _screen() -> Vector2:
	var viewport: Viewport = custom_viewport as Viewport
	return (viewport if viewport else get_viewport()).get_visible_rect().size
