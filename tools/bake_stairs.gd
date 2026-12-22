extends SceneTree

const StaticBatch = preload("res://scripts/rendering/static_batch.gd")


func _initialize() -> void:
	for name: String in ["half_flight", "escape_flight"]:
		var path: String = "res://assets/models/" + name
		var source: PackedScene = load(path + ".glb")
		var flight: Node3D = source.instantiate()
		var mesh: ArrayMesh = StaticBatch.combine([flight])
		flight.free()
		var result: Error = ResourceSaver.save(mesh, path + ".res", ResourceSaver.FLAG_COMPRESS)
		if result != OK:
			quit(result)
			return
	quit()
