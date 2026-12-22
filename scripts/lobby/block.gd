extends Node3D

const INFILL: PackedScene = preload("res://assets/models/hall_infill.glb")
const CONFIG: Resource = preload("res://data/lift.tres")
const TEXT: Resource = preload("res://data/lobby_text.tres")
const GALLERY: PackedScene = preload("res://scenes/lobby/residential_hall.tscn")
const WING: PackedScene = preload("res://scenes/lobby/wing_shell.tscn")
const ENTRY: PackedScene = preload("res://scenes/lobby/entry_wing.tscn")
const LIFT: PackedScene = preload("res://scenes/lobby/lift.tscn")
const FLIGHT: PackedScene = preload("res://scenes/lobby/half_flight.tscn")
const ESCAPE: PackedScene = preload("res://scenes/lobby/escape_flight.tscn")
const SCREEN: PackedScene = preload("res://assets/models/escape_screen.glb")
const TURN: PackedScene = preload("res://scenes/lobby/stair_turn.tscn")
const DOOR: PackedScene = preload("res://scenes/lobby/fire_door.tscn")
const ROOM: PackedScene = preload("res://scenes/room/unit.tscn")
const BAY: PackedScene = preload("res://scenes/lobby/service_bay.tscn")
const WASH: PackedScene = preload("res://scenes/lobby/wash_row.tscn")
const LAUNDRY: PackedScene = preload("res://scenes/lobby/laundry_suite.tscn")
const PARTITION: PackedScene = preload("res://scenes/lobby/prayer_partition.tscn")
const LINK: PackedScene = preload("res://scenes/lobby/vestibule_link.tscn")
const LANDING: PackedScene = preload("res://scenes/lobby/basement_landing.tscn")
const WINDOW: PackedScene = preload("res://scenes/lobby/landing_window.tscn")
const PLATE: PackedScene = preload("res://assets/models/landing_plate.glb")

var height_step: float = CONFIG.get_meta("storey")

var stops: PackedStringArray = CONFIG.get_meta("stops")
var levels: Array[Node3D] = []


func _ready() -> void:
	for index: int in stops.size():
		var level: Node3D = Node3D.new()
		level.position.y = (index - 1) * height_step
		level.name = "Level%d" % index
		add_child(level)
		levels.append(level)
		if index > 0:
			_place(level, GALLERY, 0, 0)
		for side: int in [-1, 1]:
			_wing(level, side, index)
			_units(level, side, index)
	for side: int in [-1, 1]:
		for z: float in [-12.5, -15.5]:
			var lift: Node3D = _place(self, LIFT, side * 7.0, z, 0, side * 90.0)
			lift.name = ("West" if side < 0 else "East") + ("Near" if z > -14 else "Far")


func update_visibility(height: float) -> void:
	for index: int in levels.size():
		levels[index].visible = absf(levels[index].position.y - height) < height_step * 1.8


func _units(level: Node3D, side: int, index: int) -> void:
	if index == 0:
		_basement(level, side)
		return
	# Both ends have a mirrored pair on each side of the corridor.
	for front: bool in [false, true]:
		_unit(level, side * 16.5, side, front)
		_unit(level, side * 21.1, -side, front)
	if index == 1:
		_place(level, ENTRY, side * 10.5, 3.2)
		_place(level, LINK, side * 10.5, -8)
		_wall(level, side * 4, -8, 8)
		_wall(level, side * 13.6, -8, 1.2)
		_wall(level, side * 2.3, -11, 4.6)
		return
	_wall(level, side * 11.7, -8, 5)
	_unit(level, side * 2.3, -side, false, index == 2 and side == -1)
	_unit(level, side * 2.3, -side, true)
	_unit(level, side * 6.9, side, true)


func _basement(level: Node3D, side: int) -> void:
	_place(level, LANDING, side * 12.9, 0)
	_unit(level, side * 16.5, side, false)
	if side == 1:
		var suite: Node3D = _place(level, LAUNDRY, 12.9, -8)
		suite.name = "Laundry"
		_label(suite, TEXT.get_meta("laundry"), 0, 2.48, -.13, 180, .005)
		_wall(level, 7.55, -8, 1.1)
		_wall(level, 18.25, -8, 1.1)
	else:
		_wall(level, -7.5, -8, 1)
		_wall(level, -15.9, -8, 5.8)
		var bay: Node3D = _place(level, BAY, -10.5, -8)
		_place(bay, PARTITION, 0, 0)
		_place(bay, WASH, -1.03, 5.5)
		_label(bay, TEXT.get_meta("wash"), -1.03, 2.35, 5.85, 180.0)
		_label(bay, TEXT.get_meta("prayer"), 1.48, 2.35, 5.85, 180.0)


