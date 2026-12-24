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
	assert_eq(sign_box.get_node("Door").text, DIRECTORY.get_meta("canteen"))
	var glass: MeshInstance3D = sign_box.get_node("Case/sign_glass")
	var panel: ShaderMaterial = glass.get_active_material(0)
	assert_eq(panel.get_shader_parameter("finish"), 13)
	var words: Array[Node] = block.find_children("*", "Label3D", true, false).filter(
		func(label: Label3D) -> bool: return label.text == DIRECTORY.get_meta("canteen")
	)
	assert_eq(words.size(), 1, "one sign is enough")
