extends "res://scripts/opening/menu_paper.gd"

## A photograph of the three pillars at night. Every touch lets more light into the whole
## picture, until even the last pillar can be made out.

const TEXT: Resource = preload("res://data/opening_text.tres")
const INK: Color = Color(0.13, 0.11, 0.15)
const PHOTO: Vector2 = Vector2(0.176, 0.2)
## Grey of the three pillars. The last one is lost in the dark at the usual setting.
const GREYS: Array[float] = [0.2, 0.11, 0.05]
const STEPS: Array[float] = [0.8, 1.0, 1.2, 1.4, 1.6]


func _ready() -> void:
	hand = "press"
	var size: Vector2 = get_parent().get_meta("paper_size")
	write(TEXT.get_meta("light"), 0.16)
	get_child(-1).position.y = size.y * 0.34
	var means: Label3D = label(TEXT.get_meta("light_means"), 0.055, INK)
	means.position.y = -size.y * 0.39
	add_child(means)
	_panel(Vector2.ZERO, PHOTO, 0.012)
	for index: int in GREYS.size():
		var x: float = (index - 1) * 0.052
		_panel(Vector2(x, -0.004), Vector2(0.024, 0.13), GREYS[index], 0.001)
		for y: float in [-0.076, 0.068]:
			_panel(Vector2(x, y), Vector2(0.036, 0.014), GREYS[index], 0.001)
	interacted.connect(_on_touched.unbind(1))


## The next brighter step, and after the brightest the darkest again.
func _on_touched() -> void:
	var next: float = STEPS[0]
	for step: float in STEPS:
		if step > GameSettings.brightness + 0.01:
			next = step
			break
	GameSettings.brightness = next
	GameSettings.save()


## The photograph has to look the same in every light.
func _panel(at: Vector2, size: Vector2, grey: float, above: float = 0.0) -> void:
	var part: MeshInstance3D = MeshInstance3D.new()
	var quad: QuadMesh = QuadMesh.new()
	quad.size = size
	part.mesh = quad
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.disable_fog = true
	paint.albedo_color = Color(grey, grey, grey * 1.08)
	part.material_override = paint
	part.position = Vector3(at.x, at.y, 0.004 + above)
	add_child(part)
