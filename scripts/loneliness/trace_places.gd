extends Node

const Ink = preload("res://scripts/loneliness/trace_ink.gd")
const Night = preload("res://scripts/atmosphere/night.gd")
const Block = preload("res://scripts/lobby/block.gd")
const GRILLE: PackedScene = preload("res://assets/models/trace_grille.glb")
const COVER: PackedScene = preload("res://assets/models/trace_cover.glb")
const FRAME: PackedScene = preload("res://assets/models/trace_frame.glb")
const LEAF: PackedScene = preload("res://assets/models/door_leaf.glb")
const SCARVES: Array[PackedScene] = [
	preload("res://assets/models/scarf_1.glb"),
	preload("res://assets/models/scarf_2.glb"),
	preload("res://assets/models/scarf_3.glb"),
	preload("res://assets/models/scarf_4.glb"),
	preload("res://assets/models/scarf_5.glb")
]

@export var block: Block
@export var night: Night
@export var interior: Node3D

var _placed: Array[Node3D] = []


func _ready() -> void:
	GameState.chapter_changed.connect(_update)
	_update.call_deferred(GameState.chapter)


func _update(chapter: GameState.Chapter) -> void:
	if not night.begun or chapter != GameState.Chapter.LONELINESS:
		for part: Node3D in _placed:
			if is_instance_valid(part):
				part.queue_free()
		_placed.clear()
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
	_hidden_door(floors[2])
	if not GameState.traces.is_area_open(&"upper_floors"):
		for side: int in [-1, 1]:
			_gate(floors[2], Vector3(side * 11.5, 0, -16.92), false)
			_gate(floors[2], Vector3(side * 7.9, 0, -18.92), false)
		for lift: String in ["WestNear", "WestFar", "EastNear", "EastFar"]:
			_gate(block.get_node(lift).get_node("Cabin"), Vector3(0, 1.3, -2.077), true)


func _hidden_door(floor_node: Node3D) -> void:
	var door: Node3D = FRAME.instantiate()
	door.name = "HiddenDoor"
	var leaf: Node3D = LEAF.instantiate()
	leaf.position = Vector3(-.5, 0, .029)
	door.add_child(leaf)
	door.visible = GameState.traces.is_room_revealed()
	GameState.traces.room_revealed.connect(door.show)
	_mount(floor_node, door, Vector3(-23.34, 0, -9.5), 90)
	_scarf(5, door, Vector3(.3, 1.0545, .115), 0)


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


func _gate(parent: Node3D, at: Vector3, panel: bool) -> void:
	var gate: AreaGate = AreaGate.new()
	gate.name = "UpperGate" if panel else "UpperGate%d" % roundi(at.x * 10)
	gate.area = &"upper_floors"
	var body: StaticBody3D = StaticBody3D.new()
	var size: Vector3 = Vector3(.337, .556, .079) if panel else Vector3(1.78, 2.16, .08)
	var center: Vector3 = Vector3.ZERO if panel else Vector3.UP * size.y * .5
	var barrier: Node3D = COVER.instantiate() if panel else GRILLE.instantiate()
	if panel:
		barrier.scale.z = 1.2
	body.add_child(barrier)
	_shape(body, size, center)
	gate.add_child(body)
	gate.notifier = VisibleOnScreenNotifier3D.new()
	gate.notifier.aabb = AABB(center - size * .5, size)
	gate.add_child(gate.notifier)
	_mount(parent, gate, at, 0)
