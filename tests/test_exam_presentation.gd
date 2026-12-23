extends GutTest

const EXAM: PackedScene = preload("res://scenes/exam_hall/exam_hall.tscn")
const STUDY: PackedScene = preload("res://scenes/exam_hall/study_hall.tscn")
const BUILDING: PackedScene = preload("res://scenes/exterior/building.tscn")
const CLOCK: PackedScene = preload("res://scenes/exam_hall/wall_clock.tscn")


class SampleLoop:
	extends Node
	signal time_changed(remaining: float, rate: float)
	signal round_started(index: int)
	signal round_failed
	signal exam_passed
	signal overtime_started
	signal hint_triggered(id: StringName)

	func pressure() -> float:
		return .75


func test_clock_sweeps_through_minute_boundary_and_waits_for_data() -> void:
	var clock: Node3D = CLOCK.instantiate()
	add_child_autofree(clock)
	var hand: Node3D = clock.get_node("Second")
	clock.show_time(61, 1)
	clock.show_time(59, 2)
	clock._process(clock.sweep_seconds / 2)
	assert_almost_eq(hand.basis.y.x, 0.0, .001)
	assert_gt(hand.basis.y.y, .99)
	clock._process(1)
	assert_almost_eq(hand.basis.y.x, sin(TAU / 60), .001)
	assert_false(clock.is_processing())
	clock.show_time(69, 1)
	clock._process(1)
	assert_almost_eq(hand.basis.y.x, -sin(TAU * 9 / 60), .001)
	clock.reset_face()
	clock.show_time(30, 1)
	assert_almost_eq(hand.basis.y.y, -1.0, .001)


func test_sample_events_drive_pressure_and_paper_without_collapsing_pillars() -> void:
	var hall: Node3D = EXAM.instantiate()
	add_child_autofree(hall)
	var loop: SampleLoop = SampleLoop.new()
	add_child_autofree(loop)
	hall.bind_loop(loop)
	hall.bind_loop(loop)
	var light: OmniLight3D = hall.get_node("Hall/Lights/Light1")
	var timer: Timer = hall.get_node("Calendar/Timer")
	var paper: Node3D = hall.get_node("%AnswerSheet")
	var start: Vector3 = paper.position
	hall.fade_seconds = .01
	hall.slide_seconds = .05
	loop.round_started.emit(2)
	loop.time_changed.emit(15, 1)
	await hall._fade.finished
	assert_almost_eq(
		light.light_energy,
		hall._lamp_level(light, lerpf(1, hall.minimum_light, loop.pressure())),
		.001
	)
	var near: OmniLight3D = hall.get_node("Hall/Lights/Light9")
	assert_lt(light.light_energy, near.light_energy, "the far end goes dark first")
	assert_lt(timer.wait_time, hall.get_node("Calendar").slow_interval)
	assert_almost_eq(hall.get_node("WallClock/Second").basis.y.x, -1.0, .001)
	loop.hint_triggered.emit(&"inner_voice")
	assert_eq(paper.position, start)
	loop.hint_triggered.emit(&"paper_removal")
	await hall._slide.finished
	assert_lt(paper.position.z, start.z)
	loop.round_failed.emit()
	await hall._fade.finished
	assert_almost_eq(light.light_energy, 0.0, .001)
	loop.round_started.emit(3)
	assert_eq(paper.position, start)
	loop.overtime_started.emit()
	loop.exam_passed.emit()
	assert_true(timer.is_stopped())
	assert_false(hall.has_node("Building"))
	assert_eq(hall.get_node("Footsteps").get_child_count(), 6)


func test_window_chapters_restore_only_previous_pillars() -> void:
	var packed: PackedScene = load("res://scenes/exam_hall/window_preview.tscn")
	for index: int in [1, 2]:
		var preview: Node = packed.instantiate()
		preview.chapter = index
		add_child(preview)
		await get_tree().physics_frame
		var view: Node3D = preview.get_node("Room/WindowView")
		var building: StaticBody3D = view.get_node("FacadeView/Building")
		var target: Node3D = building.get_node("Pillar%d" % index)
		assert_true(target.visible)
		assert_eq(building.get_node("Pillar1").visible, index == 1)
		view.arm(3, preview.get_node("Room").get_node("%Player").camera)
		view._process(view.hold_seconds + .1)
		assert_false(target.visible)
		assert_true(building.get_node("Pillar3").visible)
		preview.free()


func test_third_pillar_waits_for_the_final_glass_door() -> void:
	var packed: PackedScene = load("res://scenes/exam_hall/final_corridor.tscn")
	var corridor: Node3D = packed.instantiate()
	add_child_autofree(corridor)
	var view: Node3D = corridor.get_node("DoorView")
	var building: StaticBody3D = view.get_node("FacadeView/Building")
	var third: Node3D = building.get_node("Pillar3")
	view._process(3)
	assert_true(third.visible)
	assert_false(building.get_node("Pillar2").visible)
	corridor.get_node("%Player").position.z = 1.1
	view._process(3)
	assert_false(third.visible)


func test_each_pillar_can_settle_independently() -> void:
	var facade: StaticBody3D = BUILDING.instantiate()
	add_child_autofree(facade)
	watch_signals(facade)
	facade.collapse(0)
	assert_false(facade.has_node("Debris0"))
	for i: int in range(1, 4):
		facade.collapse(i)
		var collider: CollisionShape3D = facade.get_node("Pillar%dCollision" % i)
		assert_lt(collider.shape.size.y, 1.0)
	await wait_seconds(2.1)
	assert_signal_emit_count(facade, "collapse_finished", 3)
	for i: int in range(1, 4):
		var debris: Node3D = facade.get_node("Debris%d" % i)
		for j: int in 5:
			var piece: Node3D = debris.get_node("Piece%d" % j)
			var landing: Marker3D = debris.get_node("Landing%d" % j)
			assert_lt(piece.position.distance_to(landing.position), .001)


func test_hall_aisles_and_desks() -> void:
	for scene: PackedScene in [EXAM, STUDY]:
		var hall: Node3D = scene.instantiate()
		add_child(hall)
		await get_tree().physics_frame
		var player: CharacterBody3D = hall.get_node("%Player")
		player.stand_up()
		await wait_physics_frames(2)
		var start: Transform3D = player.global_transform
		start.origin.y += .02
		assert_true(player.test_move(start, Vector3.DOWN * .2))
		assert_false(player.test_move(start, Vector3.ZERO))
		assert_eq(hall.get_node("Desks").get_child_count(), 20 if scene == EXAM else 12)
		if scene == STUDY:
			# The aisle to the right of the middle desks.
			start.origin = Vector3(1.91, start.origin.y, 4.92)
			assert_false(player.test_move(start, Vector3.FORWARD * 9))
			assert_true(hall.has_node("Desks/Desk11/StudentCard"))
		hall.free()
