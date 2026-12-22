extends MeshInstance3D

## A hand drawn pencil loop. It follows the pencil and leaves a faint trace when rubbed out.

const SEGMENTS: int = 22
const SIZE: Vector2 = Vector2(0.026, 0.0115)
const LINE: float = 0.0015
const DELAY: float = 0.13
const SECONDS: float = 0.32

var _noise: RandomNumberGenerator = RandomNumberGenerator.new()
var _offsets: PackedFloat32Array = []
var _lead: StandardMaterial3D = StandardMaterial3D.new()


func _init() -> void:
	_lead.albedo_color = Color(0.1, 0.1, 0.13)
	_lead.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_lead.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_lead.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = _lead
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh = ImmediateMesh.new()


func draw(variation: int) -> void:
	_noise.seed = variation
	for index: int in SEGMENTS + 1:
		_offsets.append(_noise.randf_range(0.93, 1.07))
	var motion: Tween = create_tween()
	motion.tween_method(_trace, 0.0, 1.0, SECONDS).set_delay(DELAY)


func rub_out() -> void:
	create_tween().tween_property(_lead, "albedo_color:a", 0.16, SECONDS).set_delay(DELAY)


func _trace(amount: float) -> void:
	var line: ImmediateMesh = mesh
	line.clear_surfaces()
	var count: int = roundi(amount * SEGMENTS)
	if count < 1:
		return
	line.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for index: int in count + 1:
		var angle: float = TAU * 1.04 * index / SEGMENTS
		var out: Vector3 = Vector3(cos(angle) * SIZE.x, 0, sin(angle) * SIZE.y) * _offsets[index]
		var side: Vector3 = out.normalized() * LINE
		line.surface_add_vertex(out - side)
		line.surface_add_vertex(out + side)
	line.surface_end()
