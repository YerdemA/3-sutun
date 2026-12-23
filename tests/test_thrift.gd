extends GutTest

## What nobody sees costs nothing.

const DORM: PackedScene = preload("res://scenes/room/dorm_room.tscn")

var dorm: Node3D


func before_each() -> void:
	GameState.reset()
	GameState.chapter = GameState.Chapter.STRESS
	dorm = add_child_autofree(DORM.instantiate())
	await wait_physics_frames(4)


func after_each() -> void:
	GameState.reset()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func test_the_front_of_the_building_is_one_piece() -> void:
	for path: String in ["Facade", "Mullions"]:
		var front: Node3D = dorm.get_node("Grounds/Building").get_node(path)
		var shown: Array[Node] = front.find_children("*", "MeshInstance3D", true, false).filter(
			func(part: MeshInstance3D) -> bool: return part.is_visible_in_tree()
		)
		assert_eq(shown.size(), 1, path)


func test_no_floor_hides_a_stair_or_a_lift() -> void:
	var config: Resource = dorm.get_node("Thrift").config
	var block: Node3D = dorm.get_node("Block")
	var open: Array[Vector2] = []
	for lift: String in ["WestNear", "WestFar", "EastNear", "EastFar"]:
		var cabin: Vector3 = block.to_local(block.get_node(lift).cabin.global_position)
		open.append(Vector2(cabin.x, cabin.z))
	for side: int in [-1, 1]:
		open.append(Vector2(side * 12.4, -19))
		open.append(Vector2(side * 8.8, -21))
	for area: Rect2 in config.solid_everywhere + config.solid_upstairs:
		for spot: Vector2 in open:
			assert_false(area.grow(0.3).has_point(spot), "%s over %s" % [area, spot])


func test_small_things_fade_and_lamps_do_not() -> void:
	var thrift: Node = dorm.get_node("Thrift")
	var small: MeshInstance3D = MeshInstance3D.new()
	small.mesh = BoxMesh.new()
	small.scale = Vector3.ONE * 0.2
	add_child_autofree(small)
	thrift._fade_out(small)
	assert_gt(small.visibility_range_end, 10.0)
	var lamp: MeshInstance3D = small.duplicate()
	var glow: StandardMaterial3D = StandardMaterial3D.new()
	glow.emission_enabled = true
	lamp.material_override = null
	lamp.set_surface_override_material(0, glow)
	lamp.visibility_range_end = 0.0
	add_child_autofree(lamp)
	thrift._fade_out(lamp)
	assert_eq(lamp.visibility_range_end, 0.0)


func test_a_mirror_rests_until_somebody_looks_at_it() -> void:
	var mirrors: Node3D = dorm.get_node("Mirrors")
	mirrors.set_process(false)
	var cabin: Node3D = dorm.get_node("Block/WestNear").cabin
	var player: CharacterBody3D = dorm.get_node("%Player")
	player.set_physics_process(false)
	player.global_position = cabin.to_global(Vector3(0.2, 0.03, -1.1))
	player.camera.look_at(cabin.to_global(mirrors.LIFT_GLASS))
	await wait_physics_frames(2)
	mirrors._process(0.01)
	var view: SubViewport = mirrors.get_node("Pane").view
	assert_eq(view.render_target_update_mode, SubViewport.UPDATE_ALWAYS)
	player.camera.look_at(cabin.to_global(Vector3(3, 1.6, -1.1)))
	mirrors._process(0.01)
	assert_eq(view.render_target_update_mode, SubViewport.UPDATE_DISABLED)
