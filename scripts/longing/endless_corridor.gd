extends Node3D

## The corridor behind the storage room. It is laid out segment by segment ahead of the
## player, loses its things and its light, and only ends once the hair is given back.

## The player stands at the bed and lets go.
signal hair_given
signal pillar_fallen
## The player went past a bed without touching it, for the nth time.
signal bed_passed(times: int)
signal left

enum State { WALKING, GIVING, GIVEN, OPEN }

const Sight = preload("res://scripts/atmosphere/sight.gd")
const LongingConfig = preload("res://scripts/longing/longing_config.gd")
const MotherFigure = preload("res://scripts/longing/mother_figure.gd")
const PillarView = preload("res://scripts/exam_hall/presentation/pillar_view.gd")
const LeaveHair = preload("res://scripts/longing/leave_hair.gd")

@export var config: LongingConfig = preload("res://data/longing_config.tres")
## One child for every name in `order`, and End. The corridor runs along -Z.
@export var templates: Node3D
@export var door: InteractiveDoor
@export var player: CharacterBody3D
@export var figure: MotherFigure
@export var hair: LeaveHair
## Optional. Its light follows the lamps.
@export var surroundings: WorldEnvironment

var state: State = State.WALKING
## How far the player has ever come, in meters.
var deepest: float = 0.0

var _placed: Dictionary[int, Node3D] = {}
var _end: int = -1
var _bed: int = -1
var _passed: int = 0
var _last_passed: int = -1
var _air: Environment
var _entrance_air: float

@onready var _camera: Camera3D = player.get_node("Camera3D")


func _ready() -> void:
	templates.hide()
	templates.process_mode = Node.PROCESS_MODE_DISABLED
	hair.laid.connect(_on_hair_laid)
	hair.finished.connect(_on_hair_left)
	figure.presence = 1.0
	if surroundings:
		surroundings.environment = surroundings.environment.duplicate()
		use_air(surroundings.environment)
	_lay(0)
	_move_figure()


## The light of this air follows the lamps from now on.
func use_air(air: Environment) -> void:
	_air = air
	_entrance_air = air.ambient_light_energy


func _physics_process(delta: float) -> void:
	var walked: float = -to_local(player.global_position).z
	deepest = maxf(deepest, walked)
	_lay(floori(walked / config.segment_length))
	if not door.locked and deepest > config.door_closes_at:
		if Sight.is_behind(_camera, door.global_position, config.door_closes_at * 0.5):
			_close_door()
	_follow_air(walked, delta)
	match state:
		State.WALKING:
			_move_figure()
			_count_beds(floori(walked / config.segment_length) - 1)
		State.GIVEN:
			var away: Vector3 = figure.global_position - player.global_position
			if Vector2(away.x, away.z).length() < config.figure_goodbye:
				_say_goodbye()


## The name of the segment at `index`.
func kind(index: int) -> StringName:
	if index == _end:
		return &"End"
	var last: int = config.order.size() - 1
	if index <= last:
		return config.order[index]
	return config.order[last] if (index - last) % config.bed_every == 0 else &"Bare"


## The bed comes back until somebody stops at it. Going back and forth does not count.
func _count_beds(behind: int) -> void:
	if behind > _last_passed and behind >= 0 and kind(behind) == &"Bed":
		_last_passed = behind
		_passed += 1
		bed_passed.emit(_passed)


## Share of the light that is left at `index`.
func light_at(index: int) -> float:
	if state == State.OPEN:
		return 1.0
	var depth: float = clampf(float(index) / (config.order.size() - 1), 0.0, 1.0)
	var share: float = lerpf(1.0, config.darkest, depth)
	if kind(index) == &"Bed":
		return maxf(share, config.bed_light)
	return share * config.weak_light if index > 0 and index % config.weak_every == 0 else share


func segment(index: int) -> Node3D:
	return _placed.get(index)


func _lay(here: int) -> void:
	# The way in stays until its door has closed.
	var first: int = maxi(0, here - config.segments_behind) if door.locked else 0
	var last: int = maxi(here, 0) + config.segments_ahead
	if _end >= 0:
		last = mini(last, _end)
	for index: int in _placed.keys():
		# The bed keeps the hair, and the last door keeps the way out.
		if (index < first or index > last) and index not in [_bed, _end]:
			_placed[index].queue_free()
			_placed.erase(index)
	for index: int in range(first, last + 1):
		if not _placed.has(index):
			_place(index)


