extends Node3D

## The prints of the invigilator. They dry up after a while.

const SIZE: Vector2 = Vector2(0.35, 0.45)
const HEIGHT: float = 0.012

@export var look: StandardMaterial3D
@export var count: int = 22
@export var seconds: float = 17.0
## Half the distance between the left and the right foot.
@export var gait: float = 0.17

var _marks: Array[MeshInstance3D] = []
var _ages: Array[float] = []
var _next: int = 0
var _is_left: bool = false


func _ready() -> void:
	var sole: QuadMesh = QuadMesh.new()
	sole.size = SIZE
	sole.orientation = PlaneMesh.FACE_Y
	sole.material = look
	for index: int in count:
		var mark: MeshInstance3D = MeshInstance3D.new()
		mark.mesh = sole
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mark.top_level = true
		mark.hide()
		add_child(mark)
		_marks.append(mark)
		_ages.append(seconds)


func _process(delta: float) -> void:
	for index: int in _marks.size():
		if _ages[index] >= seconds:
			continue
		_ages[index] += delta
		var age: float = _ages[index] / seconds
		_marks[index].transparency = smoothstep(0.35, 1.0, age)
		if age >= 1.0:
			_marks[index].hide()


## `at` is the place of the body in the hall, `way` the direction it walks in.
func press(at: Vector3, way: Vector3) -> void:
	_is_left = not _is_left
	var hall: Node3D = get_parent_node_3d().get_parent_node_3d()
	var side: Vector3 = way.cross(Vector3.UP) * gait * (-1.0 if _is_left else 1.0)
	var spot: Vector3 = hall.to_global(at + side)
	spot.y = hall.global_position.y + HEIGHT + 0.0002 * _next
	var turn: float = atan2(-way.x, -way.z) + randf_range(-0.1, 0.1)
	var mark: MeshInstance3D = _marks[_next]
	mark.global_transform = Transform3D(hall.global_basis * Basis(Vector3.UP, turn), spot)
	mark.scale.x = 1.0 if _is_left else -1.0
	mark.transparency = 0.0
	mark.show()
	_ages[_next] = 0.0
	_next = (_next + 1) % _marks.size()


func shown() -> int:
	return _marks.filter(func(mark: MeshInstance3D) -> bool: return mark.visible).size()
