extends GutTest

const ROOM: PackedScene = preload("res://scenes/room/dorm_room.tscn")
const SAVE_PATH: String = "user://test_save.json"

var _real_path: String


func before_each() -> void:
	_real_path = SaveSystem.path
	SaveSystem.path = SAVE_PATH
	GameState.reset()
	watch_signals(GameState)


func after_each() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(SAVE_PATH)
	SaveSystem.path = _real_path
	GameState.reset()


func test_chapter_moves_on_only_after_the_pillar_was_seen() -> void:
	assert_true(GameState.finish_chapter(GameState.Chapter.STRESS))
	assert_eq(GameState.chapter, GameState.Chapter.STRESS)
	assert_eq(GameState.pending_pillar, 1)
	GameState.confirm_pillar_fall(2)
	assert_eq(GameState.fallen_pillars, 0)
	GameState.confirm_pillar_fall(1)
	assert_eq(GameState.chapter, GameState.Chapter.LONELINESS)
	assert_eq(GameState.fallen_pillars, 1)
	assert_eq(GameState.pending_pillar, 0)


func test_chapters_cannot_be_skipped_or_finished_twice() -> void:
	assert_false(GameState.finish_chapter(GameState.Chapter.LONGING))
	assert_true(GameState.finish_chapter(GameState.Chapter.STRESS))
	assert_false(GameState.finish_chapter(GameState.Chapter.STRESS))
	for index: int in [1, 2, 3]:
		GameState.finish_chapter(index as GameState.Chapter)
		GameState.confirm_pillar_fall(index)
	assert_eq(GameState.chapter, GameState.Chapter.ENDING)
	assert_false(GameState.finish_chapter(GameState.Chapter.ENDING))


func test_checkpoint_writes_a_save_that_restores_progress() -> void:
	assert_false(SaveSystem.has_save())
	GameState.traces.collect(&"page_2")
	GameState.find_student_card()
	GameState.finish_chapter(GameState.Chapter.STRESS)
	GameState.reset()
	assert_true(SaveSystem.load_game())
	assert_eq(GameState.pending_pillar, 1)
	assert_true(GameState.student_card_found)
	assert_true(GameState.traces.has(&"page_2"))


func test_broken_save_is_ignored() -> void:
	for text: String in ["{oops", "[]", '{"version": 1, "state": {"chapter": 9}}']:
		var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		file.store_string(text)
		file.close()
		assert_false(SaveSystem.load_game(), text)
		assert_eq(GameState.chapter, GameState.Chapter.STRESS)


func test_room_arms_the_window_and_records_the_fall() -> void:
	GameState.finish_chapter(GameState.Chapter.STRESS)
	var room: Node3D = ROOM.instantiate()
	add_child_autofree(room)
	await get_tree().process_frame
	var window: Node3D = room.get_node("WindowView")
	assert_true(window.is_processing())
	var player: CharacterBody3D = room.get_node("%Player")
	assert_almost_eq(player.position, GameState.config.room_arrival, Vector3.ONE * 0.05)
	assert_true(room.get_node("Grounds/Building/Pillar1").visible)
	window.emit_signal("collapse_finished", 1)
	assert_eq(GameState.chapter, GameState.Chapter.LONELINESS)
	assert_false(room.get_node("Grounds/Building/Pillar1").visible)
	assert_true(room.get_node("Grounds/Building/Pillar2").visible)


func test_the_room_holds_the_player_until_the_pillar_fell() -> void:
	GameState.finish_chapter(GameState.Chapter.STRESS)
	var room: Node3D = add_child_autofree(ROOM.instantiate())
	await wait_physics_frames(4)
	var story: Node = room.get_node("Story")
	assert_true(story.holding)
	assert_true(story.door.locked)
	story.window.collapse_finished.emit(1)
	assert_false(story.holding)
	assert_false(story.door.locked)


func test_passing_the_exam_finishes_the_chapter() -> void:
	var hall: Node3D = load("res://scenes/exam_hall/exam_hall.tscn").instantiate()
	add_child_autofree(hall)
	hall.get_node("ExamLoop").exam_passed.emit()
	assert_eq(GameState.pending_pillar, 1)


func test_third_pillar_falls_in_the_final_corridor_only() -> void:
	for index: int in [1, 2]:
		GameState.finish_chapter(index as GameState.Chapter)
		GameState.confirm_pillar_fall(index)
	GameState.finish_chapter(GameState.Chapter.LONGING)
	var room: Node3D = ROOM.instantiate()
	add_child_autofree(room)
	await get_tree().process_frame
	assert_false(room.get_node("WindowView").is_processing())
	var corridor: Node3D = load("res://scenes/exam_hall/final_corridor.tscn").instantiate()
	add_child_autofree(corridor)
	corridor.get_node("DoorView").emit_signal("collapse_finished", 3)
	assert_eq(GameState.chapter, GameState.Chapter.ENDING)


func test_pickup_disappears_and_last_scarf_waits_for_its_door() -> void:
	var page: TracePickup = TracePickup.new()
	page.trace_id = &"page_1"
	add_child_autofree(page)
	var scarf: TracePickup = TracePickup.new()
	scarf.trace_id = &"scarf_5"
	add_child_autofree(scarf)
	assert_true(page.visible)
	assert_false(scarf.visible)
	page.interact(null)
	assert_false(page.visible)
	assert_true(GameState.traces.has(&"page_1"))
	for index: int in range(2, 7):
		GameState.traces.collect(StringName("page_%d" % index))
	assert_true(scarf.visible)


func test_wall_writing_stays_after_it_was_found() -> void:
	var writing: TracePickup = TracePickup.new()
	writing.trace_id = &"writing_2"
	add_child_autofree(writing)
	writing.interact(null)
	assert_true(GameState.traces.has(&"writing_2"))
	assert_true(writing.visible)


func test_gate_opens_with_enough_traces() -> void:
	var gate: AreaGate = AreaGate.new()
	gate.area = &"girls_corridor"
	add_child(gate)
	for index: int in range(1, 4):
		GameState.traces.collect(StringName("page_%d" % index))
	assert_false(gate.is_queued_for_deletion())
	GameState.traces.collect(&"writing_1")
	assert_true(gate.is_queued_for_deletion())
