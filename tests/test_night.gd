extends GutTest

const ROOM: PackedScene = preload("res://scenes/room/dorm_room.tscn")
const COURTYARD: PackedScene = preload("res://scenes/exterior/courtyard.tscn")


func after_each() -> void:
	GameState.reset()


func test_every_corridor_is_mostly_dark_but_never_black() -> void:
	var room: Node3D = add_child_autofree(ROOM.instantiate())
	var night: Node3D = room.get_node("Night")
	assert_eq(night.corridors.size(), room.get_node("Block").levels.size())
	for floor_index: int in range(1, night.corridors.size()):
		var lamps: Array = night.corridors[floor_index]
		var lit: int = lamps.filter(night.is_lit).size()
		assert_gt(lit, 1, "floor %d" % floor_index)
		assert_lt(lit, lamps.size() / 2.0, "floor %d" % floor_index)


func test_lamps_change_only_behind_the_player() -> void:
	var room: Node3D = add_child_autofree(ROOM.instantiate())
	var night: Node3D = room.get_node("Night")
	night.set_process(false)
	var lamps: Array = night.corridors[2]
	var camera: Camera3D = room.get_node("%Player").camera
	camera.global_position = lamps[5].global_position - Vector3(0, 1.2, 0)
	camera.global_rotation = Vector3(0, -PI / 2, 0)
	var forward: Vector3 = -camera.global_basis.z
	var before: Array = lamps.map(night.is_lit)
	for i: int in 8:
		assert_true(night.move_light(camera))
	var changed: int = 0
	for i: int in lamps.size():
		var ahead: float = (lamps[i].global_position - camera.global_position).dot(forward)
		if ahead > -1.0:
			assert_eq(night.is_lit(lamps[i]), before[i], "lamp %d was in view" % i)
		elif night.is_lit(lamps[i]) != before[i]:
			changed += 1
	assert_eq(lamps.filter(night.is_lit).size(), before.count(true))
	assert_between(changed, 0, 2)


func test_a_flicker_ends_with_a_steady_lamp() -> void:
	var room: Node3D = add_child_autofree(ROOM.instantiate())
	var night: Node3D = room.get_node("Night")
	night.set_process(false)
	var lit: Array = night.corridors[2].filter(night.is_lit)
	night._flicker(lit[0], 100.0)
	night._flicker(lit[0], 0.01)
	night._flicker(null, 0.7)
	for lamp: OmniLight3D in lit:
		assert_almost_eq(lamp.light_energy, night.config.lamp_energy, 0.001)


func test_the_garden_keeps_its_evening() -> void:
	var garden: Node3D = add_child_autofree(COURTYARD.instantiate())
	assert_false(garden.get_node("Night").is_processing())
	assert_eq(garden.get_node("Night").corridors.size(), 0)


func test_the_night_is_heard() -> void:
	var room: Node3D = add_child_autofree(ROOM.instantiate())
	await wait_physics_frames(2)
	assert_true(room.get_node("Night/Tone").stream.loop)
	assert_true(room.get_node("PS1View/World").audio_listener_enable_3d)
	assert_eq(room.get_node("%Player").get_node("Footsteps").steps.size(), 4)
