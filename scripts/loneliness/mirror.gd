extends MeshInstance3D

## A real mirror. It shows the room, never the character. During Bölüm 2 a long look
## puts out its lights, only on the other side of the glass.

const Arm = preload("res://scripts/room/arm.gd")

@export var size: Vector2 = Vector2(0.782, 0.816)
@export var pixels_per_metre: float = 130.0
@export var fade_seconds: float = 0.35
@export var gaze: MirrorGaze
@export var view: SubViewport
@export var eye: Camera3D

var haunted: bool = false

var _lights: Vector4 = Vector4.ONE
var _surface: ShaderMaterial


func _ready() -> void:
	fit(size)
	_surface = get_active_material(0)
	_surface.set_shader_parameter("view", view.get_texture())
	eye.cull_mask &= ~Arm.LAYER


## Another piece of glass, as large as this.
func fit(pane: Vector2) -> void:
	size = pane
	(mesh as QuadMesh).size = pane
	view.size = Vector2i(size * pixels_per_metre)


## Called every frame with the camera of the player.
func follow(camera: Camera3D, delta: float) -> void:
	var from: Vector3 = to_local(camera.global_position)
	var near: bool = from.z > 0.05 and from.length() < 5.0
	view.render_target_update_mode = (
		SubViewport.UPDATE_ALWAYS if near else SubViewport.UPDATE_DISABLED
	)
	gaze.look(haunted and near and _is_watched(camera, from), delta)
	for i: int in 4:
		var goal: float = 1.0 if i < gaze.lit else 0.0
		_lights[i] = move_toward(_lights[i], goal, delta / fade_seconds) if goal < 1.0 else 1.0
	_surface.set_shader_parameter("lights", _lights)
	if not near:
		return
	# The eye stands behind the glass and looks out through it as through a window.
	eye.global_transform = (
		global_transform * Transform3D(Basis(Vector3.UP, PI), Vector3(from.x, from.y, -from.z))
	)
	eye.set_frustum(size.y, Vector2(from.x, -from.y), from.z, 30.0)


func _is_watched(camera: Camera3D, from: Vector3) -> bool:
	if from.length() > gaze.config.mirror_reach:
		return false
	var to_glass: Vector3 = (global_position - camera.global_position).normalized()
	return to_glass.dot(-camera.global_basis.z) > 0.88