func _place(index: int) -> void:
	var part: Node3D = templates.get_node(NodePath(kind(index))).duplicate()
	part.position = Vector3(0, 0, -index * config.segment_length)
	part.name = "Segment%d" % index
	part.show()
	add_child(part)
	_placed[index] = part
	var lamps: Node = part.get_node_or_null("Lamps")
	if lamps:
		for lamp: Light3D in lamps.find_children("*", "Light3D", true, false):
			lamp.light_energy = config.lamp_energy * light_at(index)
			lamp.set_meta(&"reach", lamp.get("omni_range"))
			if state != State.OPEN and lamp is OmniLight3D and kind(index) != &"Bed":
				var depth: float = clampf(float(index) / (config.order.size() - 1), 0.0, 1.0)
				lamp.omni_range *= lerpf(1.0, config.narrowest, depth)
	if kind(index) == &"Bed":
		var spot: Marker3D = part.get_node("HairSpot")
		var reach: PhysicsBody3D = hair.make_reach()
		spot.add_child(reach)
		reach.connect("interacted", _on_bed_used.bind(index, spot))


func _follow_air(walked: float, delta: float) -> void:
	if _air == null:
		return
	var share: float = 1.0
	if state == State.GIVING:
		share = config.bed_air
	elif state != State.OPEN:
		var depth: float = walked / config.segment_length / (config.order.size() - 1)
		share = lerpf(1.0, config.darkest_air, clampf(depth, 0.0, 1.0))
	var goal: float = _entrance_air * share
	_air.ambient_light_energy = move_toward(
		_air.ambient_light_energy, goal, delta * _entrance_air * 0.3
	)


func _move_figure() -> void:
	var ahead: float = deepest + config.figure_ahead
	figure.position = Vector3(0, 0, -ahead)
	# Going past a bed she looks at it instead of the player.
	var here: Node3D = segment(floori(ahead / config.segment_length))
	var bed: Node3D = here.get_node_or_null("HairSpot") if here else null
	figure.face(bed.global_position if bed else player.global_position)


func _close_door() -> void:
	door.set_open(false)
	door.locked = true


func _on_bed_used(_actor: CharacterBody3D, index: int, spot: Marker3D) -> void:
	if state != State.WALKING:
		return
	state = State.GIVING
	_bed = index
	_close_door()
	hair.play(player, spot)


## For the first time she waits. She takes her place while the eyes are on the bed.
func _on_hair_laid() -> void:
	figure.position = Vector3(0, 0, -(_bed + config.figure_waits) * config.segment_length)
	figure.face(player.global_position)


func _on_hair_left() -> void:
	state = State.GIVEN
	hair_given.emit()


func _say_goodbye() -> void:
	state = State.OPEN
	await figure.fade_to(0.0, config.figure_seconds)
	_open_end()


## The light comes back from here to the glass door that now ends the corridor.
func _open_end() -> void:
	_end = _bed + config.end_after_bed
	for index: int in _placed.keys():
		if index >= _end:
			_placed[index].queue_free()
			_placed.erase(index)
	_lay(floori(-to_local(player.global_position).z / config.segment_length))
	var end: Node3D = _placed[_end]
	var view: PillarView = _find_view(end)
	view.collapse_finished.connect(_on_pillar_fallen)
	view.arm(3, _camera)
	var order: Array[int] = _placed.keys()
	order.sort()
	var back: Tween = create_tween()
	for index: int in order:
		if index < _bed:
			continue
		var lamps: Node = _placed[index].get_node_or_null("Lamps")
		if lamps == null:
			continue
		back.tween_interval(config.lamp_gap)
		for lamp: Light3D in lamps.find_children("*", "Light3D", true, false):
			back.parallel().tween_property(
				lamp, "light_energy", config.lamp_energy, config.lamp_gap
			)
			if lamp is OmniLight3D:
				var reach: float = lamp.get_meta(&"reach")
				back.parallel().tween_property(lamp, "omni_range", reach, config.lamp_gap)


func _find_view(end: Node3D) -> PillarView:
	for part: Node in end.find_children("*", "Node3D", true, false):
		if part is PillarView:
			return part
	return null


func _on_pillar_fallen(index: int) -> void:
	# Both at once: a save in between would have no place that shows this pillar.
	GameState.finish_chapter(GameState.Chapter.LONGING)
	GameState.confirm_pillar_fall(index)
	pillar_fallen.emit()
	var pane: StaticBody3D = StaticBody3D.new()
	pane.set_script(InteractiveBody)
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(2.0, 2.2, 0.1)
	shape.shape = box
	pane.add_child(shape)
	pane.position = Vector3(0, 1.1, 0.12 - config.segment_length)
	_placed[_end].add_child(pane)
	pane.connect("interacted", func(_actor: CharacterBody3D) -> void: left.emit())
