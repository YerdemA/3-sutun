extends Node

const Ink = preload("res://scripts/loneliness/trace_ink.gd")
const Night = preload("res://scripts/atmosphere/night.gd")
const Block = preload("res://scripts/lobby/block.gd")
const Barrier = preload("res://scripts/traces/barrier.gd")
const SCARVES: Array[PackedScene] = [
	preload("res://assets/models/scarf_1.glb"),
	preload("res://assets/models/scarf_2.glb"),
	preload("res://assets/models/scarf_3.glb"),
	preload("res://assets/models/scarf_4.glb")
]

@export var block: Block
@export var night: Night
@export var interior: Node3D

var _placed: Array[Node3D] = []


func _ready() -> void:
	GameState.chapter_changed.connect(_update)
	GameState.traces.trace_found.connect(_on_trace_found)
	_update.call_deferred(GameState.chapter)
	night.started.connect(func() -> void: _update(GameState.chapter), CONNECT_DEFERRED)


func _update(chapter: GameState.Chapter) -> void:
	if not night.begun or chapter != GameState.Chapter.LONELINESS:
		for part: Node3D in _placed:
			if is_instance_valid(part):
				part.queue_free()
		_placed.clear()
		for id: StringName in GameState.traces.config.all_ids():
			night.release_light(id)
		return
	if not _placed.is_empty():
		return
	var floors: Array[Node3D] = block.levels
	_page(1, interior, Vector3(-.32, 1.52, 1.38), 90)
	_page(2, floors[1], Vector3(1.4, 1.56, -10.94), 0)
	_page(3, floors[0], Vector3(-15.7, 1.49, -8.06), 180)
	_page(4, floors[3], Vector3(-5.6, 1.55, -10.94), 0)
	_page(5, floors[0], Vector3(12.8, 0, -9.32), -14)
	_page(6, floors[10], Vector3(10.7, 0, -13.4), 12)
	_writing(1, 2, -5.8)
	_writing(2, 1, 5.8)
	_writing(3, 2, 5.8)
	_writing(4, 10, -5.8)

	# Rim of the first washer on the left, then the outer handrail above the lobby.
	_scarf(1, floors[0], Vector3(9.235, .764, -6.69), 90)
	_scarf(2, floors[1], Vector3(12.365, 1.51, -17.75), 90)
	_scarf(3, floors[2].get_node("EastRoom/HallDoor"), Vector3(.8, 1.0545, -.086), 180)
	_scarf(4, floors[3].get_node("WestRoom/HallDoor"), Vector3(.8, 1.0545, -.086), 180)
	if not GameState.traces.is_area_open(&"upper_floors"):
		for flight: Vector2 in Barrier.UP:
			for side: int in [-1, 1]:
				_gate(floors[2], Vector3(side * flight.x, 0, flight.y), false)
		for lift: String in Barrier.LIFTS:
			_gate(block.get_node(lift).get_node("Cabin"), Barrier.KEYS, true)
	# A lamp stays on wherever something can still be found.
	for part: Node3D in _placed:
		var trace: TracePickup = part as TracePickup
		if trace and not GameState.traces.has(trace.trace_id):
			night.hold_light(trace.trace_id, trace.global_position)


func _on_trace_found(id: StringName, _total: int) -> void:
	night.release_light(id)


func _mount(parent: Node3D, part: Node3D, at: Vector3, yaw: float) -> void:
	part.position = at
	part.rotation_degrees.y = yaw
	parent.add_child(part)
	_placed.append(part)


func _shape(body: StaticBody3D, size: Vector3, at: Vector3) -> void:
	var hit: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	hit.shape = box
	hit.position = at
	body.add_child(hit)


func _pickup(id: StringName) -> TracePickup:
	var body: TracePickup = TracePickup.new()
	body.trace_id = id
	body.name = id
	return body


func _page(index: int, parent: Node3D, at: Vector3, yaw: float) -> void:
	var body: TracePickup = _pickup(GameState.traces.config.page_ids[index - 1])
	Ink.page(body, index)
	if index < 5:
		body.rotation_degrees.x = 90
	_shape(body, Vector3(.28, .012, .35), Vector3(0, .006, 0))
	_mount(parent, body, at, yaw)


func _writing(index: int, level: int, x: float) -> void:
	var body: TracePickup = _pickup(GameState.traces.config.writing_ids[index - 1])
	Ink.writing(body, index)
	_shape(body, Vector3(.35 if index == 4 else 1.42, .54, .02), Vector3(0, 0, .01))
	_mount(block.levels[level], body, Vector3(x, 1.56, -10.94), 0)


func _scarf(index: int, parent: Node3D, at: Vector3, yaw: float) -> void:
	var body: TracePickup = _pickup(GameState.traces.config.scarf_ids[index - 1])
	var fragment: Node3D = SCARVES[index - 1].instantiate()
	if index >= 4:
		# Fit the loose threads to the lever while keeping the fold on its upper edge.
		fragment.scale.y = .78
		fragment.position.y = .002
	body.add_child(fragment)
	Ink.finish(body, true)
	if index == 1:
		Ink.caption(body, body.trace_id, Vector3(0, -.177, .084), .031).rotation.x = .21
	var long: bool = index < 3
	var height: float = .48 if long else .32
	_shape(
		body,
		Vector3(.22 if long else .12, height, .094),
		Vector3(0, .04 - height / 2, .048 if index == 1 else 0)
	)
	_mount(parent, body, at, yaw)


func _gate(parent: Node3D, at: Vector3, is_cover: bool) -> void:
	var gate: AreaGate = AreaGate.new()
	gate.name = "UpperGate" if is_cover else "UpperGate%d" % roundi(at.x * 10)
	gate.area = &"upper_floors"
	gate.add_child(Barrier.make(is_cover))
	gate.notifier = VisibleOnScreenNotifier3D.new()
	gate.notifier.aabb = Barrier.bounds(is_cover)
	gate.add_child(gate.notifier)
	_mount(parent, gate, at, 0)
