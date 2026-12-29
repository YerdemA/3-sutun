extends Node3D

## Red wool tied around the pin of the notice. It hangs there once somebody has seen the end.

const RED: Color = Color("ac1422")
const SIDES: int = 5

## How far the two ends hang down.
@export var ends: Vector2 = Vector2(0.56, 0.35)
@export var thickness: float = 0.0065


func _ready() -> void:
	var wool: SurfaceTool = SurfaceTool.new()
	wool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var knot: PackedVector3Array = []
	for index: int in 13:
		var turn: float = TAU * index / 12.0
		knot.append(Vector3(cos(turn) * 0.02, sin(turn) * 0.02, 0.004 * sin(turn * 2.0)))
	_strand(wool, knot)
	_strand(wool, _hanging(-0.012, ends.x, 0.0))
	_strand(wool, _hanging(0.014, ends.y, 1.7))
	wool.generate_normals()
	var part: MeshInstance3D = MeshInstance3D.new()
	part.name = "Wool"
	part.mesh = wool.commit()
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_color = RED
	paint.roughness = 1.0
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	part.material_override = paint
	add_child(part)


## From the lower side of the knot straight down, as crooked as wool is.
func _hanging(aside: float, length: float, start: float) -> PackedVector3Array:
	var points: PackedVector3Array = []
	for index: int in 11:
		var share: float = index / 10.0
		var bend: float = sin(start + share * 5.0) * 0.011 * share
		points.append(Vector3(aside + bend, -0.018 - length * share, 0.004))
	return points


func _strand(wool: SurfaceTool, points: PackedVector3Array) -> void:
	var rings: Array[PackedVector3Array] = []
	for index: int in points.size():
		var ahead: Vector3 = points[mini(index + 1, points.size() - 1)] - points[maxi(index - 1, 0)]
		var across: Vector3 = ahead.normalized().cross(Vector3.BACK).normalized()
		var ring: PackedVector3Array = []
		for side: int in SIDES:
			var turn: float = TAU * side / SIDES
			ring.append(points[index] + (across * cos(turn) + Vector3.BACK * sin(turn)) * thickness)
		rings.append(ring)
	for index: int in rings.size() - 1:
		for side: int in SIDES:
			var next: int = (side + 1) % SIDES
			for corner: Vector3 in [
				rings[index][side],
				rings[index][next],
				rings[index + 1][next],
				rings[index][side],
				rings[index + 1][next],
				rings[index + 1][side]
			]:
				wool.add_vertex(corner)
