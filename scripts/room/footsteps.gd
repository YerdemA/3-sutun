extends AudioStreamPlayer

## Child of the player. Plays one step for every stride walked on the floor.

@export var steps: Array[AudioStream] = []
@export var stride: float = 1.35

var _walked: float = 0.0
var _last: int = -1

@onready var _body: CharacterBody3D = get_parent()


func _physics_process(delta: float) -> void:
	var speed: float = Vector2(_body.get_real_velocity().x, _body.get_real_velocity().z).length()
	if _body.seat or speed < 0.4 or not _body.is_on_floor():
		# The first step after standing still comes early.
		_walked = stride * 0.6
		return
	_walked += speed * delta
	if _walked >= stride:
		_walked = 0.0
		_step()


func _step() -> void:
	if steps.is_empty():
		return
	var next: int = randi() % steps.size()
	if next == _last:
		next = (next + 1) % steps.size()
	_last = next
	stream = steps[next]
	pitch_scale = randf_range(0.94, 1.05)
	play()
