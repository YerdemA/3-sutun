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
const RoomFactory = preload("res://scripts/room/room_factory.gd")
const DIRECTORY: Resource = preload("res://data/room_directory.tres")
const CANTEEN_GUIDE: PackedScene = preload("res://scenes/lobby/canteen_guide.tscn")
const CANTEEN_SIGN: PackedScene = preload("res://scenes/lobby/canteen_sign.tscn")
const PLAQUE: PackedScene = preload("res://assets/models/door_plaque.glb")
const FOUNDATION: PackedScene = preload("res://assets/models/stair_foundation.glb")
const STORE: PackedScene = preload("res://scenes/lobby/linen_store.tscn")
const OFFICE: PackedScene = preload("res://scenes/lobby/staff_office.tscn")
const BAY: PackedScene = preload("res://scenes/lobby/service_bay.tscn")
const WASH: PackedScene = preload("res://scenes/lobby/wash_row.tscn")
const LAUNDRY: PackedScene = preload("res://scenes/lobby/laundry_suite.tscn")
const PARTITION: PackedScene = preload("res://scenes/lobby/prayer_partition.tscn")
const LINK: PackedScene = preload("res://scenes/lobby/vestibule_link.tscn")
const LANDING: PackedScene = preload("res://scenes/lobby/basement_landing.tscn")
const WINDOW: PackedScene = preload("res://scenes/lobby/landing_window.tscn")
const PLATE: PackedScene = preload("res://assets/models/landing_plate.glb")

## Its corridor wall is blank until all pages are found.
const HIDDEN_ROOM: PackedScene = preload("res://scenes/loneliness/hidden_room.tscn")
const HIDDEN_FLOOR: int = 2

var height_step: float = CONFIG.get_meta("storey")

var stops: PackedStringArray = CONFIG.get_meta("stops")
var levels: Array[Node3D] = []

var _factory: RoomFactory = RoomFactory.new()
var _doors: Array[Vector3] = []
var _rooms: Array[StaticBody3D] = []
var _floor_starts: Array[int] = []
var _landings: Dictionary[Node3D, Array] = {}
var _active_floor: int = -1
var _preview: float = DIRECTORY.get_meta("preview_distance")


func _ready() -> void:
	_factory.geometry = preload("res://assets/models/room_geometry.res")
	var fade: Vector2 = DIRECTORY.get_meta("lamp_fade")
	var shadow_start: float = DIRECTORY.get_meta("shadow_fade_start")
	for index: int in stops.size():
		_floor_starts.append(_rooms.size())
		var level: Node3D = Node3D.new()
		level.position.y = (index - 1) * height_step
		level.name = "Level%d" % index
		level.visible = false
		_landings[level] = []
		levels.append(level)
		if index > 0:
			_place(level, GALLERY, 0, 0)
		for side: int in [-1, 1]:
			_wing(level, side, index)
			_units(level, side, index)
		_number_doors(level, index)
	_floor_starts.append(_rooms.size())
	_factory.release_templates()
	for level: Node3D in levels:
		add_child(level)
	for side: int in [-1, 1]:
		for z: float in [-12.5, -15.5]:
			var lift: Node3D = _place(self, LIFT, side * 7.0, z, 0, side * 90.0)
			lift.name = ("West" if side < 0 else "East") + ("Near" if z > -14 else "Far")
			for index: int in levels.size():
				var stop: Node3D = lift.get_node("Stop%d" % index)
				stop.hide()
				_landings[levels[index]].append(stop)
	for lamp: OmniLight3D in find_children("*", "OmniLight3D", true, false):
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = fade.x
		lamp.distance_fade_shadow = shadow_start
		lamp.distance_fade_length = fade.y


func update_visibility(player: Vector3) -> void:
	for level: Node3D in levels:
		var nearby: bool = absf(level.position.y - player.y) < height_step * 1.8
		if level.visible != nearby:
			level.visible = nearby
			for stop: Node3D in _landings[level]:
				stop.visible = nearby
	var floor_index: int = clampi(roundi(player.y / height_step) + 1, 0, levels.size() - 1)
	if _active_floor != floor_index:
		if _active_floor >= 0:
			for i: int in range(_floor_starts[_active_floor], _floor_starts[_active_floor + 1]):
				_rooms[i].get_node("Contents").hide()
		_active_floor = floor_index
	var world_position: Vector3 = to_global(player)
	for i: int in range(_floor_starts[_active_floor], _floor_starts[_active_floor + 1]):
		var room: StaticBody3D = _rooms[i]
		var local: Vector3 = room.to_local(world_position)
		var contents: Node3D = room.get_node("Contents")
		var door: AnimatableBody3D = room.get_node("HallDoor")
		var inside: bool = absf(local.x) < 2.3 and local.z < 4.4 and local.z > -6.6
		var near: bool = local.distance_to(door.position) < _preview
		var open: bool = door.is_physics_processing() or absf(door.basis.x.z) > .01
		var active: bool = absf(local.y) < height_step * .5 and (inside or near or open)
		if contents.visible != active:
			contents.visible = active


