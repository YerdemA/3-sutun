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
	assert_almost_eq(relative.y, .571, .001)
	assert_between(relative.x, -.91, -.49)
	assert_lt(absf(relative.z), .45)
	var wallet: Node3D = layer.get_node("Wallet")
	var offset: Vector3 = room.get_node("Nightstand2").to_local(wallet.global_position)
	assert_almost_eq(offset.y, .556, .001)
	assert_lt(absf(offset.x) + .07, .235)
	assert_lt(absf(offset.z) + .06, .2625)


func test_both_morning_environments_brighten_the_night() -> void:
	for suffix: String in ["environment", "sky"]:
		var morning: Environment = load("res://data/morning_%s.tres" % suffix)
		var night: Environment = load("res://data/night_%s.tres" % suffix)
		assert_eq(morning.background_mode, night.background_mode)
		assert_gt(morning.ambient_light_energy, night.ambient_light_energy)
		assert_lt(morning.fog_density, night.fog_density)
