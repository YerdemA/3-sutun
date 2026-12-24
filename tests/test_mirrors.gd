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
	mirrors.config.chance = 0.0
	mirrors.config.rest_seconds = 0.0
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
	mirrors.config.chance = 0.0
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


func test_the_own_bathroom_is_only_left_alone_during_loneliness() -> void:
	var own: Node3D = mirrors.own_mirror
	_stand_before(own.get_parent(), Vector3(-1.32, 0.02, 2.1), mirrors.BATH_GLASS)
	mirrors._process(0.01)
	assert_false(own.visible)
	assert_eq(mirrors.current.parent, own.get_parent())
	GameState.chapter = GameState.Chapter.LONELINESS
	dorm.get_node("Loneliness")._on_chapter_changed(GameState.chapter)
	mirrors._process(0.01)
	assert_true(own.visible)
	assert_eq(mirrors.current.parent, own.get_parent())
	assert_false(mirrors.get_node("Pane").visible, "never two panes in one frame")
	mirrors._appear()
	mirrors._stand(1.0)
	assert_true(mirrors.get_node("Figure").visible, "somebody may stand there as well")
	assert_ne(own.eye.cull_mask & mirrors.get_node("Figure").layers, 0)


func test_the_shape_and_the_manner_always_change() -> void:
	var cabin: Node3D = dorm.get_node("Block/WestNear").cabin
	_stand_before(cabin, Vector3(0.2, 0.03, -1.1), mirrors.LIFT_GLASS)
	mirrors._process(0.01)
	var manners: Dictionary[int, bool] = {}
	var form: int = -1
	var manner: int = -1
	for turn: int in 30:
		mirrors._appear()
		assert_ne(mirrors.form, form)
		if turn > 0:
			assert_ne(mirrors.manner, manner)
		form = mirrors.form
		manner = mirrors.manner
		manners[manner] = true
	assert_eq(manners.size(), 3)


func test_whoever_passes_by_is_gone_again() -> void:
	var cabin: Node3D = dorm.get_node("Block/WestNear").cabin
	_stand_before(cabin, Vector3(0.2, 0.03, -1.1), mirrors.LIFT_GLASS)
	mirrors._process(0.01)
	mirrors._appear()
	mirrors.manner = mirrors.Manner.PASSING
	mirrors._present = 0.0
	mirrors._stand(mirrors.config.passing_seconds / 2.0)
	assert_true(mirrors.get_node("Figure").visible)
	mirrors._stand(mirrors.config.passing_seconds)
	assert_false(mirrors.get_node("Figure").visible)


func test_no_mirror_stays_empty_for_long() -> void:
	var block: Node3D = dorm.get_node("Block")
	mirrors.config.chance = 0.0
	mirrors.config.most_misses = 1
	for lift: String in mirrors.LIFTS:
		var cabin: Node3D = block.get_node(lift).cabin
		# The glass is only at the edge of the eye.
		_stand_before(cabin, Vector3(0.2, 0.03, -1.1), Vector3(-0.94, 1.6, -0.2))
		mirrors._process(0.01)
		mirrors._process(mirrors.config.look_seconds)
		if not mirrors.get_node("Figure").visible:
			mirrors._process(mirrors.config.again_seconds)
		assert_true(mirrors.get_node("Figure").visible, lift)
		mirrors._vanish()


func test_the_mirrors_rest_after_somebody_was_there() -> void:
	var cabin: Node3D = dorm.get_node("Block/WestNear").cabin
	mirrors.config.chance = 1.0
	mirrors.config.rest_seconds = 14.0
	for turn: int in 3:
		_stand_before(cabin, Vector3(0.2, 0.03, -1.1), mirrors.LIFT_GLASS)
		mirrors._process(0.01)
		mirrors._process(1.0 if turn < 2 else 14.0)
		assert_eq(mirrors.get_node("Figure").visible, turn != 1)
		_stand_before(cabin, Vector3(0.2, 0.03, -1.1), Vector3(2, 1.6, -1.1))
		mirrors._process(1.0)


func test_nobody_appears_behind_a_wall() -> void:
	var cabin: Node3D = dorm.get_node("Block/WestNear").cabin
	mirrors.config.chance = 1.0
	_stand_before(cabin, Vector3(0.2, 0.03, -1.1), mirrors.LIFT_GLASS)
	mirrors._process(0.01)
	var wall: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(0.05, 3, 3)
	shape.shape = box
	wall.add_child(shape)
	cabin.add_child(wall)
	wall.position = Vector3(-0.5, 1.5, -1.1)
	await wait_physics_frames(2)
	mirrors._process(1.0)
	assert_false(mirrors.get_node("Figure").visible)


func test_the_rest_goes_on_far_from_every_mirror() -> void:
	mirrors._rest = 14.0
	player.global_position = dorm.global_position + Vector3(0, 400, 0)
	mirrors._process(20.0)
	assert_null(mirrors.current)
	assert_eq(mirrors._rest, 0.0)
