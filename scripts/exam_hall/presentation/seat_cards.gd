extends Node

## Every desk of the exam has a small card with its number. One of them was circled by the
## same hand as on the lecture note, so the player knows where to sit.

const Ink = preload("res://scripts/loneliness/trace_ink.gd")
const STYLE: Resource = preload("res://data/exam_presentation.tres")
const CARD: Vector3 = Vector3(0.27, 0.17, 0.004)
## The far corner of the table top, seen from its middle.
const SPOT: Vector3 = Vector3(0.3, 0.759, -0.2)
const TILT: float = -0.32
const RING: Vector2 = Vector2(0.108, 0.062)
const RING_WIDTH: float = 0.013
const RING_STEPS: int = 26
const RED: Color = Color("c0201a")
const PAPER: Color = Color("cfc8ae")

@export var desks: Node3D
@export var own_seat: Seat


func _ready() -> void:
	var paper: StandardMaterial3D = StandardMaterial3D.new()
	paper.albedo_color = PAPER
	for index: int in desks.get_child_count():
		var desk: Node3D = desks.get_child(index)
		var card: MeshInstance3D = _card(STYLE.get_meta("first_seat") + index, paper)
		desk.add_child(card)
		if desk.is_ancestor_of(own_seat):
			card.add_child(_ring())


func _card(number: int, paper: Material) -> MeshInstance3D:
	var card: MeshInstance3D = MeshInstance3D.new()
	card.name = "SeatCard"
	var box: BoxMesh = BoxMesh.new()
	box.size = CARD
	card.mesh = box
	card.material_override = paper
	card.rotation.x = TILT
	card.position = SPOT + Vector3.UP * (CARD.y * cos(TILT) / 2.0)
	var label: Label3D = Label3D.new()
	label.name = "Number"
	label.text = str(number)
	label.font_size = 56
	label.pixel_size = 0.0019
	label.outline_size = 3
	label.outline_modulate = Ink.INK
	label.modulate = Ink.INK
	label.position.z = CARD.z / 2.0 + 0.001
	card.add_child(label)
	# The back half of the folded card, so that it stands by itself.
	var back: MeshInstance3D = MeshInstance3D.new()
	back.name = "Back"
	back.mesh = box
	back.material_override = paper
	back.rotation.x = -2.0 * TILT
	var fold: Vector3 = Vector3(0, CARD.y / 2.0, 0)
	back.position = fold - Basis(Vector3.RIGHT, -2.0 * TILT) * fold
	card.add_child(back)
	return card


## Drawn in one go, the end runs past the beginning.
func _ring() -> MeshInstance3D:
	var line: ImmediateMesh = ImmediateMesh.new()
	line.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for step: int in RING_STEPS + 1:
		var share: float = float(step) / RING_STEPS
		var angle: float = 1.9 + share * TAU * 1.08
		var out: Vector2 = Vector2(cos(angle), sin(angle))
		var reach: float = 1.0 + 0.07 * sin(angle * 2.0 + 0.6) + 0.08 * share
		for side: float in [-0.5, 0.5]:
			var at: Vector2 = out * (RING * reach + Vector2.ONE * RING_WIDTH * side)
			line.surface_set_normal(Vector3.BACK)
			line.surface_add_vertex(Vector3(at.x, at.y, 0.0))
	line.surface_end()
	var red: StandardMaterial3D = StandardMaterial3D.new()
	red.albedo_color = RED
	red.cull_mode = BaseMaterial3D.CULL_DISABLED
	var ring: MeshInstance3D = MeshInstance3D.new()
	ring.name = "Ring"
	ring.mesh = line
	ring.material_override = red
	ring.position.z = CARD.z / 2.0 + 0.002
	return ring
