extends InteractiveBody

## A thing somebody left beside a door. It answers when it is touched, and the first time
## the character thinks about it.

## The floor it lies on. Its place in the scene is its place in the level.
@export var storey: int = 2
@export var sound: AudioStream

var player: CharacterBody3D
var touched: bool = false

var _voice: AudioStreamPlayer3D = AudioStreamPlayer3D.new()


func _ready() -> void:
	_voice.stream = sound
	_voice.unit_size = 2.5
	_voice.volume_db = -4.0
	add_child(_voice)
	interacted.connect(_on_touched)


func _on_touched(_actor: CharacterBody3D) -> void:
	_voice.pitch_scale = randf_range(0.97, 1.03)
	_voice.play()
	if not touched:
		touched = true
		player.get_node("InnerVoice").think("keep_%d" % storey)