func _unit(level: Node3D, x: float, facing: int, front: bool, primary: bool = false) -> void:
	var entry_z: float = -8 if front else -11
	# The shell has a 1.02 m opening offset 0.56 m from its centre.
	_wall(level, x - facing * 1.125, entry_z, 2.35, false)
	_wall(level, x + facing * 1.685, entry_z, 1.23, false)
	if primary:
		return
	var unit: Node3D = ROOM.instantiate()
	unit.position = Vector3(x, 0, entry_z + (4.35 if front else -4.35))
	unit.scale = Vector3(facing, 1, -1 if front else 1)
	if not front and absf(x) < 3:
		unit.name = "WestRoom" if x < 0 else "EastRoom"
	if unit.transform.basis.determinant() < 0:
		for label: Label3D in unit.find_children("*", "Label3D", false):
			label.scale.x = -1
	level.add_child(unit, true)


func _wing(level: Node3D, side: int, index: int) -> void:
	var wing: Node3D = _place(level, WING, side * 10.6, 0)
	wing.name = "West" if side < 0 else "East"
	wing.scale.x = side
	_place(wing, DOOR, -2.3, -16.99)
	_label(level, TEXT.get_meta("exit"), side * 8.8, 2.5, -16.85)
	_label(level, stops[index], side * 14.08, 2.16, -15, -90.0 * side, 0.018)
	_place(level, PLATE, side * 8.05, -16.88, 1.59)
	_label(level, stops[index], side * 8.05, 1.77, -16.83, 0, .006)
	for fire: bool in [false, true]:
		var x: float = -1.8 if fire else 1.8
		var z: float = -19 if fire else -17
		var rear_z: float = -23.96 if fire else -21.92
		var center: float = side * (10.6 + x)
		if index == 0:
			_cap(level, center, rear_z, .9)
			_wall(wing, x + .9, z, 1.8)
		if index == stops.size() - 1:
			_cap(level, center, rear_z, 2.7)
			_wall(wing, x - .9, z, 1.8)
			continue
		var flight: PackedScene = ESCAPE if fire else FLIGHT
		_place(wing, flight, x - .9, z)
		_place(wing, TURN, x, z)
		# Place on the unmirrored level so the right sash always opens.
		_place(level, WINDOW, center, rear_z, height_step / 2)
		_place(wing, flight, x + .9, z - 3, height_step / 2, 180)
		if fire:
			_place(wing, SCREEN, x, z, -1.8)


func _cap(level: Node3D, x: float, z: float, y: float) -> void:
	var wall: Node3D = _place(level, INFILL, x, z, y)
	wall.scale = Vector3(3.6, 1.8 / 3.18, 1)


func _wall(parent: Node3D, x: float, z: float, width: float, visible_wall: bool = true) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	var collider: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(width, 3.18, .12)
	collider.shape = box
	body.add_child(collider)
	body.position = Vector3(x, 1.59, z)
	if visible_wall:
		var panel: Node3D = INFILL.instantiate()
		panel.scale.x = width
		body.add_child(panel)
	parent.add_child(body)


func _place(
	parent: Node3D, scene: PackedScene, x: float, z: float, y: float = 0, angle: float = 0
) -> Node3D:
	var item: Node3D = scene.instantiate()
	item.position = Vector3(x, y, z)
	item.rotation_degrees.y = angle
	parent.add_child(item, true)
	return item


func _label(
	parent: Node3D,
	caption: String,
	x: float,
	y: float,
	z: float,
	angle: float = 0,
	size: float = .003
) -> void:
	var label: Label3D = Label3D.new()
	label.text = caption
	label.position = Vector3(x, y, z)
	label.rotation_degrees.y = angle
	label.pixel_size = size
	label.font_size = 48
	label.outline_size = 6
	parent.add_child(label)
