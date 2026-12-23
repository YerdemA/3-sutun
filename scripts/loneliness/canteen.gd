extends StaticBody3D

## The cafeteria at night. The chairs are up on the tables, one place is laid for one person.
## Once the page is taken, every place is laid and every chair pulled out, but only where
## nobody looks. Lamps come on softly, and nobody is there.

signal filled

const CHAIR: PackedScene = preload("res://assets/models/canteen_chair.glb")
const TRAY: PackedScene = preload("res://assets/models/canteen_tray.glb")
const TOP: float = 0.75
## The laid place, in the middle of the first table.
const LAID: int = 4

@export var tables: Array[Vector3] = [
	Vector3(-4.0, 0, -1.2),
	Vector3(-0.9, 0, -1.2),
	Vector3(2.2, 0, -1.2),
	Vector3(-4.0, 0, 2.1),
	Vector3(-0.9, 0, 2.1),
	Vector3(2.2, 0, 2.1)
]
@export var seat_gap: float = 0.8
@export var up_from_middle: float = 0.22
@export var down_from_middle: float = 0.74
## A chair closer than this to the player stays as it is.
@export var clear_distance: float = 1.3
@export var unseen_seconds: float = 0.25
@export var lamp_energy: float = 0.75
@export var lamp_seconds: float = 6.0

var player: CharacterBody3D
var chairs: Array[Node3D] = []
var trays: Array[Node3D] = []
var down: Array[bool] = []
var entered: bool = false

var _unseen: Array[float] = []
var _filling: bool = false

@onready var page_spot: Marker3D = $PageSpot
@onready var _kitchen: AudioStreamPlayer3D = $Kitchen


func _ready() -> void:
	for table: Vector3 in tables:
		_solid(table + Vector3(0, TOP / 2.0, 0), Vector3(2.4, TOP, 0.8))
		for side: float in [-1.0, 1.0]:
			for seat: float in [-seat_gap, 0.0, seat_gap]:
				_place(table + Vector3(seat, 0, 0), side)
	_set_down(LAID)
	trays[LAID].show()
	set_process(false)


## `is_over` is a cafeteria whose page has been taken earlier.
func begin(actor: CharacterBody3D, is_over: bool) -> void:
	player = actor
	if is_over:
		for index: int in chairs.size():
			_lay(index)
		for lamp: OmniLight3D in $Lamps.get_children():
			lamp.light_energy = lamp_energy
		return
	_kitchen.play()


func arrive() -> void:
	if not entered:
		entered = true
		player.get_node("InnerVoice").think("canteen")


func fill() -> void:
	if _filling:
		return
	_filling = true
	# Somebody was washing up behind the shutter all the time.
	var quiet: Tween = create_tween()
	quiet.tween_property(_kitchen, "volume_db", -60.0, 0.6)
	quiet.tween_callback(_kitchen.stop)
	var light: Tween = create_tween().set_parallel()
	for lamp: OmniLight3D in $Lamps.get_children():
		light.tween_property(lamp, "light_energy", lamp_energy, lamp_seconds)
	set_process(true)


func _process(delta: float) -> void:
	var camera: Camera3D = player.get_node("Camera3D")
	for index: int in chairs.size():
		if down[index]:
			continue
		var spot: Vector3 = to_global(_middle(index))
		var seen: bool = camera.is_position_in_frustum(spot)
		_unseen[index] = 0.0 if seen else _unseen[index] + delta
		if (
			_unseen[index] > unseen_seconds
			and spot.distance_to(player.global_position) > clear_distance
		):
			_lay(index)
	if false not in down:
		set_process(false)
		player.get_node("InnerVoice").think("canteen_full")
		filled.emit()


func _place(at: Vector3, side: float) -> void:
	var chair: Node3D = CHAIR.instantiate()
	add_child(chair)
	# Upside down, the seat lies on the table and the back hangs over its edge.
	chair.position = at + Vector3(0, TOP + 0.465, up_from_middle * side)
	chair.basis = Basis(Vector3.UP, 0.0 if side > 0.0 else PI) * Basis(Vector3.BACK, PI)
	chairs.append(chair)
	var tray: Node3D = TRAY.instantiate()
	add_child(tray)
	tray.position = at + Vector3(0, TOP, 0.21 * side)
	tray.rotation.y = 0.0 if side > 0.0 else PI
	tray.hide()
	trays.append(tray)
	down.append(false)
	_unseen.append(0.0)


func _middle(index: int) -> Vector3:
	var table: Vector3 = tables[floori(index / 6.0)]
	return table + Vector3((index % 3 - 1) * seat_gap, 0.6, _side(index) * 0.5)


func _side(index: int) -> float:
	return -1.0 if index % 6 < 3 else 1.0


func _lay(index: int) -> void:
	if not down[index]:
		_set_down(index)
	trays[index].show()


## Pulled out a little and turned, as if somebody had just sat down.
func _set_down(index: int) -> void:
	var side: float = _side(index)
	var spot: Vector3 = _middle(index)
	spot.y = 0.0
	spot.z = tables[floori(index / 6.0)].z + side * down_from_middle
	var turn: float = deg_to_rad(sin(index * 2.4) * 9.0)
	chairs[index].position = spot
	chairs[index].basis = Basis(Vector3.UP, (0.0 if side > 0.0 else PI) + turn)
	down[index] = true
	_solid(spot + Vector3(0, 0.43, 0), Vector3(0.4, 0.86, 0.4))


func _solid(at: Vector3, size: Vector3) -> void:
	var hit: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	hit.shape = box
	hit.position = at
	add_child(hit)
