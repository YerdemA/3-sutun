extends Node3D

## Child of the dorm. All the mirrors of the building share one view: it moves to the glass
## that is closest to the player. The character is never seen in it, but sometimes
## somebody else is. That one is on a layer that no eye of a living person sees.

## Right behind the player, still in a corner, or only on its way past.
enum Manner { BEHIND, STILL, PASSING }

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
	## Has a glass of its own, only the figure is ours.
	var is_own: bool = false


@export var config: MirrorConfig = preload("res://data/mirror_config.tres")
@export var night: Night
@export var block: Block
@export var player: CharacterBody3D
## Glass that another part of the story looks after.
@export var own_mirror: Node3D

var glasses: Array[Glass] = []
var current: Glass
var looks: int = 0
var manner: Manner = Manner.BEHIND
var form: int = -1

## Until the next moment in which somebody may be there.
var _until: float = 0.0
var _misses: int = 0
var _rest: float = 0.0
var _away: float = INF
var _present: float = 0.0
## What is still to come before a manner is repeated.
var _manners: Array[int] = []
var _side: float = 1.0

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
	glasses.back().is_own = true


func _add(parent: Node3D, at: Vector3, out: Vector3, size: Vector2, depth: float) -> void:
	var glass: Glass = Glass.new()
	glass.parent = parent
	glass.at = at
	glass.out = out
	glass.size = size
	glass.depth = depth
	glasses.append(glass)


func _process(delta: float) -> void:
	_rest = maxf(_rest - delta, 0.0)
	var nearest: Glass = _nearest()
	if nearest != current:
		current = nearest
		_begin_look()
		_vanish()
		if current:
			_pane.fit(current.size)
	var is_drawn: bool = current != null and not (current.is_own and own_mirror.visible)
	_pane.visible = is_drawn
	if not is_drawn:
		_pane.view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if current == null:
		return
	# Many rooms are mirrored themselves, so the glass gets a frame of its own.
	var out: Vector3 = (current.parent.global_basis * current.out).normalized()
	_pane.global_transform = Transform3D(
		Basis(Vector3.UP.cross(out), Vector3.UP, out), current.parent.to_global(current.at)
	)
	if is_drawn:
		_pane.follow(_camera, delta)
	_watch(delta)


func _nearest() -> Glass:
	var best: Glass = null
	var closest: float = REACH
	for glass: Glass in glasses:
		var at: Vector3 = glass.parent.to_global(glass.at)
		var away: float = at.distance_to(_camera.global_position)
		# Never one that hangs on the other side of the wall.
		var out: Vector3 = glass.parent.global_basis * glass.out
		if out.dot(_camera.global_position - at) <= 0.0:
			continue
		if away < closest:
			closest = away
			best = glass
	return best


func _is_looking() -> bool:
	# The glass knows whether a wall or a closed door is in front of it.
	var pane: Mirror = _pane if _pane.visible else own_mirror as Mirror
	if pane.view.render_target_update_mode != SubViewport.UPDATE_ALWAYS:
		return false
	var to: Vector3 = _pane.global_position - _camera.global_position
	return (
		_pane.to_local(_camera.global_position).z > 0.1
		and to.normalized().dot(-_camera.global_basis.z) > config.look_share
	)


func _watch(delta: float) -> void:
	if not night.begun:
		return
	if not _is_looking():
		_away += delta
		if _away > config.away_seconds:
			_begin_look()
			_vanish()
		return
	_away = 0.0
	if _figure.visible:
		_stand(delta)
		return
	_until -= delta
	if _until <= 0.0 and _rest <= 0.0:
		_until = config.again_seconds
		looks += 1
		_try()


func _begin_look() -> void:
	_until = config.look_seconds


func _try() -> void:
	if _misses >= config.most_misses or randf() < config.chance:
		_misses = 0
		_appear()
		_stand(0.0)
	else:
		_misses += 1


## Never the same shape twice in a row, and every manner once before one comes again.
func _appear() -> void:
	form = (form + randi_range(1, config.forms - 1)) % config.forms if form >= 0 else 0
	if _manners.is_empty():
		_manners.assign(Manner.values())
		_manners.shuffle()
		if _manners[0] == manner and form >= 0:
			_manners.reverse()
	manner = _manners.pop_front() as Manner
	var from: Vector3 = _pane.to_local(_camera.global_position)
	_side = -1.0 if from.x > 0.0 else 1.0
	_shape.set_shader_parameter("form", form)
	_figure.show()
	$Figure/Presence.play()


## Where the player would see it by turning round. There is nobody.
func _stand(delta: float) -> void:
	_present += delta
	var from: Vector3 = _pane.to_local(_camera.global_position)
	var shown: float = smoothstep(0.0, config.fade_seconds, _present)
	var at: Vector2 = Vector2.ZERO
	match manner:
		Manner.BEHIND:
			var leaning: float = (_present - config.fade_seconds) / config.approach_seconds
			at.x = from.x + config.beside * _side
			at.y = minf(from.z + config.behind, current.depth)
			at.y -= clampf(leaning, 0.0, 1.0) * config.approach
		Manner.STILL:
			at = Vector2(config.corner * _side, current.depth)
			shown = smoothstep(0.0, config.still_seconds, _present)
		Manner.PASSING:
			var share: float = _present / config.passing_seconds
			if share >= 1.0:
				_vanish()
				return
			at.x = lerpf(-config.passing_reach, config.passing_reach, share) * _side
			at.y = minf(from.z + config.passing_behind, current.depth)
			shown = sin(share * PI) ** 0.5
	var feet: float = _pane.to_local(player.global_position).y
	_figure.global_transform = _pane.global_transform.translated_local(
		Vector3(at.x, feet + (_figure.mesh as QuadMesh).size.y / 2.0, maxf(at.y, 0.3))
	)
	_shape.set_shader_parameter("presence", shown * config.strength)


func _vanish() -> void:
	if _figure.visible:
		_rest = config.rest_seconds
	_present = 0.0
	_figure.hide()
	_shape.set_shader_parameter("presence", 0.0)
