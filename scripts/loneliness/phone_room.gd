extends Node3D

## Child of a room on floor 5. A phone rings on the desk of an empty bed. Whoever answers
## hears Defne telling her mother that she is fine, and then a door opens.

signal answered

const HingedDoor = preload("res://scripts/room/hinged_door.gd")
const LINES: DialogueResource = preload("res://dialogue/loneliness.dialogue")
const VOICE: String = "res://assets/audio/vo/%s.ogg"
const DARK: Color = Color(0.02, 0.025, 0.03)
const AWAKE: Color = Color(0.5, 0.68, 0.9)

@export var ajar_degrees: float = 22.0
@export var glow: float = 0.7
@export var bath_energy: float = 0.8
@export var line_seconds: float = 3.4
@export var gap_seconds: float = 1.1

var player: CharacterBody3D
## The scarf hangs behind this one.
var bath_door: HingedDoor

@onready var phone: InteractiveBody = $Phone
@onready var _glow: OmniLight3D = $Phone/Glow
@onready var _screen: StandardMaterial3D = $Phone/Screen.material_override


func _ready() -> void:
	(($Phone/Ring as AudioStreamPlayer3D).stream as AudioStreamOggVorbis).loop = true
	phone.interacted.connect(_on_answered, CONNECT_ONE_SHOT)


## `is_over`: the call was taken in an earlier game.
func begin(actor: CharacterBody3D, is_over: bool) -> void:
	player = actor
	bath_door = get_parent().get_node("BathDoor")
	var front: HingedDoor = get_parent().get_node("HallDoor")
	front.set_ajar(ajar_degrees)
	_set_awake(not is_over)
	if is_over:
		phone.queue_free()
		_light_bath()
		return
	bath_door.locked = true
	$Phone/Ring.play()


## The scarf hangs in a light that has been on for days.
func _light_bath() -> void:
	var lamp: OmniLight3D = get_parent().get_node("Contents/BathLight")
	lamp.light_energy = bath_energy
	lamp.show()


func _set_awake(awake: bool) -> void:
	_glow.light_energy = glow if awake else 0.0
	_screen.albedo_color = AWAKE if awake else DARK


func _on_answered(_actor: CharacterBody3D) -> void:
	$Phone/Shape.set_deferred("disabled", true)
	$Phone/Ring.stop()
	add_to_group(Subtitles.TALK)
	var cue: String = "phone_home"
	while true:
		var line: DialogueLine = await LINES.get_next_dialogue_line(cue)
		if line == null:
			break
		await _pause(gap_seconds)
		var seconds: float = line_seconds
		var file: String = VOICE % line.static_id
		if ResourceLoader.exists(file):
			$Phone/Voice.stream = load(file)
			$Phone/Voice.play()
			seconds = maxf(seconds, $Phone/Voice.stream.get_length() + 0.3)
		$Subtitles.say(line, seconds)
		await _pause(seconds)
		cue = line.next_id
	await _pause(gap_seconds * 2.0)
	_set_awake(false)
	await _pause(gap_seconds)
	$Creak.global_position = bath_door.global_position
	$Creak.play()
	_light_bath()
	bath_door.locked = false
	bath_door.swing_seconds *= 4.0
	bath_door.set_open(true)
	answered.emit()
	remove_from_group(Subtitles.TALK)
	player.get_node("InnerVoice").think("phone_home")


func _pause(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout
