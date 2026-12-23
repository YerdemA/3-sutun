extends Node3D

## Child of the dorm. All the mirrors of the building share one view: it moves to the glass
## that is closest to the player. The character is never seen in it, but sometimes
## somebody else is. That one is on a layer that no eye of a living person sees.

const Mirror = preload("res://scripts/loneliness/mirror.gd")
const MirrorConfig = preload("res://scripts/mirror/mirror_config.gd")
const Night = preload("res://scripts/atmosphere/night.gd")
const Block = preload("res://scripts/lobby/block.gd")
const FRAME: PackedScene = preload("res://scenes/mirror/lift_glass.tscn")
const LIFTS: Array[String] = ["WestNear", "WestFar", "EastNear", "EastFar"]
const BATH_GLASS: Vector3 = Vector3(-1.32, 1.578, 0.948)
const BATH_SIZE: Vector2 = Vector2(0.782, 0.816)
const LIFT_GLASS: Vector3 = Vector3(-0.94, 1.6, -1.12)
const LIFT_SIZE: Vector2 = Vector2(1.36, 1.08)
const FIGURE_LAYER: int = 1 << 10
const REACH: float = 4.0


class Glass:
	var parent: Node3D
	var at: Vector3
	var out: Vector3
	var size: Vector2
	## How far somebody can stand from it.
	var depth: float


@export var config: MirrorConfig = preload("res://data/mirror_config.tres")
@export var night: Night
@export var block: Block
@export var player: CharacterBody3D
## Glass that another part of the story looks after.
@export var own_mirror: Node3D

var glasses: Array[Glass] = []
var current: Glass
var looks: int = 0

var _looked: float = 0.0
var _away: float = INF
var _present: float = 0.0

@onready var _pane: Mirror = $Pane
@onready var _figure: MeshInstance3D = $Figure
@onready var _shape: ShaderMaterial = _figure.material_override
@onready var _camera: Camera3D = player.get_node("Camera3D")


func _ready() -> void:
	_figure.layers = FIGURE_LAYER
	_camera.cull_mask &= ~FIGURE_LAYER
	_figure.hide()
	_pane.hide()
	_begin.call_deferred()


func _begin() -> void:
	for lift: String in LIFTS:
		var cabin: Node3D = block.get_node(lift).cabin
		cabin.add_child(FRAME.instantiate())
		_add(cabin, LIFT_GLASS, Vector3.RIGHT, LIFT_SIZE, 1.55)
	for level: Node3D in block.levels:
		for room: Node in level.get_children():
			if room.has_node("Contents"):
				_add(room, BATH_GLASS, Vector3.BACK, BATH_SIZE, 2.3)
	_add(own_mirror.get_parent(), BATH_GLASS, Vector3.BACK, BATH_SIZE, 2.3)


func _add(parent: Node3D, at: Vector3, out: Vector3, size: Vector2, depth: float) -> void:
	var glass: Glass = Glass.new()
	glass.parent = parent
	glass.at = at
	glass.out = out
	glass.size = size
	glass.depth = depth
	glasses.append(glass)


func _process(delta: float) -> void:
	var nearest: Glass = _nearest()
	if nearest != current:
		current = nearest
		_looked = 0.0
		_vanish()
		if current:
			_pane.fit(current.size)
	_pane.visible = current != null
	if current == null:
		return
	# Many rooms are mirrored themselves, so the glass gets a frame of its own.
	var out: Vector3 = (current.parent.global_basis * current.out).normalized()
	_pane.global_transform = Transform3D(
		Basis(Vector3.UP.cross(out), Vector3.UP, out), current.parent.to_global(current.at)
	)
	_pane.follow(_camera, delta)
	_watch(delta)


func _nearest() -> Glass:
	var best: Glass = null
	var closest: float = REACH
	for glass: Glass in glasses:
		var at: Vector3 = glass.parent.to_global(glass.at)
		var away: float = at.distance_to(_camera.global_position)
		if away < closest and not (own_mirror.visible and _is_own(at)):
			closest = away
			best = glass
	return best


func _is_own(at: Vector3) -> bool:
	return at.distance_to(own_mirror.global_position) < 0.1


func _is_looking() -> bool:
	var to: Vector3 = _pane.global_position - _camera.global_position
	return (
		_pane.to_local(_camera.global_position).z > 0.1
		and to.normalized().dot(-_camera.global_basis.z) > 0.72
	)


func _watch(delta: float) -> void:
	if not night.begun:
		return
	if not _is_looking():
		_away += delta
		if _away > config.away_seconds:
			_looked = 0.0
			_vanish()
		return
	_away = 0.0
	var before: float = _looked
	_looked += delta
	if before < config.look_seconds and _looked >= config.look_seconds:
		looks += 1
		if looks in config.haunted_looks:
			_figure.show()
			$Figure/Presence.play()
	if _figure.visible:
		_stand(delta)


## Where the player would see it by turning round. There is nobody.
func _stand(delta: float) -> void:
	_present = minf(_present + delta, config.fade_seconds + config.approach_seconds)
	var from: Vector3 = _pane.to_local(_camera.global_position)
	var closer: float = clampf((_present - config.fade_seconds) / config.approach_seconds, 0.0, 1.0)
	var away: float = minf(from.z + config.behind, current.depth) - closer * config.approach
	var side: float = from.x + config.beside * (-1.0 if from.x > 0.0 else 1.0)
	var feet: float = _pane.to_local(player.global_position).y
	_figure.global_transform = _pane.global_transform.translated_local(
		Vector3(side, feet + (_figure.mesh as QuadMesh).size.y / 2.0, maxf(away, 0.3))
	)
	var shown: float = smoothstep(0.0, config.fade_seconds, _present)
	_shape.set_shader_parameter("presence", shown * config.strength)


func _vanish() -> void:
	_present = 0.0
	_figure.hide()
	_shape.set_shader_parameter("presence", 0.0)
