extends RefCounted

const ROOM: PackedScene = preload("res://scenes/room/unit.tscn")
const DUVET: PackedScene = preload("res://assets/models/dorm_duvet.glb")
const STYLE: Resource = preload("res://data/room_directory.tres")

var geometry: Resource = Resource.new()
var _templates: Dictionary[int, StaticBody3D] = {}


func create(index: int) -> StaticBody3D:
	var palette: PackedColorArray = STYLE.get_meta("linen")
	var variant: int = index % palette.size()
	if not _templates.has(variant):
		_templates[variant] = _prepare(variant)
	var room: StaticBody3D = _templates[variant].duplicate(Node.DUPLICATE_SCRIPTS)
	room.get_node("Contents/Furniture").set_meta("linen", palette[variant])
	room.get_node("Contents/Bedding4").set_meta("linen", palette[variant])
	return room


func release_templates() -> void:
	for template: StaticBody3D in _templates.values():
		template.free()
	_templates.clear()


func _prepare(variant: int) -> StaticBody3D:
	var room: StaticBody3D = ROOM.instantiate()
	var offsets: PackedFloat32Array = STYLE.get_meta("desk_offsets")
	var angles: PackedFloat32Array = STYLE.get_meta("chair_angles")
	for i: int in range(1, 5):
		var slot: int = (variant + i) % angles.size()
		var chair: Node3D = room.get_node("Chair%d" % i)
		chair.rotation_degrees.y = angles[slot]
		chair.position.x += offsets[slot]
		var shape: CollisionShape3D = room.get_node("Chair%dCollision" % i)
		shape.position.x = chair.position.x
		shape.rotation.y = chair.rotation.y
		var books: Node3D = room.get_node_or_null("Books%d" % i)
		if books:
			books.position.z += offsets[slot]
			books.rotation_degrees.y = angles[(slot + 1) % angles.size()]
	var contents: Node3D = Node3D.new()
	contents.name = "Contents"
	room.add_child(contents)
	var furniture: Array[Node3D] = []
	for child: Node3D in room.get_children():
		if child == contents or child is CollisionShape3D or child is PhysicsBody3D:
			continue
		if child is Label3D or child is Light3D:
			child.owner = null
			room.remove_child(child)
			contents.add_child(child)
		elif child.name not in [&"Trim", &"Threshold", &"Shell"]:
			furniture.append(child)
	# Keep the reflected washroom separate so its winding stays unchanged.
	var washroom: Node3D = room.get_node("Bathroom/Model")
	washroom.owner = null
	washroom.get_parent().remove_child(washroom)
	contents.add_child(washroom)
	_batch(
		room, [room.get_node("Shell"), room.get_node("Trim"), room.get_node("Threshold")], "Shell"
	)
	_batch(contents, furniture, "Furniture", str(variant))
	var bedding: Node3D = DUVET.instantiate()
	bedding.position = room.get_node("Bed4Collision").position
	bedding.position.y = 0
	_batch(contents, [bedding], "Bedding4")
	contents.visible = false
	return room


# Bake only static parts. Moving doors, lights and collision shapes remain independent.
func _batch(parent: Node3D, roots: Array[Node3D], title: String, suffix: String = "") -> void:
	var id: String = title + suffix
	if not geometry.has_meta(id):
		geometry.set_meta(id, _combine(roots))
	for source: Node3D in roots:
		source.free()
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.name = title
	instance.mesh = geometry.get_meta(id)
	parent.add_child(instance)


func _combine(roots: Array[Node3D]) -> ArrayMesh:
	var groups: Dictionary[String,SurfaceTool] = {}
	for source: Node3D in roots:
		for part: MeshInstance3D in source.find_children("*", "MeshInstance3D", true, false):
			var pose: Transform3D = part.transform
			var node: Node3D = part.get_parent()
			while node != source:
				pose = node.transform * pose
				node = node.get_parent()
			for i: int in part.mesh.get_surface_count():
				var material: Material = part.get_active_material(i)
				var key: String = material.resource_name
				if not groups.has(key):
					var tool: SurfaceTool = SurfaceTool.new()
					tool.begin(Mesh.PRIMITIVE_TRIANGLES)
					var copy: Material = material.duplicate()
					copy.resource_name = key
					tool.set_material(copy)
					groups[key] = tool
				groups[key].append_from(part.mesh, i, source.transform * pose)
	var combined: ArrayMesh = ArrayMesh.new()
	for group: SurfaceTool in groups.values():
		group.commit(combined)
	return combined
