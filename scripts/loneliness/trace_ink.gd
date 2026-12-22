extends RefCounted

const WORDS: Resource = preload("res://data/trace_ink.tres")
const PAPER: PackedScene = preload("res://assets/models/trace_page.glb")
const INK: Color = Color("202033")


# Keep the red wool and the ink legible even under a dead corridor light.
static func finish(body: TracePickup, cloth: bool) -> void:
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
	label.position = at
	label.font_size = 48
	label.outline_size = 0
	label.pixel_size = size / label.font_size
	label.modulate = INK
	parent.add_child(label)
	return label


static func page(body: TracePickup, index: int) -> void:
	body.add_child(PAPER.instantiate())
	finish(body, false)
	var sheet: Node3D = Node3D.new()
	sheet.rotation.x = -PI / 2
	sheet.position.y = .003
	body.add_child(sheet)
	if index < 5:
		# The strip spans the top edge and sticks to the wall above it.
		var strip: MeshInstance3D = MeshInstance3D.new()
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3(.085, .041, .004)
		strip.mesh = box
		strip.rotation.z = -.12
		strip.position.y = .172
		strip.position.z = -.001
		var glue: StandardMaterial3D = StandardMaterial3D.new()
		glue.albedo_color = Color("c9b382")
		strip.material_override = glue
		sheet.add_child(strip)
		var size: float = .026 if index < 3 else .023
		caption(sheet, body.trace_id, Vector3(.01, .014, .001), size).rotation.z = .04
	elif index == 5:
		caption(sheet, body.trace_id, Vector3(.01, -.102, .001), .024)
		_sketch(sheet, Vector3(.01, .025, .001), .35, 0)
	else:
		_sketch(sheet, Vector3(.01, 0, .001), .39, -1)


static func writing(body: TracePickup, index: int) -> void:
	var faint: bool = index == 4
	if not faint:
		var words: Label3D = caption(body, body.trace_id, Vector3(-.18, 0, .004), .102)
		words.rotation.z = -.032 * index
		words.modulate = INK.lerp(Color("413342"), .12 * index)
	_sketch(body, Vector3(0 if faint else .49, 0, .004), 1, index)


# One flat pencil mesh per drawing. The last wall keeps only fragments of the outline.
static func _sketch(parent: Node3D, at: Vector3, factor: float, stage: int) -> void:
	var lines: Array[PackedVector2Array] = []
	if stage < 0:
		for x: float in [-.16, 0, .16]:
			var h: float = .24 if x else .31
			lines.append(_oval(Vector2(x, h - .05), .047))
			lines.append(
				PackedVector2Array([Vector2(x - .06, -h), Vector2(x, h - .1), Vector2(x + .05, -h)])
			)
			lines.append(
				PackedVector2Array(
					[Vector2(x - .06, -.06), Vector2(x, h - .11), Vector2(x + .06, -.1)]
				)
			)
	else:
		lines.append(_oval(Vector2(0, .146), .094))
		lines.append(
			PackedVector2Array(
				[Vector2(-.102, -.13), Vector2(0, .052), Vector2(.105, -.13), Vector2(-.102, -.13)]
			)
		)
		lines.append(
			PackedVector2Array([Vector2(-.12, .02), Vector2(0, -.036), Vector2(.134, .05)])
		)
		lines.append(
			PackedVector2Array([Vector2(-.043, .134), Vector2(0, .102), Vector2(.048, .136)])
		)
		for side: int in [-1, 1]:
			lines.append(
				PackedVector2Array([Vector2(.035 * side, -.13), Vector2(.058 * side, -.235)])
			)
			lines.append(
				PackedVector2Array([Vector2(.036 * side, .18), Vector2(.035 * side, .158)])
			)
			lines.append(
				PackedVector2Array(
					[Vector2(.08 * side, .19), Vector2(.14 * side, .14), Vector2(.149 * side, .09)]
				)
			)
		if stage == 0:
			# Market awning and stalls on both sides of the child.
			for side: int in [-1, 1]:
				lines.append(
					PackedVector2Array(
						[
							Vector2(.26 * side, -.22),
							Vector2(.26 * side, .18),
							Vector2(.17 * side, .18),
							Vector2(.21 * side, .27),
							Vector2(.28 * side, .27)
						]
					)
				)
	var vertices: PackedVector3Array = []
	for line: PackedVector2Array in lines:
		for i: int in range(1, line.size()):
			if stage == 4 and i % 3 == 0:
				continue
			var a: Vector2 = line[i - 1]
			var b: Vector2 = line[i]
			var d: Vector2 = (b - a).orthogonal().normalized() * (.009 - .001 * stage)
			for p: Vector2 in [a - d, a + d, b + d, b + d, b - d, a - d]:
				vertices.append(Vector3(p.x, p.y, 0) * factor)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var pencil: StandardMaterial3D = StandardMaterial3D.new()
	pencil.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pencil.cull_mode = BaseMaterial3D.CULL_DISABLED
	pencil.albedo_color = INK.lerp(Color("2d2433"), maxi(stage, 0) * .2)
	var drawing: MeshInstance3D = MeshInstance3D.new()
	drawing.mesh = mesh
	drawing.position = at
	drawing.material_override = pencil
	parent.add_child(drawing)


static func _oval(center: Vector2, radius: float) -> PackedVector2Array:
	var points: PackedVector2Array = []
	for i: int in 13:
		points.append(center + Vector2.from_angle(i * TAU / 12) * radius)
	return points
