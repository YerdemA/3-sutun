extends AudioStreamPlayer3D

## Child of the player. In the night there is sometimes one step more than the player took,
## just behind, and nobody to have made it.

@export var steps: Array[AudioStream] = []
## Only after a long walk without a stop, in metres, and not again for so many seconds.
@export var least_walk: float = 11.0
@export var rest_seconds: Vector2 = Vector2(70, 150)
@export var delay_seconds: float = 0.42
@export var behind: float = 3.2

var count: int = 0

var _walked: float = 0.0
var _rest: float = 25.0

@onready var _body: CharacterBody3D = get_parent()


func _physics_process(delta: float) -> void:
	if GameState.chapter not in [GameState.Chapter.STRESS, GameState.Chapter.LONELINESS]:
		return
	_rest -= delta
	var speed: float = Vector2(_body.velocity.x, _body.velocity.z).length()
	if speed > 0.4 and _body.seat == null:
		_walked += speed * delta
		return
	if _walked >= least_walk and _rest <= 0.0 and _body.is_physics_processing():
		_rest = randf_range(rest_seconds.x, rest_seconds.y)
		_follow()
	_walked = 0.0


func _follow() -> void:
	count += 1
	var back: Vector3 = _body.global_basis.z
	for step: int in mini(count, 2):
		await get_tree().create_timer(delay_seconds, false).timeout
		global_position = _body.global_position + back * (behind - step * 0.8)
		stream = steps.pick_random()
		pitch_scale = randf_range(0.8, 0.88)
		play()
