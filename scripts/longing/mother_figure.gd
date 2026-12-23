extends Node3D

## The dark shape of the mother. It has no face and never gets one.

const SURFACE: Shader = preload("res://shaders/figure.gdshader")
const DARK: Color = Color(0.012, 0.012, 0.017)

var presence: float = 0.0:
	set = set_presence

var _surfaces: Array[ShaderMaterial] = []
## Lets the shape stand out against the dark. Fades with it.
var _behind: Light3D
var _behind_energy: float


func _ready() -> void:
	for part: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		for surface: int in part.mesh.get_surface_count():
			var paint: ShaderMaterial = ShaderMaterial.new()
			paint.shader = SURFACE
			paint.set_shader_parameter("tint", DARK)
			part.set_surface_override_material(surface, paint)
			_surfaces.append(paint)
	_behind = get_node_or_null("Behind")
	if _behind:
		_behind_energy = _behind.light_energy
	set_presence(presence)


func set_presence(value: float) -> void:
	presence = value
	visible = value > 0.0
	for paint: ShaderMaterial in _surfaces:
		paint.set_shader_parameter("presence", value)
	if _behind:
		_behind.light_energy = _behind_energy * value


func fade_to(value: float, seconds: float) -> void:
	var fade: Tween = create_tween()
	fade.tween_property(self, "presence", value, seconds)
	await fade.finished


## Turns to `point` on the floor, the way she looks.
func face(point: Vector3) -> void:
	var way: Vector3 = point - global_position
	way.y = 0.0
	if way.length() > 0.1:
		global_rotation.y = atan2(way.x, way.z)
