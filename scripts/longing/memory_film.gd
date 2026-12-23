extends SubViewport

## Plays one of the three home videos in a world of its own. The picture is shown on a
## smart board. The face of the mother is never in it, there is none.

signal finished

const LongingConfig = preload("res://scripts/longing/longing_config.gd")
const SURFACE: Shader = preload("res://shaders/figure.gdshader")
const SETS: Array[PackedScene] = [
	preload("res://assets/models/memory_crib.glb"),
	preload("res://assets/models/memory_table.glb"),
	preload("res://assets/models/memory_window.glb")
]
## Eye and target of the lens for each film.
const EYES: Array[Vector3] = [
	Vector3(0, 0.02, 0.1), Vector3(0.03, 0.5, 0.3), Vector3(0.34, 1.16, 1.25)
]
const TARGETS: Array[Vector3] = [
	Vector3(0, 1.2, -0.02), Vector3(0.03, 0.0, 0.0), Vector3(0.05, 1.04, -0.4)
]
const ZOOM: Array[float] = [56.0, 38.0, 34.0]
const LAMPS: Array[Vector3] = [
	Vector3(0.05, 1.5, -0.1), Vector3(-0.5, 1.3, -0.3), Vector3(0.0, 1.7, -1.0)
]

@export var config: LongingConfig = preload("res://data/longing_config.tres")

var playing: int = 0
## Seconds since the film began.
var time: float = 0.0

var _set: Node3D
var _seed: float = randf() * 50.0

@onready var _lens: Camera3D = $Lens
@onready var _lamp: OmniLight3D = $Lamp


func _ready() -> void:
	set_process(false)


## `index` is 1 to 3.
func play(index: int) -> void:
	stop()
	playing = index
	time = 0.0
	_set = SETS[index - 1].instantiate()
	add_child(_set)
	for part: MeshInstance3D in _set.find_children("*", "MeshInstance3D", true, false):
		for surface: int in part.mesh.get_surface_count():
			_paint(part, surface)
	_lens.fov = ZOOM[index - 1]
	_lamp.position = LAMPS[index - 1]
	_pose(0.0)
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	set_process(true)


## The last picture stays on the board.
func freeze() -> void:
	set_process(false)
	render_target_update_mode = SubViewport.UPDATE_DISABLED


func stop() -> void:
	freeze()
	playing = 0
	if _set:
		# The surfaces are let go first, the renderer still asks for them otherwise.
		for part: MeshInstance3D in _set.find_children("*", "MeshInstance3D", true, false):
			for surface: int in part.mesh.get_surface_count():
				part.set_surface_override_material(surface, null)
		_set.free()
		_set = null


func _process(delta: float) -> void:
	time += delta
	var length: float = config.film_seconds[playing - 1]
	_pose(minf(time / length, 1.0))
	if time >= length:
		freeze()
		finished.emit()


## The picture at `amount` of the film, 0 to 1.
func _pose(amount: float) -> void:
	match playing:
		1:
			_pose_crib(amount)
		2:
			_pose_table(amount)
		3:
			_pose_window(amount)
	var hand: Vector3 = (
		Vector3(
			sin(time * 1.3 + _seed) + 0.5 * sin(time * 3.1),
			sin(time * 1.7 + 2.0) + 0.4 * sin(time * 4.3),
			0.0
		)
		* 0.012
	)
	var up: Vector3 = Vector3.BACK if playing == 1 else Vector3.UP
	var target: Vector3 = TARGETS[playing - 1] + hand
	if playing == 3:
		# The child looks at the one hair in the comb.
		var near: float = _ease(amount, 0.62, 0.76)
		target = target.lerp(_hang() + Vector3(0.02, -0.1, 0) + hand * 0.4, near)
		_lens.fov = lerpf(ZOOM[2], 17.0, near)
	_lens.look_at_from_position(EYES[playing - 1] + hand * 0.4, target, up)


