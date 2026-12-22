extends GutTest

const EXAM: PackedScene = preload("res://scenes/exam_hall/exam_hall.tscn")
const STUDY: PackedScene = preload("res://scenes/exam_hall/study_hall.tscn")
const BUILDING: PackedScene = preload("res://scenes/exterior/building.tscn")
const CLOCK: PackedScene = preload("res://scenes/exam_hall/wall_clock.tscn")


class SampleLoop:
	extends RefCounted
	signal time_changed(remaining: float, rate: float)
	signal round_started(index: int)
	signal round_failed
	signal exam_passed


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


func test_sample_events_dim_lights_and_break_only_first_pillar() -> void:
	var hall: Node3D = EXAM.instantiate()
	add_child_autofree(hall)
	var loop: SampleLoop = SampleLoop.new()
	loop.time_changed.connect(hall.show_time)
	loop.round_started.connect(hall.show_round)
	loop.round_failed.connect(hall.show_failure)
	loop.exam_passed.connect(hall.show_pass)
	var light: OmniLight3D = hall.get_node("Hall/Lights/Light1")
	var facade: StaticBody3D = hall.get_node("Building")
	hall.fade_seconds = .01
	loop.round_started.emit(2)
	loop.time_changed.emit(15, 1)
	await wait_seconds(.1)
	assert_lt(light.light_energy, 1.0)
	assert_almost_eq(hall.get_node("WallClock/Second").basis.y.x, -1.0, .001)
	loop.round_failed.emit()
	await wait_seconds(.1)
	assert_almost_eq(light.light_energy, 0.0, .001)
	assert_true(facade.get_node("Pillar1").visible)
	loop.exam_passed.emit()
	loop.exam_passed.emit()
	assert_false(facade.get_node("Pillar1").visible)
	assert_true(facade.get_node("Pillar2").visible)
	assert_true(facade.get_node("Pillar3").visible)
	assert_eq(facade.find_children("Debris*", "", false, false).size(), 1)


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
		var start: Transform3D = player.global_transform
		start.origin.y += .02
		assert_true(player.test_move(start, Vector3.DOWN * .2))
		assert_false(player.test_move(start, Vector3.ZERO))
		assert_eq(hall.get_node("Desks").get_child_count(), 20 if scene == EXAM else 12)
		if scene == STUDY:
			assert_false(player.test_move(start, Vector3.FORWARD * 9))
		hall.free()
