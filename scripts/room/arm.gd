extends Node3D

## The player's right arm. Reaches for the used object and goes back out of view.
## Only for show: the object has already reacted when the hand arrives.

## Only the eyes of the player see the arm, mirrors leave this layer out.
const LAYER: int = 1 << 9
const REST: Vector3 = Vector3(0.3, -0.5, -0.05)
const SHOULDER: Vector3 = Vector3(0.24, -0.34, 0.2)

@export var reach_seconds: float = 0.13
@export var write_seconds: float = 0.32
@export var return_seconds: float = 0.3
## Half size of the loop the pencil draws around an answer.
@export var loop_size: Vector2 = Vector2(0.026, 0.0115)

var _target: Node3D
var _pose: Node3D
var _motion: Tween


func _ready() -> void:
	top_level = true
	hide()
	for part: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		part.layers = LAYER


## `hand` is "press" or "write".
func use(target: Node3D, hand: String) -> void:
	if _motion:
		_motion.kill()
	_target = target
	for pose: Node3D in get_children():
		pose.visible = pose.name.to_lower() == hand
		if pose.visible:
			_pose = pose
	show()
	_motion = create_tween()
	_motion.tween_method(_move, 0.0, 1.0, reach_seconds).set_ease(Tween.EASE_OUT)
	if hand == "write":
		_motion.tween_method(_draw_loop, 0.0, 1.0, write_seconds)
	else:
		_motion.tween_interval(0.09)
	_motion.tween_method(_move, 1.0, 0.0, return_seconds).set_trans(Tween.TRANS_SINE)
	_motion.tween_callback(hide)


func _move(amount: float) -> void:
	_place(amount, 0.0)


func _draw_loop(amount: float) -> void:
	_place(1.0, amount * TAU)


func _place(amount: float, angle: float) -> void:
	if not is_instance_valid(_target):
		hide()
		return
	var view: Transform3D = get_parent().global_transform
	var surface: Transform3D = _target.global_transform.orthonormalized()
	var shoulder: Vector3 = view * SHOULDER
	var contact: Vector3 = surface.origin
	var up: Vector3 = view.basis.y
	if _pose.name == &"Write":
		contact += surface.basis.x * cos(angle) * loop_size.x
		contact += surface.basis.z * sin(angle) * loop_size.y
		up = surface.basis.y
		# The hand rests on the paper, so the forearm stays level with it.
		shoulder += up * up.dot(contact - shoulder)
	else:
		contact += surface.basis.z * 0.02
	global_position = (view * REST).lerp(contact, amount)
	look_at(global_position + contact - shoulder, up)
