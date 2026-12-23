extends GutTest

const DORM: PackedScene = preload("res://scenes/room/dorm_room.tscn")

var dorm: Node3D
var mirrors: Node3D
var player: CharacterBody3D


func before_each() -> void:
	GameState.reset()
	GameState.chapter = GameState.Chapter.STRESS
	dorm = add_child_autofree(DORM.instantiate())
	await wait_physics_frames(4)
	mirrors = dorm.get_node("Mirrors")
	mirrors.set_process(false)
	mirrors.config = mirrors.config.duplicate()
	mirrors.config.haunted_looks = [2] as Array[int]
	player = dorm.get_node("%Player")
	player.set_physics_process(false)


func after_each() -> void:
	GameState.reset()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _stand_before(parent: Node3D, from: Vector3, to: Vector3) -> void:
	player.global_position = parent.to_global(from)
	player.camera.look_at(parent.to_global(to))


func test_every_lift_and_bathroom_has_a_mirror() -> void:
	assert_gt(mirrors.glasses.size(), 70)
	var block: Node3D = dorm.get_node("Block")
	for lift: String in mirrors.LIFTS:
		_stand_before(block.get_node(lift).cabin, Vector3(0.2, 0.03, -1.1), mirrors.LIFT_GLASS)
		mirrors._process(0.01)
		assert_eq(mirrors.current.parent, block.get_node(lift).cabin)
		assert_gt(mirrors._pane.to_local(player.camera.global_position).z, 0.5, "faces the player")


func test_the_glass_faces_into_mirrored_rooms() -> void:
	for glass: RefCounted in mirrors.glasses.slice(4, 30):
		_stand_before(glass.parent, Vector3(-1.32, 0.02, 2.1), glass.at)
		mirrors._process(0.01)
		assert_gt(mirrors._pane.global_basis.determinant(), 0.9)
		assert_gt(mirrors._pane.to_local(player.camera.global_position).z, 0.5)


func test_somebody_stands_there_on_some_looks_and_only_in_the_glass() -> void:
	var cabin: Node3D = dorm.get_node("Block/WestNear").cabin
	var figure: MeshInstance3D = mirrors.get_node("Figure")
	assert_eq(player.camera.cull_mask & figure.layers, 0, "never seen with own eyes")
	assert_ne(mirrors.get_node("Pane").eye.cull_mask & figure.layers, 0)
	for turn: int in 2:
		_stand_before(cabin, Vector3(0.2, 0.03, -1.1), mirrors.LIFT_GLASS)
		mirrors._process(1.0)
		assert_eq(figure.visible, turn == 1)
		mirrors._process(1.0)
		if turn == 1:
			var at: Vector3 = cabin.to_local(figure.global_position)
			assert_between(at.x, -0.9, 0.95, "inside the cabin")
		_stand_before(cabin, Vector3(0.2, 0.03, -1.1), Vector3(2, 1.6, -1.1))
		mirrors._process(1.0)
		assert_false(figure.visible, "gone when the player turns round")
