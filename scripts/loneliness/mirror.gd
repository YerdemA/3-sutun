extends MeshInstance3D

## A real mirror. It shows the room, never the character. During Bölüm 2 a long look
## puts out its lights, only on the other side of the glass.

const Arm = preload("res://scripts/room/arm.gd")

## The middle of the glass and near its corners, as shares of its size.
const CORNERS: Array[Vector2] = [
	Vector2.ZERO,
	Vector2(-0.45, 0),
	Vector2(0.45, 0),
	Vector2(-0.22, 0),
	Vector2(0.22, 0),
	Vector2(-0.45, 0.45),
	Vector2(0.45, 0.45),
	Vector2(-0.45, -0.45),
	Vector2(0.45, -0.45)
]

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
	# Two views with lamp shadows make every lamp draw its shadow again in every frame.
	view.positional_shadow_atlas_size = 0
	view.use_occlusion_culling = true


## Another piece of glass, as large as this.
func fit(pane: Vector2) -> void:
	size = pane
	(mesh as QuadMesh).size = pane
	view.size = Vector2i(size * pixels_per_metre)


## Called every frame with the camera of the player.
func follow(camera: Camera3D, delta: float) -> void:
	var from: Vector3 = to_local(camera.global_position)
	var near: bool = from.z > 0.05 and from.length() < 5.0
	var seen: bool = near and _is_seen(camera)
	view.render_target_update_mode = (
		SubViewport.UPDATE_ALWAYS if seen else SubViewport.UPDATE_DISABLED
	)
	gaze.look(haunted and near and _is_watched(camera, from), delta)
	for i: int in 4:
		var goal: float = 1.0 if i < gaze.lit else 0.0
		_lights[i] = move_toward(_lights[i], goal, delta / fade_seconds) if goal < 1.0 else 1.0
	_surface.set_shader_parameter("lights", _lights)
	if not seen:
		return
	# The eye stands behind the glass and looks out through it as through a window.
	eye.global_transform = (
		global_transform * Transform3D(Basis(Vector3.UP, PI), Vector3(from.x, from.y, -from.z))
	)
	eye.set_frustum(size.y, Vector2(from.x, -from.y), from.z, 30.0)


## Drawing the room twice is expensive, so it is only done while a part of the glass is in
## the view and no wall or closed door is in front of it.
func _is_seen(camera: Camera3D) -> bool:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	for corner: Vector2 in CORNERS:
		var at: Vector3 = to_global(Vector3(corner.x * size.x, corner.y * size.y, 0.03))
		if camera.is_position_behind(at):
			continue
		# So close that all corners are outside of the view.
		if not camera.is_position_in_frustum(at) and camera.global_position.distance_to(at) > 1.5:
			continue
		var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			camera.global_position, at, 1
		)
		var hit: Dictionary = space.intersect_ray(ray)
		if hit.is_empty() or hit.collider is CharacterBody3D:
			return true
	return false


func _is_watched(camera: Camera3D, from: Vector3) -> bool:
	if from.length() > gaze.config.mirror_reach:
		return false
	var to_glass: Vector3 = (global_position - camera.global_position).normalized()
	return to_glass.dot(-camera.global_basis.z) > 0.88
