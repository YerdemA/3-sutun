extends InteractiveBody

## The tear-off calendar on the board. A day is gone each time the player has looked away.
## Touching the leaf tears it off as well, but on the day of the exam time stands still.

signal day_gone(day: int)
signal found

const StressConfig = preload("res://scripts/stress/stress_config.gd")
const Sight = preload("res://scripts/atmosphere/sight.gd")

@export var config: StressConfig
@export var fall_seconds: float = 1.5

var day: int = 0
var running: bool = false

var _seen: bool = false

@onready var _leaf: Node3D = $Leaf


func _ready() -> void:
	interacted.connect(func(_actor: CharacterBody3D) -> void: touch())
	show_day(config.opening_day)


func show_day(number: int) -> void:
	day = number
	$Leaf/Day.text = str(day)


## Called every frame while the chapter runs.
func follow(camera: Camera3D) -> void:
	if not running:
		return
	var away: Vector3 = global_position - camera.global_position
	if Sight.is_behind(camera, global_position, config.look_distance):
		if _seen:
			_seen = false
			_next()
	elif away.length() < config.read_distance:
		var faced: bool = away.normalized().dot(-camera.global_basis.z) > 0.85
		_seen = _seen or (faced and _is_in_sight(camera.global_position))


func _is_in_sight(eyes: Vector3) -> bool:
	if not is_visible_in_tree():
		return false
	var spot: Vector3 = $Bounds.global_position
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(eyes, spot, 1)
	return get_world_3d().direct_space_state.intersect_ray(ray).get("collider") == self


func touch() -> void:
	if not running:
		return
	if day == config.exam_day:
		running = false
		$Stop.play()
		found.emit()
		return
	_drop()
	_next()


func _next() -> void:
	show_day(day + 1 if day < config.last_day else config.first_day)
	$Tear.play()
	day_gone.emit(day)


func _drop() -> void:
	var page: Node3D = _leaf.duplicate()
	add_child(page)
	var fall: Tween = create_tween().set_parallel()
	fall.tween_property(page, "position:z", 0.42, fall_seconds).set_trans(Tween.TRANS_SINE)
	fall.tween_property(page, "rotation", Vector3(-PI / 2, 0.4, 0), fall_seconds)
	(
		fall
		. tween_property(page, "global_position:y", get_parent().floor_height(), fall_seconds)
		. set_trans(Tween.TRANS_QUAD)
		. set_ease(Tween.EASE_IN)
	)
	fall.chain().tween_interval(1.0)
	fall.chain().tween_callback(page.queue_free)
