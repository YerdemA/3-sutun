extends Node

## Child of the dorm. Gives every place its own echo: whatever is heard in the world goes
## through one bus, and its echo follows the floor the player stands on.

const GroundTable = preload("res://scripts/atmosphere/ground_table.gd")
const BUS: StringName = &"Place"

@export var table: GroundTable = preload("res://data/ground.tres")
@export var player: CharacterBody3D

## The echo of the place the player is in.
var place: StringName = &"outside"

var _echo: AudioEffectReverb


## The bus has to stand left of every bus that leads into it.
static func bus() -> int:
	var index: int = AudioServer.get_bus_index(BUS)
	if index < 0:
		AudioServer.add_bus(1)
		index = 1
		AudioServer.set_bus_name(index, BUS)
		var echo: AudioEffectReverb = AudioEffectReverb.new()
		echo.wet = 0.0
		echo.hipass = 0.12
		AudioServer.add_bus_effect(index, echo)
	return index


func _ready() -> void:
	_echo = AudioServer.get_bus_effect(bus(), 0) as AudioEffectReverb
	for sound: Node in get_parent().find_children("*", "AudioStreamPlayer3D", true, false):
		_lead(sound)
	player.get_node("Footsteps").bus = BUS
	get_tree().node_added.connect(_lead)


func _exit_tree() -> void:
	_echo.wet = 0.0


func _physics_process(delta: float) -> void:
	var ground: Node = player.get_node("Footsteps").ground
	if is_instance_valid(ground):
		var next: StringName = table.echo_of(ground)
		if table.looks.has(next):
			place = next
	_turn_to(table.looks[place], minf(delta / table.change_seconds, 1.0))


func _turn_to(look: Vector4, share: float) -> void:
	_echo.room_size = lerpf(_echo.room_size, look.x, share)
	_echo.damping = lerpf(_echo.damping, look.y, share)
	_echo.wet = lerpf(_echo.wet, look.z, share)
	# Moving this one clicks, so it only changes while the echo is hardly there.
	if not is_equal_approx(_echo.predelay_msec, look.w) and _echo.wet < 0.4:
		_echo.predelay_msec = look.w


## Sounds that already have a way of their own keep it.
func _lead(node: Node) -> void:
	var sound: AudioStreamPlayer3D = node as AudioStreamPlayer3D
	if sound and sound.bus == &"Master":
		sound.bus = BUS
