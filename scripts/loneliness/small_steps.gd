extends Node3D

## Child of the entrance level. The prints of a small child run ahead of the player, out of
## the building and through the snow to a bench. None of them leads back.

## Corners of the way, in the space of the level. The height comes from the ground.
@export var way: PackedVector3Array = [
	Vector3(10.5, 0, -8.9),
	Vector3(10.5, 0, 8.2),
	Vector3(9.4, 0, 12.0),
	Vector3(5.6, 0, 29.4),
	Vector3(6.62, 0, 31.15)
]
## The carpets have no body: where they lie (from z to z) and how thick they are.
@export var carpets: Vector2 = Vector2(-8.0, 6.0)
@export var carpet: float = 0.013
@export var stride: float = 0.44
@export var ahead: float = 5.5
@export var step_seconds: float = 0.17
## Snow that sticks to the feet, so the prints are pale inside as well.
@export var ink: Color = Color(0.78, 0.86, 1.0, 0.85)
@export var glow: float = 0.1
@export var size: float = 1.3

var player: CharacterBody3D
var shown: int = 0

var _prints: Array[Transform3D] = []
var _wait: float = 0.0

@onready var _picture: MultiMeshInstance3D = $Prints
@onready var _sound: AudioStreamPlayer3D = $Sound


func _ready() -> void:
	set_physics_process(false)


func begin(actor: CharacterBody3D, is_over: bool) -> void:
	player = actor
	# The ground answers rays only after a physics frame.
	await get_tree().physics_frame
	await get_tree().physics_frame
	_measure()
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = _foot()
	many.instance_count = _prints.size()
	for index: int in _prints.size():
		many.set_instance_transform(index, _prints[index])
	many.visible_instance_count = 0
	_picture.multimesh = many
	if is_over:
		show_all()
	else:
		set_physics_process(true)


func show_all() -> void:
	shown = _prints.size()
	_picture.multimesh.visible_instance_count = shown
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	var next: Vector3 = to_global(_prints[shown].origin)
	if next.distance_to(player.global_position) > ahead:
		return
	_wait = step_seconds
	shown += 1
	_picture.multimesh.visible_instance_count = shown
	_sound.global_position = next
	_sound.pitch_scale = randf_range(1.45, 1.6)
	_sound.play()
	if shown == _prints.size():
		set_physics_process(false)


func _measure() -> void:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var side: float = 1.0
	for corner: int in way.size() - 1:
		var from: Vector3 = way[corner]
		var along: Vector3 = way[corner + 1] - from
		var heading: Vector3 = along.normalized()
		var across: Vector3 = heading.cross(Vector3.UP)
		for index: int in floori(along.length() / stride):
			side = -side
			var spot: Vector3 = from + heading * stride * index + across * 0.07 * side
			var top: Vector3 = to_global(spot + Vector3.UP * 1.2)
			var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
				top, top + Vector3.DOWN * 3.6, 1
			)
			var hit: Dictionary = space.intersect_ray(ray)
			if hit.is_empty():
				continue
			var up: Vector3 = hit["normal"]
			var pose: Basis = Basis.looking_at(heading.slide(up).normalized(), up)
			# The mesh is a right foot. The big toes face each other.
			pose.x *= side
			var ground: Vector3 = to_local(hit["position"]) + up * 0.005
			if spot.z > carpets.x and spot.z < carpets.y:
				ground += up * carpet
			_prints.append(Transform3D(pose, ground))


## A bare foot of 16 cm: sole, heel and toes, seen from above.
func _foot() -> Mesh:
	var pen: SurfaceTool = SurfaceTool.new()
	pen.begin(Mesh.PRIMITIVE_TRIANGLES)
	_oval(pen, Vector2(0.0, -0.035), Vector2(0.032, 0.036))
	_oval(pen, Vector2(0.004, 0.012), Vector2(0.018, 0.034))
	_oval(pen, Vector2(0.0, 0.052), Vector2(0.024, 0.026))
	for toe: int in 5:
		var tip: float = 0.0095 - 0.001 * toe
		_oval(pen, Vector2(-0.026 + 0.0135 * toe, -0.083 + 0.0035 * toe), Vector2(tip, tip * 1.3))
	var snow: StandardMaterial3D = StandardMaterial3D.new()
	snow.albedo_color = ink
	snow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	snow.cull_mode = BaseMaterial3D.CULL_DISABLED
	snow.roughness = 1.0
	snow.emission_enabled = true
	snow.emission = ink
	snow.emission_energy_multiplier = glow
	pen.set_material(snow)
	return pen.commit()


func _oval(pen: SurfaceTool, middle: Vector2, radius: Vector2) -> void:
	for index: int in 10:
		var corners: Array[Vector2] = [middle]
		for corner: int in 2:
			corners.append(middle + Vector2.from_angle(TAU * (index + corner) / 10.0) * radius)
		for corner: Vector2 in corners:
			pen.set_normal(Vector3.UP)
			pen.add_vertex(Vector3(corner.x, 0, corner.y) * size)
