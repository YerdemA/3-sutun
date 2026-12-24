extends GutTest

const DORM: PackedScene = preload("res://scenes/room/dorm_room.tscn")
const DIRECTORY: Resource = preload("res://data/room_directory.tres")


func after_each() -> void:
	GameState.reset()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func test_only_the_canteen_has_a_lit_sign_when_the_hall_goes_dark() -> void:
	GameState.reset()
	GameState.chapter = GameState.Chapter.LONELINESS
	var dorm: Node3D = add_child_autofree(DORM.instantiate())
	await wait_physics_frames(4)
	var block: Node3D = dorm.get_node("Block")
	var signs: Array[Node] = block.find_children("CanteenSign", "Node3D", true, false)
	assert_eq(signs.size(), 1)
	if signs.is_empty():
		return
	var sign_box: Node3D = signs[0]
	assert_eq(sign_box.get_parent().get_parent(), block.levels[1])
	assert_gt(sign_box.position.y + sign_box.get_parent().position.y, 2.1)
	var spill: SpotLight3D = sign_box.get_node("Spill")
	assert_true(spill.visible)
	assert_gt(spill.light_energy, 0.0)
	for side: String in ["Hall", "End", "Door"]:
		var face: Label3D = sign_box.get_node(side)
		assert_eq(face.text, DIRECTORY.get_meta("canteen"))
	var glass: MeshInstance3D = sign_box.get_node("Case/sign_west")
	var panel: ShaderMaterial = glass.get_active_material(0)
	assert_eq(panel.get_shader_parameter("finish"), 13)
	var guides: Array[Node] = block.levels[1].find_children("CanteenGuide*", "Node3D", false, false)
	assert_eq(guides.size(), 2)
	for guide: Node3D in guides:
		var face: Label3D = guide.get_node("Hall")
		assert_eq(face.text, DIRECTORY.get_meta("canteen"))
		assert_lt(face.global_basis.z.x, -0.99)
		var dim: ShaderMaterial = guide.get_node("Case/guide_panel").get_active_material(0)
		var tint: Color = dim.get_shader_parameter("tint")
		assert_eq(dim.get_shader_parameter("finish"), 13)
		assert_lt(tint.v, panel.get_shader_parameter("tint").v, "the door stays the brightest")
