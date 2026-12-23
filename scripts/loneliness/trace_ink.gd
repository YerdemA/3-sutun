extends RefCounted

const WORDS: Resource = preload("res://data/trace_ink.tres")
const HAND: String = "res://assets/textures/hand/%s.png"
const SHEET: Vector2 = Vector2(.262, .349)
const CURL: float = .011
const STEPS: int = 6
const INK: Color = Color("202033")


# Keep the red wool and the ink legible even under a dead corridor light.
static func finish(body: Node3D, cloth: bool) -> void:
	var yarn: Dictionary = {
		"Garnet": Color("ac1422"),
		"Hem": Color("650d23"),
		"Thread": Color("da2833"),
		"Cotton": Color("eee1bb")
	}
	for part: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		for i: int in part.mesh.get_surface_count():
			var original: StandardMaterial3D = part.get_active_material(i) as StandardMaterial3D
			if not original:
				continue
			var mat: StandardMaterial3D = original.duplicate()
			if cloth:
				mat.albedo_color = yarn.get(original.resource_name, Color("ac1422"))
				mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat.emission_enabled = true
			mat.emission = mat.albedo_color
			mat.emission_energy_multiplier = .44 if cloth else .23
			part.set_surface_override_material(i, mat)


static func caption(parent: Node3D, id: StringName, at: Vector3, size: float) -> Label3D:
	var label: Label3D = Label3D.new()
	label.text = WORDS.get_meta(id)
	label.font_size = 48
	label.outline_size = 0
	label.pixel_size = size / label.font_size
	label.modulate = INK
	label.position = at
	parent.add_child(label)
	return label


## A sheet of paper that lies flat on the origin, drawn by hand. Its corners do not.
static func sheet(id: StringName) -> MeshInstance3D:
	var paper: MeshInstance3D = MeshInstance3D.new()
	paper.name = "Sheet"
	paper.mesh = _leaf(SHEET, CURL)
	paper.material_override = _drawn(id, BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR, .2)
	return paper


## Ink on a wall, seen from +Z.
static func writing(body: Node3D, id: StringName, size: Vector2) -> void:
	var ink: MeshInstance3D = MeshInstance3D.new()
	ink.name = "Ink"
	ink.mesh = _leaf(size, 0.0)
	ink.rotation.x = PI / 2
	ink.material_override = _drawn(id, BaseMaterial3D.TRANSPARENCY_ALPHA, 0.0)
	body.add_child(ink)


## A strip that holds the top of a sheet on a wall.
static func strip() -> MeshInstance3D:
	var tape: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(.085, .004, .041)
	tape.mesh = box
	tape.rotation.y = .12
	tape.position = Vector3(0, .002, -.172)
	var glue: StandardMaterial3D = StandardMaterial3D.new()
	glue.albedo_color = Color("c9b382")
	tape.material_override = glue
	return tape


static func _drawn(id: StringName, mode: int, glow: float) -> StandardMaterial3D:
	var drawn: StandardMaterial3D = StandardMaterial3D.new()
	var picture: Texture2D = load(HAND % id)
	drawn.albedo_texture = picture
	drawn.transparency = mode as BaseMaterial3D.Transparency
	drawn.cull_mode = BaseMaterial3D.CULL_DISABLED
	drawn.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	drawn.roughness = 1.0
	# Legible even under a dead lamp.
	drawn.emission_enabled = glow > 0.0
	drawn.emission_texture = picture
	drawn.emission_energy_multiplier = glow
	return drawn


## A flat piece in the XZ plane whose corners stand up a little.
static func _leaf(size: Vector2, curl: float) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index: int in STEPS * STEPS:
		var corner: Vector2 = Vector2(index % STEPS, floori(float(index) / STEPS))
		for step: Vector2 in [
			Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2.DOWN
		]:
			var uv: Vector2 = (corner + step) / STEPS
			var out: Vector2 = (uv - Vector2.ONE * .5).abs() * 2.0
			tool.set_uv(uv)
			tool.set_normal(Vector3.UP)
			tool.add_vertex(
				Vector3(
					(uv.x - .5) * size.x,
					.001 + curl * pow(out.x * out.y, 3.0),
					(uv.y - .5) * size.y
				)
			)
	return tool.commit()
