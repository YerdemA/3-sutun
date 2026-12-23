extends Node

## Child of the study hall. The desks trade their numbers each time the player comes in.
## Sitting down in the order of the plan lights the hall and opens the door they came
## through, which leads to the exam now.

signal solved

const StressConfig = preload("res://scripts/stress/stress_config.gd")
const HeldPage = preload("res://scripts/loneliness/held_page.gd")
const Ink = preload("res://scripts/loneliness/trace_ink.gd")
const TEXT: Resource = preload("res://data/stress_text.tres")
const INK_SIZE: float = 0.034
const EXAM: String = "res://scenes/exam_hall/exam_hall.tscn"
const CHAIR: Vector3 = Vector3(0.52, 0.9, 0.52)
## The two chairs of a desk, seen from its middle.
const CHAIRS: Array[float] = [-0.48, 0.48]
const TAG: Vector2 = Vector2(0.2, 0.15)

@export var config: StressConfig
@export var player: CharacterBody3D
@export var desks: Node3D
@export var hall: Node3D
@export var door: InteractiveDoor
@export var plan: InteractiveBody
@export var held: HeldPage

## The number of each desk, in the order of the nodes.
var numbers: Array[int] = []
var taken: int = 0

var _lamps: Array[OmniLight3D] = []
var _full: Array[float] = []


func _ready() -> void:
	# The door of the shell is only painted on. A real one stands in its frame.
	for part: String in ["part_35", "part_36"]:
		hall.get_node("Shell").find_child(part, true, false).hide()
	held.camera = player.get_node("Camera3D")
	Ink.written(plan, _plan_words(), INK_SIZE)
	plan.interacted.connect(_on_plan_used)
	numbers.assign(range(1, desks.get_child_count() + 1))
	numbers.shuffle()
	for index: int in desks.get_child_count():
		_number(desks.get_child(index), numbers[index])
	for lamp: OmniLight3D in hall.get_node("Lights").get_children():
		_lamps.append(lamp)
		_full.append(lamp.light_energy)
		lamp.light_energy *= config.dim_share
	player.connect("sat_down", _on_sat_down)
	door.toggled.connect(_on_door_toggled)


func _plan_words() -> String:
	var order: String = "  -  ".join(config.seats.map(func(seat: int) -> String: return str(seat)))
	return TEXT.get_meta("plan") % order


func _on_plan_used(_actor: CharacterBody3D) -> void:
	if held.visible:
		return
	plan.hide()
	var sheet: Node3D = Node3D.new()
	Ink.written(sheet, _plan_words(), INK_SIZE)
	await held.read(sheet, config.note_seconds)
	plan.show()


func _number(desk: Node3D, number: int) -> void:
	# On both faces of the screen in front of the chairs.
	for side: int in [-1, 1]:
		for x: float in CHAIRS:
			_tag(desk, number, Vector3(x, 0.99, -0.39 + 0.0235 * side), side)
	for x: float in CHAIRS:
		var body: Node = StaticBody3D.new()
		body.set_script(Seat)
		var seat: Seat = body as Seat
		seat.name = "Seat%d" % (CHAIRS.find(x) + 1)
		seat.set_meta("number", number)
		seat.eyes = _marker(seat, Vector3(x, 1.2, 0.5))
		seat.exit = _marker(seat, Vector3(x, 0.01, 1.24))
		var shape: CollisionShape3D = CollisionShape3D.new()
		var box: BoxShape3D = BoxShape3D.new()
		box.size = CHAIR
		shape.shape = box
		shape.position = Vector3(x, CHAIR.y / 2, 0.65)
		seat.add_child(shape)
		desk.add_child(seat)


func _marker(seat: Seat, at: Vector3) -> Marker3D:
	var marker: Marker3D = Marker3D.new()
	marker.position = at
	seat.add_child(marker)
	return marker


func _tag(desk: Node3D, number: int, at: Vector3, side: int) -> void:
	var card: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(TAG.x, TAG.y, 0.005)
	card.mesh = box
	var paper: StandardMaterial3D = StandardMaterial3D.new()
	paper.albedo_color = Color("c9c2a6")
	card.material_override = paper
	card.position = at
	card.rotation.y = 0.0 if side > 0 else PI
	var label: Label3D = Label3D.new()
	label.text = str(number)
	label.font_size = 64
	label.pixel_size = 0.0021
	label.outline_size = 5
	label.outline_modulate = Ink.INK
	label.modulate = Ink.INK
	label.position.z = 0.004
	card.add_child(label)
	desk.add_child(card)


func _on_sat_down(seat: Seat) -> void:
	if taken == config.seats.size() or not seat.has_meta("number"):
		return
	var number: int = seat.get_meta("number")
	if number == config.seats[taken]:
		taken += 1
		_light_row(taken - 1)
		$Right.play()
		if taken == config.seats.size():
			_open()
	elif taken == 0 or number != config.seats[taken - 1]:
		taken = 0
		_dim()
		$Wrong.play()


## One seat, one row of lamps.
func _light_row(row: int) -> void:
	var share: int = ceili(float(_lamps.size()) / config.seats.size())
	var glow: Tween = create_tween().set_parallel()
	for index: int in range(row * share, mini((row + 1) * share, _lamps.size())):
		glow.tween_property(_lamps[index], "light_energy", _full[index], config.lamp_seconds)


func _dim() -> void:
	for index: int in _lamps.size():
		_lamps[index].light_energy = _full[index] * config.dim_share


func _open() -> void:
	door.locked = false
	$DoorLight.shine(door, player.global_position, config.spill_energy)
	$Creak.play()
	solved.emit()


func _on_door_toggled(opening: bool) -> void:
	if not opening:
		return
	player.call("set_held", true)
	$DoorLight.flood(config.haze_open, door.swing_seconds * 0.4)
	SceneFade.change_to(get_tree(), EXAM)
