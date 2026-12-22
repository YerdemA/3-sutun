extends RefCounted


static func combine(roots: Array[Node3D]) -> ArrayMesh:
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
