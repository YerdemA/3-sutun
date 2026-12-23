extends GutTest


func test_wake_and_hair_spots_match_the_existing_beds() -> void:
	var preview: Node3D = add_child_autofree(
		preload("res://scenes/ending/morning_preview.tscn").instantiate()
	)
	var room: Node3D = preview.get_node("Interior")
	var layer: Node3D = preview.get_node("Morning")
	var wake: Marker3D = layer.get_node("WakeSpot")
	var hair: Marker3D = layer.get_node("HairSpot")
	assert_almost_eq(wake.position.z, room.get_node("Bed1").position.z, .05)
	assert_gt(-wake.basis.z.y, 0.0)
	assert_lt(-wake.basis.z.z, 0.0)
	var relative: Vector3 = room.get_node("Bed4").to_local(hair.global_position)
	assert_almost_eq(
		hair.global_position.y, _surface_at(room.get_node("Bed4"), hair.global_position), .0001
	)
	assert_between(relative.x, -.91, -.49)
	assert_lt(absf(relative.z), .45)
	var wallet: Node3D = layer.get_node("Wallet")
	var offset: Vector3 = room.get_node("Nightstand2").to_local(wallet.global_position)
	assert_almost_eq(offset.z, 0.0, .0001)
	var bounds: AABB = _bounds(wallet)
	var stand: AABB = _bounds(room.get_node("Nightstand2"))
	assert_almost_eq(bounds.position.y, stand.end.y, .0001)
	assert_gt(bounds.position.x, stand.position.x)
	assert_lt(bounds.end.x, stand.end.x)
	assert_gt(bounds.position.z, stand.position.z)
	assert_lt(bounds.end.z, stand.end.z)
	assert_false(bounds.grow(.003).intersects(_bounds(room.get_node("BedItems2"))))


func _bounds(root: Node3D) -> AABB:
	var result: AABB
	for part: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var box: AABB = part.global_transform * part.get_aabb()
		result = result.merge(box) if result.has_volume() else box
	return result


# The bed's collision box is taller than the visible mattress.
func _surface_at(bed: Node3D, spot: Vector3) -> float:
	var top: float = -INF
	for part: MeshInstance3D in bed.find_children("*", "MeshInstance3D", true, false):
		var points: PackedVector3Array = part.global_transform * part.mesh.get_faces()
		for i: int in range(0, points.size(), 3):
			var hit: Variant = Geometry3D.ray_intersects_triangle(
				spot + Vector3.UP, Vector3.DOWN, points[i], points[i + 1], points[i + 2]
			)
			if hit != null:
				top = maxf(top, hit.y)
	return top


func test_both_morning_environments_brighten_the_night() -> void:
	for suffix: String in ["environment", "sky"]:
		var morning: Environment = load("res://data/morning_%s.tres" % suffix)
		var night: Environment = load("res://data/night_%s.tres" % suffix)
		assert_eq(morning.background_mode, night.background_mode)
		assert_gt(morning.ambient_light_energy, night.ambient_light_energy)
		assert_lt(morning.fog_density, night.fog_density)
