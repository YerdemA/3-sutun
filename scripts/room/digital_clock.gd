extends Node3D

## A passive HH:MM display. The caller supplies a 24-hour time, in seconds.
const MASKS: Array[int] = [63, 6, 91, 79, 102, 109, 125, 7, 127, 111]
const BAR: Array[Vector2] = [
	Vector2(-15, 0),
	Vector2(-12, -3),
	Vector2(12, -3),
	Vector2(15, 0),
	Vector2(12, 3),
	Vector2(-12, 3)
]
const CENTRES: Array[Vector2] = [
	Vector2(0, 32),
	Vector2(16, 16),
	Vector2(16, -16),
	Vector2(0, -32),
	Vector2(-16, -16),
	Vector2(-16, 16),
	Vector2.ZERO
]

@export var lit: StandardMaterial3D
@export var dark: StandardMaterial3D
@export var seconds: float

@onready var digits: Array[MeshInstance3D] = [$HourTens, $HourUnits, $MinuteTens, $MinuteUnits]


func _ready() -> void:
	for digit: MeshInstance3D in digits:
		digit.mesh = _digit_mesh()
	set_time_of_day(seconds)


func set_time_of_day(value: float) -> void:
	seconds = fposmod(value, 86400.0)
	var hours: int = floori(seconds / 3600.0)
	var minutes: int = floori(seconds / 60.0) % 60
	var numbers: Array[int] = [floori(hours * .1), hours % 10, floori(minutes * .1), minutes % 10]
	for i: int in 4:
		for bar: int in 7:
			var active: bool = (MASKS[numbers[i]] & (1 << bar)) != 0
			digits[i].set_surface_override_material(bar, lit if active else dark)


func _digit_mesh() -> ArrayMesh:
	var mesh: ArrayMesh = ArrayMesh.new()
	for center: Vector2 in CENTRES:
		var pen: SurfaceTool = SurfaceTool.new()
		pen.begin(Mesh.PRIMITIVE_TRIANGLES)
		pen.set_material(dark)
		for index: int in [0, 1, 2, 0, 2, 3, 0, 3, 4, 0, 4, 5]:
			var point: Vector2 = BAR[index]
			if center.x != 0.0:
				point = point.rotated(PI / 2)
			point = (point + center) * .001
			pen.add_vertex(Vector3(point.x, point.y, 0))
		pen.commit(mesh)
	return mesh