## The room door of a floor that is closest to `near`, in the space of that floor.
func nearest_door(floor_index: int, near: Vector3) -> AnimatableBody3D:
	var level: Node3D = levels[floor_index]
	var nearest: AnimatableBody3D = null
	var best: float = INF
	for door: Node3D in level.find_children("HallDoor", "AnimatableBody3D", true, false):
		var away: float = level.to_local(door.global_position).distance_to(near)
		if away < best:
			best = away
			nearest = door
	return nearest


func _number_doors(level: Node3D, index: int) -> void:
	_doors.sort_custom(
		func(a: Vector3, b: Vector3) -> bool: return a.x < b.x or (a.x == b.x and a.z < b.z)
	)
	var pattern: String = DIRECTORY.get_meta("number_format")
	for i: int in _doors.size():
		var entry: Vector3 = _doors[i]
		var direction: float = 1 if entry.z < -10 else -1
		var plate: Node3D = _place(
			level, PLAQUE, entry.x, entry.z + direction * .102, 2.43, 0 if direction > 0 else 180
		)
		plate.name = "Plate%d" % (i + 1)
		var label: Label3D = Label3D.new()
		label.name = "Number"
		label.text = pattern % [stops[index], i + 1]
		label.pixel_size = .0036
		label.font_size = 46
		label.outline_size = 2
		label.position.z = .04
		plate.add_child(label)
		if index == 0:
			_label(plate, DIRECTORY.get_meta("storage" if i == 0 else "office"), 0, .32, .04)
		elif index == 1 and entry.x > 20.0 and direction > 0:
			_show_canteen(level, plate)
	_doors.clear()


func _show_canteen(level: Node3D, plate: Node3D) -> void:
	var boards: Array[Node3D] = [_place(plate, CANTEEN_SIGN, 0, 0)]
	for approach: float in [6.1, 15.0]:
		boards.append(_place(level, CANTEEN_GUIDE, approach, -9.5, 2.66))
	for board: Node3D in boards:
		for face: Label3D in board.find_children("*", "Label3D", false, false):
			face.text = DIRECTORY.get_meta("canteen")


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
	if index == HIDDEN_FLOOR and side == -1:
		_place(level, HIDDEN_ROOM, side * 11.7, -8).name = "HiddenRoom"
	else:
		_wall(level, side * 11.7, -8, 5)
	_unit(level, side * 2.3, -side, false, index == 2 and side == -1)
	_unit(level, side * 2.3, -side, true)
	_unit(level, side * 6.9, side, true)


func _basement(level: Node3D, side: int) -> void:
	_place(level, LANDING, side * 12.9, 0)
	_place(level, STORE if side < 0 else OFFICE, side * 16.5, -15.35)
	_doors.append(Vector3(side * 16.5 + .56, 0, -11))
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
		_place(bay, WASH, -1.03, 5.61)
		_label(bay, TEXT.get_meta("wash"), -1.03, 2.35, 5.85, 180.0)
		_label(bay, TEXT.get_meta("prayer"), 1.48, 2.35, 5.85, 180.0)


func _unit(level: Node3D, x: float, facing: int, front: bool, primary: bool = false) -> void:
	var entry_z: float = -8 if front else -11
	# The shell has a 1.02 m opening offset 0.56 m from its centre.
	_wall(level, x - facing * 1.125, entry_z, 2.35, false)
	_wall(level, x + facing * 1.685, entry_z, 1.23, false)
	_doors.append(Vector3(x + facing * .56, 0, entry_z))
	if primary:
		return
	var unit: StaticBody3D = _factory.create(_rooms.size())
	_rooms.append(unit)
	unit.position = Vector3(x, 0, entry_z + (4.35 if front else -4.35))
	unit.scale = Vector3(facing, 1, -1 if front else 1)
	if not front and absf(x) < 3:
		unit.name = "WestRoom" if x < 0 else "EastRoom"
	if unit.transform.basis.determinant() < 0:
		for label: Label3D in unit.find_children("*", "Label3D", true, false):
			label.scale.x = -1
	level.add_child(unit, true)


func _wing(level: Node3D, side: int, index: int) -> void:
	var wing: Node3D = _place(level, WING, side * 10.6, 0)
	wing.name = "West" if side < 0 else "East"
	wing.scale.x = side
	if index == 0:
		_place(wing, FOUNDATION, 0, 0)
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