## She bends over the bed, rocks it, and straightens up again.
func _pose_crib(amount: float) -> void:
	var bend: float = _ease(amount, 0.12, 0.34) - _ease(amount, 0.84, 1.0)
	_move("Mother", Vector3(sin(time * 0.8) * 0.015, -0.12 * bend, 0.12 * (1.0 - bend) - 0.03))
	_turn("Mother", Vector3(lerpf(-0.45, 0.2, bend), 0, sin(time * 0.8) * 0.035))
	_turn("Mobile", Vector3(0, time * 0.35, sin(time * 0.9) * 0.05))


## The child writes. A hand comes in and takes the pencil out of the fingers.
func _pose_table(amount: float) -> void:
	var writing: float = 1.0 - _ease(amount, 0.4, 0.44)
	var stroke: Vector3 = Vector3(sin(time * 7.0) * 0.008, 0, sin(time * 5.0) * 0.004) * writing
	stroke.x += fmod(time * 0.012, 0.03) * writing
	var come: float = _ease(amount, 0.34, 0.52)
	var leave: float = _ease(amount, 0.62, 0.85)
	var grip: Vector3 = Vector3(-0.43, -0.03, 0.17)
	_move("Hand", grip * come - Vector3(grip.x, -0.05, 0.12) * leave)
	_move("Child", stroke - Vector3(0, 0, -0.03) * leave)
	_move("Pencil", stroke if leave <= 0.0 else -Vector3(grip.x, -0.05, 0.12) * leave)
	_move("OtherHand", Vector3(0.36, -0.03, 0.05) * _ease(amount, 0.7, 0.9))


## She combs her hair. One hair stays in the comb, and a small hand takes it.
func _pose_window(amount: float) -> void:
	var combing: float = 1.0 - _ease(amount, 0.5, 0.58)
	var stroke: float = (0.5 - 0.5 * cos(time * 2.1)) * combing
	var offer: float = _ease(amount, 0.56, 0.68)
	_turn("Combing", Vector3(0.5 * offer, 0.5 * offer, -0.75 * stroke - 0.5 * offer))
	_move("Combing", Vector3(0.03 * offer, 0, 0.05 * offer))
	_turn("Mother", Vector3(0, 0, sin(time * 1.05) * 0.012 * combing))
	_turn("Curtain", Vector3(0, 0, sin(time * 0.6) * 0.008))
	var hang: Vector3 = _hang()
	var take: float = _ease(amount, 0.7, 0.8)
	var back: float = _ease(amount, 0.86, 1.0)
	var fingers: Vector3 = hang + Vector3(0.0, -0.02, 0.06)
	var away: Vector3 = hang + Vector3(-0.04, -0.3, 0.35)
	var child: Node3D = _part("Child")
	child.position = away.lerp(fingers, take).lerp(away, back * 0.45)
	child.rotation.x = 0.35
	var strand: Node3D = _part("Strand")
	strand.visible = amount > 0.5
	strand.position = hang if back <= 0.0 else child.position - Vector3(0.0, -0.02, 0.06)
	strand.rotation.z = sin(time * 1.9) * 0.12


## Where the hair hangs from the comb.
func _hang() -> Vector3:
	return _part("Combing").transform * Vector3(-0.07, 0.175, 0.19)


func _part(part_name: String) -> Node3D:
	return _set.get_node(part_name)


func _move(part_name: String, offset: Vector3) -> void:
	var part: Node3D = _part(part_name)
	if not part.has_meta("home"):
		part.set_meta("home", part.position)
	part.position = part.get_meta("home") + offset


func _turn(part_name: String, angles: Vector3) -> void:
	_part(part_name).rotation = angles


func _ease(amount: float, from: float, to: float) -> float:
	return smoothstep(from, to, amount)


func _paint(part: MeshInstance3D, surface: int) -> void:
	var original: BaseMaterial3D = part.mesh.surface_get_material(surface)
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = SURFACE
	paint.set_shader_parameter("tint", original.albedo_color)
	if original.resource_name == "light":
		paint.set_shader_parameter("warmth", 1.0)
	part.set_surface_override_material(surface, paint)
