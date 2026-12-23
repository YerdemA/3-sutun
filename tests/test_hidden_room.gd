extends GutTest

const ROOM: PackedScene = preload("res://scenes/loneliness/hidden_room.tscn")
const PLAYER: PackedScene = preload("res://scenes/room/player.tscn")
const HiddenRoom = preload("res://scripts/loneliness/hidden_room.gd")
const Rescue = preload("res://scripts/loneliness/rescue.gd")
const LoneConfig = preload("res://scripts/loneliness/loneliness_config.gd")

var room: HiddenRoom
var player: CharacterBody3D
var camera: Camera3D


func before_each() -> void:
	GameState.chapter = GameState.Chapter.LONELINESS
	GameState.fallen_pillars = 1


func after_each() -> void:
	GameState.reset()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var fade: Node = get_tree().root.get_node_or_null("SceneFade")
	if fade:
		fade.free()


func _find_pages(count: int) -> void:
	for id: StringName in GameState.traces.config.page_ids.slice(0, count):
		GameState.traces.collect(id)


func _open() -> void:
	room = add_child_autofree(ROOM.instantiate())
	player = add_child_autofree(PLAYER.instantiate())
	camera = player.get_node("Camera3D")
	# In the corridor, looking away from the wall.
	_stand(Vector3(0, 0, -5), Vector3(0, 1.6, -9))
	room.begin()
	await wait_physics_frames(3)


func _stand(at: Vector3, target: Vector3) -> void:
	player.global_position = at
	player.velocity = Vector3.ZERO
	var way: Vector3 = target - at - camera.position
	player.rotation.y = atan2(-way.x, -way.z)
	camera.rotation.x = atan2(way.y, Vector2(way.x, way.z).length())
	camera.force_update_transform()


func _quicken() -> void:
	var config: LoneConfig = room.config.duplicate()
	for property: String in [
		"approach",
		"wrap",
		"color",
		"reach",
		"draw",
		"lift",
		"heart",
		"face",
		"line",
		"farewell",
		"scarf"
	]:
		config.set(property + "_seconds", 0.05)
	room.config = config
	room.rescue.config = config


func test_wall_is_blank_until_every_page_is_found() -> void:
	_find_pages(5)
	await _open()
	room.follow(camera)
	assert_false(room.revealed)
	assert_not_null(room.blank)
	_find_pages(6)
	room.follow(camera)
	assert_true(room.revealed)


func test_door_never_appears_in_view() -> void:
	await _open()
	_find_pages(6)
	_stand(Vector3(0, 0, -5), Vector3(0, 1.6, 0))
	room.follow(camera)
	assert_false(room.revealed)
	_stand(Vector3(0, 0, -5), Vector3(0, 1.6, -9))
	room.follow(camera)
	assert_true(room.revealed)


func test_nothing_behind_the_wall_can_be_used_before() -> void:
	await _open()
	_find_pages(6)
	_stand(Vector3(-0.3, 0, -1.1), Vector3(-0.3, 1.1, 0))
	await wait_physics_frames(3)
	player.interact()
	assert_false(GameState.traces.is_scarf_complete())


func test_last_scarf_is_taken_from_the_handle_before_the_door_opens() -> void:
	_find_pages(6)
	await _open()
	assert_true(room.revealed)
	_stand(Vector3(0.1, 0, -1.1), Vector3(0.1, 1.3, 0))
	await wait_physics_frames(2)
	player.interact()
	assert_true(GameState.traces.is_scarf_complete())
	await wait_physics_frames(3)
	assert_almost_eq(room.door.basis.x.z, 0.0, 0.01)
	player.interact()
	await wait_seconds(0.8)
	assert_gt(absf(room.door.basis.x.z), 0.9)


func test_door_is_gone_after_the_second_pillar() -> void:
	_find_pages(6)
	GameState.chapter = GameState.Chapter.LONGING
	await _open()
	room.follow(camera)
	assert_false(room.revealed)


func test_rescue_ends_the_chapter_and_the_door_leads_home() -> void:
	_find_pages(6)
	await _open()
	_quicken()
	watch_signals(room)
	room.defne.interact(player)
	assert_eq(room.rescue.state, Rescue.State.WAITING, "not without the scarf")
	GameState.traces.collect(GameState.traces.config.final_scarf_id)
	_stand(Vector3(0.3, 0, 2.4), Vector3(1.3, 1.4, 3.85))
	var wide: float = camera.fov
	room.defne.interact(player)
	assert_signal_emitted(room, "rescue_started")
	assert_false(player.is_physics_processing(), "the player only watches")
	assert_eq(GameState.pending_pillar, 0)
	for step: int in 40:
		await wait_seconds(0.5)
		if room.rescue.state == Rescue.State.OVER:
			break
	assert_signal_emitted_with_parameters(room, "spoken", [&"rescue_heart"])
	assert_eq(room.rescue.state, Rescue.State.OVER)
	assert_eq(GameState.pending_pillar, 2)
	assert_true(player.is_physics_processing())
	assert_almost_eq(camera.fov, wide, 0.1)
	assert_false(room.defne.get_node("Figure").visible)
	assert_null(get_tree().root.get_node_or_null("SceneFade"))
	# Only the fade is looked at, the test never leaves for the dorm.
	GameState.config = GameState.config.duplicate()
	GameState.config.room_scene = ""
	room.door.toggled.emit(true)
	assert_not_null(get_tree().root.get_node_or_null("SceneFade"))
	GameState.config = load("res://data/story_config.tres")


func test_lines_and_voices_exist() -> void:
	var lines: DialogueResource = load("res://dialogue/loneliness.dialogue")
	assert_not_null(await lines.get_next_dialogue_line("rescue_heart"))
	assert_true(ResourceLoader.exists("res://assets/audio/vo/rescue_heart.ogg"))
