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
## Somebody has stood close enough to read it.
var noticed: bool = false

var _seen: bool = false
var _by_hand: bool = false
var _still: float = 0.0

@onready var _leaf: Node3D = $Leaf


func _ready() -> void:
	interacted.connect(func(_actor: CharacterBody3D) -> void: touch())
	show_day(config.opening_day)


func show_day(number: int) -> void:
	day = number
	$Leaf/Day.text = str(day)


## Called every frame while the chapter runs.
func follow(camera: Camera3D, delta: float = 0.0) -> void:
	if not running:
		return
	var away: Vector3 = global_position - camera.global_position
	if Sight.is_behind(camera, global_position, config.look_distance):
		if _seen:
			_seen = false
			_next()
	elif away.length() < config.read_distance:
		var faced: bool = away.normalized().dot(-camera.global_basis.z) > 0.85
		if not faced or not _is_in_sight(camera.global_position):
			return
		_seen = true
		noticed = true
		# Whoever stops on the right day and waits has found it, too.
		_still += delta
		if _by_hand and day == config.exam_day and _still >= config.still_seconds:
			_stop()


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
		_stop()
		return
	_drop()
	_next()
	_by_hand = true


## A day goes by without a hand on it.
func tear() -> void:
	if running:
		_drop()
		_next()


## A loose copy of the leaf with another day on it.
func leaf_of(number: int) -> Node3D:
	var copy: Node3D = _leaf.duplicate()
	copy.get_node("Day").text = str(number)
	return copy


func _stop() -> void:
	running = false
	$Stop.play()
	found.emit()


func _next() -> void:
	_by_hand = false
	_still = 0.0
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
